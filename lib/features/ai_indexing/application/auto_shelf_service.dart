import '../../../core/database/daos/books_dao.dart';
import '../../../core/database/daos/curator_dao.dart';
import '../../../core/database/daos/search_dao.dart';
import '../domain/llm_client.dart';

/// Automatically extracts thematic tags and assigns books to AI-curated shelves,
/// queuing cloud enrichment when offline.
class AutoShelfService {
  AutoShelfService({
    required CuratorDao curatorDao,
    required SearchDao searchDao,
    required BooksDao booksDao,
    required LlmClient llmClient,
  })  : _curatorDao = curatorDao,
        _searchDao = searchDao,
        _booksDao = booksDao,
        _llmClient = llmClient;

  final CuratorDao _curatorDao;
  final SearchDao _searchDao;
  final BooksDao _booksDao;
  final LlmClient _llmClient;
  bool _draining = false;

  /// `true` when a cloud [LlmClient] (e.g. Gemini) is configured instead of
  /// the 100% offline heuristic fallback.
  bool get hasCloudLlm => _llmClient is! OfflineCuratorLlmClient;

  /// Categorizes [bookId] using its metadata & representative chunks.
  ///
  /// When [isCloudAvailable] is `false` (offline mode), applies instant offline
  /// classification AND enqueues an `ai_enrich` job in `sync_queue` so a cloud
  /// LLM can refine tags later.
  Future<BookCategorizationResult> categorizeAndOrganize({
    required String bookId,
    required String title,
    String? author,
    bool isCloudAvailable = false,
  }) async {
    final samples = await _searchDao.getRepresentativeChunks(bookId, limit: 4);
    final excerpts = samples.map((c) => c.content).toList(growable: false);

    final result = await _llmClient.categorizeBook(
      BookCategorizationInput(
        title: title,
        author: author,
        excerpts: excerpts,
      ),
    );

    final assignments = result.shelves
        .map(
          (s) => AiShelfAssignment(
            shelfId: s.shelfId,
            shelfName: s.shelfName,
            confidence: s.confidence,
          ),
        )
        .toList(growable: false);

    await _curatorDao.applyAutoTagsAndShelves(
      bookId: bookId,
      tags: result.tags,
      shelfAssignments: assignments,
      aiSummary: result.summary,
      markAiDone: result.fromCloud || isCloudAvailable,
    );

    if (!result.fromCloud && !isCloudAvailable) {
      await _curatorDao.enqueueAiEnrichment(bookId);
    }

    return result;
  }

  /// Drains pending `ai_enrich` queue items once connectivity returns.
  Future<int> processPendingEnrichmentQueue({
    required bool Function() isOnline,
  }) async {
    if (!isOnline()) return 0;
    final pending = await _curatorDao.getPendingAiEnrichments();
    var processed = 0;

    for (final entry in pending) {
      if (!isOnline()) break;
      try {
        final books = await _booksDao
            .watchFilteredBooks(const BookFilter())
            .first;
        final match = books.where((b) => b.book.id == entry.entityId);
        if (match.isEmpty) {
          await _curatorDao.completeAiEnrichmentJob(entry.id);
          continue;
        }
        final book = match.first.book;
        await categorizeAndOrganize(
          bookId: book.id,
          title: book.title,
          author: book.author,
          isCloudAvailable: true,
        );
        await _curatorDao.completeAiEnrichmentJob(entry.id);
        processed++;
      } catch (err) {
        await _curatorDao.recordAiEnrichmentError(entry.id, err.toString());
      }
    }
    return processed;
  }

  /// Asynchronous variant used on app resume and manual triggers with
  /// concurrency guard and strict verification that cloud enrichment succeeded.
  Future<int> processPendingEnrichmentQueueAsync({
    required Future<bool> Function() isOnline,
  }) async {
    if (_draining || !hasCloudLlm) return 0;
    _draining = true;
    try {
      if (!await isOnline()) return 0;
      final pending = await _curatorDao.getPendingAiEnrichments();
      if (pending.isEmpty) return 0;

      final allBooks = await _booksDao
          .watchFilteredBooks(const BookFilter())
          .first;
      final booksById = {
        for (final item in allBooks) item.book.id: item.book,
      };
      var processed = 0;

      for (final entry in pending) {
        if (!await isOnline()) break;
        final book = booksById[entry.entityId];
        if (book == null) {
          await _curatorDao.completeAiEnrichmentJob(entry.id);
          continue;
        }
        try {
          final result = await categorizeAndOrganize(
            bookId: book.id,
            title: book.title,
            author: book.author,
            isCloudAvailable: true,
          );
          if (!result.fromCloud) {
            await _curatorDao.recordAiEnrichmentError(
              entry.id,
              'Resposta em fallback offline; item mantido na fila.',
            );
            continue;
          }
          await _curatorDao.completeAiEnrichmentJob(entry.id);
          processed++;
        } catch (err) {
          await _curatorDao.recordAiEnrichmentError(entry.id, err.toString());
        }
      }
      return processed;
    } finally {
      _draining = false;
    }
  }
}
