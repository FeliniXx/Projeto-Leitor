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
    expect(queueRows.length, equals(3));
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
}
