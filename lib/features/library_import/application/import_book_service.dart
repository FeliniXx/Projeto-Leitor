import 'dart:async';
import 'dart:io';

import 'package:drift/drift.dart';
import 'package:path/path.dart' as p;
import 'package:uuid/uuid.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/daos/books_dao.dart';
import '../../../core/database/tables/tables.dart';
import '../../../core/storage/file_vault.dart';
import '../../ai_indexing/application/book_indexing_pipeline.dart';
import '../domain/pdf_document_metadata_parser.dart';
import '../domain/pdf_metadata_extractor.dart';

/// Outcome of importing a local PDF into the offline library.
class ImportBookResult {
  const ImportBookResult({
    required this.bookId,
    required this.wasDuplicate,
    this.wasReconnected = false,
  });

  final String bookId;
  final bool wasDuplicate;

  /// `true` when an offloaded/cloud book record matching `fileHash` was linked
  /// back to a freshly stored local PDF while preserving progress & notes.
  final bool wasReconnected;
}

/// Orchestrates deduplication, vault storage, cover extraction, and persistence.
class ImportBookService {
  ImportBookService({
    required BooksDao booksDao,
    required FileVault fileVault,
    required PdfMetadataExtractor metadataExtractor,
    BookIndexingPipeline? indexingPipeline,
    Uuid? uuid,
  })  : _booksDao = booksDao,
        _fileVault = fileVault,
        _metadataExtractor = metadataExtractor,
        _indexingPipeline = indexingPipeline,
        _uuid = uuid ?? const Uuid();

  final BooksDao _booksDao;
  final FileVault _fileVault;
  final PdfMetadataExtractor _metadataExtractor;
  final BookIndexingPipeline? _indexingPipeline;
  final Uuid _uuid;
  final Map<String, Future<ImportBookResult>> _inFlightByHash = {};

  Future<ImportBookResult> importLocalPdf(File sourceFile) async {
    if (!await sourceFile.exists()) {
      throw ArgumentError('Arquivo PDF não encontrado: ${sourceFile.path}');
    }

    final fileHash = await _fileVault.computeSha256(sourceFile);

    // Serialize concurrent imports of identical content so only one persists.
    final inFlight = _inFlightByHash[fileHash];
    if (inFlight != null) {
      final firstResult = await inFlight;
      return ImportBookResult(
        bookId: firstResult.bookId,
        wasDuplicate: true,
      );
    }

    final future = _importWithHash(sourceFile: sourceFile, fileHash: fileHash);
    _inFlightByHash[fileHash] = future;
    try {
      return await future;
    } finally {
      unawaited(_inFlightByHash.remove(fileHash));
    }
  }

  /// Removes the local PDF binary for [bookId] while preserving cover image,
  /// reading progress, bookmarks, S Pen annotations, sticky notes, tags, and
  /// `fileHash` so reimporting or re-downloading restores everything cleanly.
  Future<int> offloadLocalPdf(String bookId) async {
    final book = await _booksDao.findById(bookId);
    if (book == null || (!book.isDownloaded && book.localPdfPath == null)) {
      return 0;
    }
    var freedBytes = 0;
    if (book.localPdfPath != null) {
      freedBytes = await _fileVault.deletePdfByPath(book.localPdfPath!);
    } else {
      freedBytes = await _fileVault.deletePdfByHash(book.fileHash);
    }
    await _booksDao.markBookOffloaded(bookId);
    return freedBytes;
  }

  /// Re-renders cover thumbnails at the current extractor resolution (640px)
  /// for all locally stored books whose PDF file still exists on disk.
  Future<int> regenerateAllCovers() async {
    final localBooks = await _booksDao.listDownloadedBooksLeastRecentlyRead();
    var updated = 0;
    for (final item in localBooks) {
      final pdfPath = item.book.localPdfPath;
      if (pdfPath == null) continue;
      final file = File(pdfPath);
      if (!await file.exists()) continue;
      try {
        final metadata = await _metadataExtractor.extract(
          pdfPath: pdfPath,
          fallbackFileName: '${item.book.title}.pdf',
          fileHash: item.book.fileHash,
        );
        final pngBytes = metadata.coverPngBytes;
        if (pngBytes == null || pngBytes.isEmpty) continue;
        final coverPath = await _fileVault.storeCoverPng(
          fileHash: item.book.fileHash,
          pngBytes: pngBytes,
        );
        await _booksDao.updateBookCover(
          bookId: item.book.id,
          coverImagePath: coverPath,
          spineColorHex: metadata.spineColorHex,
        );
        updated++;
      } catch (_) {
        // Keep existing cover if a single PDF cannot be re-rendered.
      }
    }
    return updated;
  }

