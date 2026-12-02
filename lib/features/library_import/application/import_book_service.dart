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
import '../domain/pdf_metadata_extractor.dart';

/// Outcome of importing a local PDF into the offline library.
class ImportBookResult {
  const ImportBookResult({
    required this.bookId,
    required this.wasDuplicate,
  });

  final String bookId;
  final bool wasDuplicate;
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

  Future<ImportBookResult> _importWithHash({
    required File sourceFile,
    required String fileHash,
  }) async {
    final existing = await _booksDao.findActiveByHash(fileHash);
    if (existing != null) {
      return ImportBookResult(bookId: existing.id, wasDuplicate: true);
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
