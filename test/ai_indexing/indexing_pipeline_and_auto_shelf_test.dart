import 'package:drift/drift.dart' hide isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:projeto_leitor/core/database/app_database.dart';
import 'package:projeto_leitor/core/database/tables/tables.dart';
import 'package:projeto_leitor/features/ai_indexing/application/auto_shelf_service.dart';
import 'package:projeto_leitor/features/ai_indexing/application/book_indexing_pipeline.dart';
import 'package:projeto_leitor/features/ai_indexing/domain/embedding_provider.dart';
import 'package:projeto_leitor/features/ai_indexing/domain/llm_client.dart';
import 'package:projeto_leitor/features/ai_indexing/domain/text_chunker.dart';

void main() {
  late AppDatabase db;
  late BookIndexingPipeline pipeline;
  late AutoShelfService autoShelf;

  setUp(() async {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    autoShelf = AutoShelfService(
      curatorDao: db.curatorDao,
      searchDao: db.searchDao,
      booksDao: db.booksDao,
      llmClient: const OfflineCuratorLlmClient(),
    );
    pipeline = BookIndexingPipeline(
      searchDao: db.searchDao,
      embeddingProvider: const LocalSemanticEmbeddingProvider(),
      autoShelfService: autoShelf,
      chunker: const TextChunker(targetWords: 180, overlapWords: 30),
    );
  });

  tearDown(() async {
    await db.close();
  });

  test('indexes 300-page book in Isolate, builds FTS5 + blobs, auto-shelves & queues offline AI',
      () async {
    final now = DateTime.now().millisecondsSinceEpoch;
    await db.booksDao.insertImportedBook(
      book: BooksCompanion.insert(
        id: 'book-300',
        title: 'Arquitetura de Software e SQLite',
        author: const Value('Engenharia Prática'),
        fileHash: 'hash-300',
        spineColorHex: '#324A6D',
        pageCount: const Value(300),
        addedAt: now,
        updatedAt: now,
      ),
    );

    final pages = List.generate(
      300,
      (i) => PageTextEntry(
        pageNumber: i + 1,
        chapterTitle: 'Módulo ${(i ~/ 50) + 1}',
        text: 'Capítulo sobre arquitetura de software modular, código limpo, '
            'persistência local em banco de dados sqlite e api offline na página ${i + 1}.',
      ),
    );

    final chunkCount = await pipeline.indexBookFromPages(
      bookId: 'book-300',
      title: 'Arquitetura de Software e SQLite',
      author: 'Engenharia Prática',
      pages: pages,
      isCloudAvailable: false,
    );

    expect(chunkCount, greaterThan(10));
    expect(await db.searchDao.countChunksForBook('book-300'), chunkCount);

    // Offline auto-tagging and shelf move out of inbox
    final tags = await db.curatorDao.getBookTags('book-300');
    expect(tags, isNotEmpty);

    final links = await db.booksDao.watchBookShelfLinks().first;
    final bookLinks = links.where((l) => l.bookId == 'book-300').toList();
    expect(bookLinks.any((l) => l.shelfId == 'shelf_ai_tech'), isTrue);
    expect(bookLinks.any((l) => l.shelfId == 'shelf_inbox'), isFalse);

    // Offline enrichment queued and later processed when online returns
    final pending = await db.curatorDao.getPendingAiEnrichments();
    expect(pending.where((e) => e.entityId == 'book-300'), hasLength(1));

    final drained =
        await autoShelf.processPendingEnrichmentQueue(isOnline: () => true);
    expect(drained, equals(1));
    expect(await db.curatorDao.getPendingAiEnrichments(), isEmpty);

    final updatedBook =
        (await db.booksDao.findActiveByHash('hash-300'))!;
    expect(updatedBook.indexingStatus, IndexingStatus.aiDone.storageValue);
  });
}
