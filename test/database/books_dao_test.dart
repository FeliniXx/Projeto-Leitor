import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:projeto_leitor/core/database/app_database.dart';
import 'package:projeto_leitor/core/database/daos/books_dao.dart';
import 'package:projeto_leitor/core/database/tables/tables.dart';

void main() {
  late AppDatabase db;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
  });

  tearDown(() async {
    await db.close();
  });

  test('inserts book, creates sync_queue entry, and updates progress/status',
      () async {
    final now = DateTime.now().millisecondsSinceEpoch;
    await db.booksDao.insertImportedBook(
      book: BooksCompanion.insert(
        id: 'book-1',
        title: 'Arquitetura Limpa',
        author: const Value('Robert C. Martin'),
        fileHash: 'hash-1',
        spineColorHex: '#7F3F2B',
        pageCount: const Value(100),
        addedAt: now,
        updatedAt: now,
      ),
    );

    final initialList = await db.booksDao
        .watchFilteredBooks(const BookFilter(status: ReadingStatus.unread))
        .first;
    expect(initialList, hasLength(1));
    expect(initialList.first.book.title, equals('Arquitetura Limpa'));

    await db.booksDao.updateReadingProgress(
      bookId: 'book-1',
      currentPage: 40,
      additionalSeconds: 120,
    );

    final inProgress = await db.booksDao
        .watchFilteredBooks(
          const BookFilter(
            author: 'Robert C. Martin',
            status: ReadingStatus.inProgress,
          ),
        )
        .first;
    expect(inProgress, hasLength(1));
    expect(inProgress.first.progress?.currentPage, equals(40));
    expect(inProgress.first.completionRatio, closeTo(0.4, 0.001));

    await db.booksDao.updateReadingProgress(
      bookId: 'book-1',
      currentPage: 100,
    );

    final completed = await db.booksDao
        .watchFilteredBooks(const BookFilter(status: ReadingStatus.completed))
        .first;
    expect(completed, hasLength(1));

    final queueRows = await db.select(db.syncQueueEntries).get();
    // Repeated progress updates compact to 1 ('progress', bookId) row + 1 ('book', bookId) row.
    expect(queueRows.length, equals(2));
    final progressRow =
        queueRows.singleWhere((row) => row.entityType == 'progress');
    expect(progressRow.payloadJson, contains('"current_page":100'));
  });

  test('compacts repeated reading progress updates into a single sync_queue row',
      () async {
    final now = DateTime.now().millisecondsSinceEpoch;
    await db.booksDao.insertImportedBook(
      book: BooksCompanion.insert(
        id: 'book-compact',
        title: 'Compactação Offline',
        fileHash: 'hash-compact',
        spineColorHex: '#324A6D',
        pageCount: const Value(200),
        addedAt: now,
        updatedAt: now,
      ),
    );

    for (var page = 10; page <= 100; page += 10) {
      await db.booksDao.updateReadingProgress(
        bookId: 'book-compact',
        currentPage: page,
        additionalSeconds: 5,
      );
    }

    final progressEntries = await (db.select(db.syncQueueEntries)
          ..where((t) => t.entityType.equals('progress')))
        .get();
    expect(progressEntries, hasLength(1));
    expect(progressEntries.single.entityId, equals('book-compact'));
    expect(progressEntries.single.payloadJson, contains('"current_page":100'));
  });

  test('FTS5 virtual table stays synchronized via triggers', () async {
    final now = DateTime.now().millisecondsSinceEpoch;
    await db.booksDao.insertImportedBook(
      book: BooksCompanion.insert(
        id: 'book-fts',
        title: 'Design Patterns',
        fileHash: 'hash-fts',
        spineColorHex: '#324A6D',
        pageCount: const Value(50),
        addedAt: now,
        updatedAt: now,
      ),
    );

    await db.into(db.documentChunks).insert(
          DocumentChunksCompanion.insert(
            bookId: 'book-fts',
            pageNumber: 12,
            chapterTitle: const Value('Comportamento'),
            chunkIndex: 0,
            content: 'O padrão Strategy encapsula algoritmos intercambiáveis.',
            createdAt: now,
          ),
        );

    final ftsMatches = await db.customSelect(
      "SELECT rowid FROM document_chunks_fts WHERE document_chunks_fts MATCH 'algoritmos'",
    ).get();

    expect(ftsMatches, hasLength(1));
  });

  test('allows re-importing when previous book with same hash is soft-deleted',
      () async {
    final now = DateTime.now().millisecondsSinceEpoch;
    await db.booksDao.insertImportedBook(
      book: BooksCompanion.insert(
        id: 'book-old',
        title: 'Versão Antiga',
        fileHash: 'hash-reimport',
        spineColorHex: '#7F3F2B',
        addedAt: now,
        updatedAt: now,
        deletedAt: Value(now),
      ),
    );

    await db.booksDao.insertImportedBook(
      book: BooksCompanion.insert(
        id: 'book-new',
        title: 'Versão Nova',
        fileHash: 'hash-reimport',
        spineColorHex: '#2F5249',
        addedAt: now + 1,
        updatedAt: now + 1,
      ),
    );

    final active = await db.booksDao.findActiveByHash('hash-reimport');
    expect(active?.id, equals('book-new'));
  });

  test('combines author, date range, and status filters accurately', () async {
    final now = DateTime.now();
    final recentMs = now.subtract(const Duration(days: 2)).millisecondsSinceEpoch;
    final oldMs = now.subtract(const Duration(days: 45)).millisecondsSinceEpoch;

    await db.booksDao.insertImportedBook(
      book: BooksCompanion.insert(
        id: 'b-recent',
        title: 'Livro Recente',
        author: const Value('Autor X'),
        fileHash: 'h-rec',
        spineColorHex: '#7F3F2B',
        pageCount: const Value(100),
        addedAt: recentMs,
        updatedAt: recentMs,
      ),
    );
    await db.booksDao.updateReadingProgress(bookId: 'b-recent', currentPage: 20);

    await db.booksDao.insertImportedBook(
      book: BooksCompanion.insert(
        id: 'b-old',
        title: 'Livro Antigo',
        author: const Value('Autor X'),
        fileHash: 'h-old',
        spineColorHex: '#2F5249',
        pageCount: const Value(100),
        addedAt: oldMs,
        updatedAt: oldMs,
      ),
    );
    await db.booksDao.updateReadingProgress(bookId: 'b-old', currentPage: 20);

    final recentOnly = await db.booksDao
        .watchFilteredBooks(
          BookFilter(
            author: 'Autor X',
            status: ReadingStatus.inProgress,
            addedAfter: now.subtract(const Duration(days: 7)),
          ),
        )
        .first;

    expect(recentOnly, hasLength(1));
    expect(recentOnly.single.book.id, equals('b-recent'));
  });
}