  /// Re-inspects all locally stored PDFs to extract real author names and
  /// clean titles (for books imported before metadata/CIP parsing was added).
  Future<int> reanalyzeAllBooksMetadata() async {
    final localBooks = await _booksDao.listDownloadedBooksLeastRecentlyRead();
    var updated = 0;
    for (final item in localBooks) {
      final pdfPath = item.book.localPdfPath;
      if (pdfPath == null) continue;
      final file = File(pdfPath);
      if (!await file.exists()) continue;
      try {
        final metadata = await _metadataExtractor.extract(
          pdfPath: pdfPath,
          fallbackFileName: '${item.book.title}.pdf',
          fileHash: item.book.fileHash,
        );

        final currentTitle = item.book.title;
        final currentAuthor = item.book.author?.trim();
        final nextAuthor = metadata.author?.trim();

        final shouldUpdateAuthor = nextAuthor != null &&
            nextAuthor.isNotEmpty &&
            (currentAuthor == null ||
                currentAuthor.isEmpty ||
                currentAuthor != nextAuthor);

        final shouldUpdateTitle =
            PdfDocumentMetadataParser.looksLikeRawFilenameTitle(currentTitle) &&
                metadata.title.isNotEmpty &&
                metadata.title != currentTitle;

        if (!shouldUpdateAuthor && !shouldUpdateTitle) continue;

        await _booksDao.updateBookMetadata(
          bookId: item.book.id,
          title: shouldUpdateTitle ? metadata.title : null,
          author: shouldUpdateAuthor ? nextAuthor : null,
        );
        updated++;
      } catch (_) {
        // Skip unreadable PDFs without interrupting the batch.
      }
    }
    return updated;
  }

  Future<ImportBookResult> _importWithHash({
    required File sourceFile,
    required String fileHash,
  }) async {
    final existing = await _booksDao.findActiveByHash(fileHash);
    if (existing != null) {
      final hasLocalBinary = existing.isDownloaded &&
          existing.localPdfPath != null &&
          await File(existing.localPdfPath!).exists();
      if (hasLocalBinary) {
        return ImportBookResult(bookId: existing.id, wasDuplicate: true);
      }

      // Offloaded or missing binary: store PDF back by hash and reconnect metadata.
      final reconnectedPath = await _fileVault.storePdf(
        sourceFile: sourceFile,
        fileHash: fileHash,
      );
      await _booksDao.markBookDownloaded(
        bookId: existing.id,
        localPdfPath: reconnectedPath,
      );
      return ImportBookResult(
        bookId: existing.id,
        wasDuplicate: false,
        wasReconnected: true,
      );
    }

    final storedPdfPath = await _fileVault.storePdf(
      sourceFile: sourceFile,
      fileHash: fileHash,
    );

    final metadata = await _metadataExtractor.extract(
      pdfPath: storedPdfPath,
      fallbackFileName: p.basename(sourceFile.path),
      fileHash: fileHash,
    );

    String? coverPath;
    if (metadata.coverPngBytes != null) {
      coverPath = await _fileVault.storeCoverPng(
        fileHash: fileHash,
        pngBytes: metadata.coverPngBytes!,
      );
    }

    final now = DateTime.now().millisecondsSinceEpoch;
    final bookId = _uuid.v4();

    await _booksDao.insertImportedBook(
      book: BooksCompanion.insert(
        id: bookId,
        title: metadata.title,
        author: Value(metadata.author),
        fileHash: fileHash,
        localPdfPath: Value(storedPdfPath),
        coverImagePath: Value(coverPath),
        spineColorHex: metadata.spineColorHex,
        pageCount: Value(metadata.pageCount),
        readingStatus: Value(ReadingStatus.unread.storageValue),
        indexingStatus: Value(IndexingStatus.pending.storageValue),
        cloudProvider: const Value('local'),
        isDownloaded: const Value(true),
        addedAt: now,
        updatedAt: now,
      ),
    );

    if (_indexingPipeline != null) {
      unawaited(
        _indexingPipeline.indexPdfBook(
          bookId: bookId,
          title: metadata.title,
          author: metadata.author,
          pdfPath: storedPdfPath,
        ),
      );
    }

    return ImportBookResult(bookId: bookId, wasDuplicate: false);
  }
}
