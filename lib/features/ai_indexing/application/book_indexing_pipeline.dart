import 'dart:isolate';

import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/daos/search_dao.dart';
import '../../../core/database/tables/tables.dart';
import '../domain/embedding_provider.dart';
import '../domain/text_chunker.dart';
import 'auto_shelf_service.dart';

/// Interface for extracting per-page text prior to Isolate chunking & embedding.
abstract class PdfPageTextExtractor {
  Future<List<PageTextEntry>> extractPages(String pdfPath);
}

class _IsolateIndexOutput {
  const _IsolateIndexOutput({
    required this.pageNumber,
    required this.chapterTitle,
    required this.chunkIndex,
    required this.content,
    required this.embeddingBytes,
  });

  final int pageNumber;
  final String? chapterTitle;
  final int chunkIndex;
  final String content;
  final Uint8List embeddingBytes;
}

/// Runs chunking and local semantic vectorization inside an isolated worker
/// (`Isolate.run`) so importing even 300+ page books never drops UI frames.
class BookIndexingPipeline {
  BookIndexingPipeline({
    required SearchDao searchDao,
    required EmbeddingProvider embeddingProvider,
    required AutoShelfService autoShelfService,
    PdfPageTextExtractor? pageTextExtractor,
    TextChunker chunker = const TextChunker(),
  })  : _searchDao = searchDao,
        _embeddingProvider = embeddingProvider,
        _autoShelfService = autoShelfService,
        _pageTextExtractor = pageTextExtractor,
        _chunker = chunker;

  final SearchDao _searchDao;
  final EmbeddingProvider _embeddingProvider;
  final AutoShelfService _autoShelfService;
  final PdfPageTextExtractor? _pageTextExtractor;
  final TextChunker _chunker;

  /// Indexes a stored PDF book end-to-end when [pageTextExtractor] is available.
  Future<int> indexPdfBook({
    required String bookId,
    required String title,
    String? author,
    required String pdfPath,
    bool isCloudAvailable = false,
  }) async {
    final extractor = _pageTextExtractor;
    if (extractor == null) return 0;
    final pages = await extractor.extractPages(pdfPath);
    return indexBookFromPages(
      bookId: bookId,
      title: title,
      author: author,
      pages: pages,
      isCloudAvailable: isCloudAvailable,
    );
  }

  /// Indexes pre-extracted [pages] inside a background [Isolate], writes chunks
  /// + FTS5 + Float32 embeddings to SQLite, and triggers automatic tagging/shelves.
  Future<int> indexBookFromPages({
    required String bookId,
    required String title,
    String? author,
    required List<PageTextEntry> pages,
    bool isCloudAvailable = false,
  }) async {
    final targetWords = _chunker.targetWords;
    final overlapWords = _chunker.overlapWords;
    final useLocalIsolateEmbedder =
        _embeddingProvider is LocalSemanticEmbeddingProvider;

    // Step 1: Execute CPU-heavy chunking (+ offline embedding when local) in Isolate.
    final prepared = await Isolate.run(() {
      final chunker = TextChunker(
        targetWords: targetWords,
        overlapWords: overlapWords,
      );
      final drafts = chunker.chunkPages(pages);
      return drafts.map((d) {
        final bytes = useLocalIsolateEmbedder
            ? VectorCodec.toBytes(
                LocalSemanticEmbeddingProvider.embedSync(d.content),
              )
            : Uint8List(0);
        return _IsolateIndexOutput(
          pageNumber: d.pageNumber,
          chapterTitle: d.chapterTitle,
          chunkIndex: d.chunkIndex,
          content: d.content,
          embeddingBytes: bytes,
        );
      }).toList(growable: false);
    });

    // Step 2: If a remote EmbeddingProvider is plugged in, batch-embed externally.
    List<Uint8List>? remoteVectors;
    if (!useLocalIsolateEmbedder && prepared.isNotEmpty) {
      final vectors = await _embeddingProvider.embedBatch(
        prepared.map((p) => p.content).toList(growable: false),
      );
      remoteVectors = vectors.map(VectorCodec.toBytes).toList(growable: false);
    }

    final now = DateTime.now().millisecondsSinceEpoch;
    final companions = <DocumentChunksCompanion>[];
    for (var i = 0; i < prepared.length; i++) {
      final item = prepared[i];
      final blobBytes =
          remoteVectors != null ? remoteVectors[i] : item.embeddingBytes;
      companions.add(
        DocumentChunksCompanion.insert(
          bookId: bookId,
          pageNumber: item.pageNumber,
          chapterTitle: Value(item.chapterTitle),
          chunkIndex: item.chunkIndex,
          content: item.content,
          embeddingBlob: Value(blobBytes),
          embeddingModel: Value(_embeddingProvider.modelId),
          createdAt: now,
        ),
      );
    }

    if (companions.isEmpty && pages.isNotEmpty) {
      await _searchDao.replaceBookChunksAndMarkIndexed(
        bookId: bookId,
        chunks: const [],
        indexingStatus: IndexingStatus.needsOcr,
      );
      return 0;
    }

    await _searchDao.replaceBookChunksAndMarkIndexed(
      bookId: bookId,
      chunks: companions,
      indexingStatus: IndexingStatus.localDone,
    );

    // Step 3: Auto-tag and assign thematic shelves (offline-first + queue).
    await _autoShelfService.categorizeAndOrganize(
      bookId: bookId,
      title: title,
      author: author,
      isCloudAvailable: isCloudAvailable,
    );

    return companions.length;
  }
}
