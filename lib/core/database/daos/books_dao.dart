import 'dart:convert';

import 'package:drift/drift.dart';

import '../app_database.dart';
import '../tables/tables.dart';

part 'books_dao.g.dart';

enum BooksSortOrder {
  recentActivity,
  addedNewest,
  titleAsc,
  authorAsc,
}

class BookFilter {
  const BookFilter({
    this.author,
    this.addedAfter,
    this.addedBefore,
    this.status,
    this.shelfId,
    this.sortOrder = BooksSortOrder.recentActivity,
  });

  final String? author;
  final DateTime? addedAfter;
  final DateTime? addedBefore;
  final ReadingStatus? status;
  final String? shelfId;
  final BooksSortOrder sortOrder;

  BookFilter copyWith({
    String? author,
    bool clearAuthor = false,
    DateTime? addedAfter,
    DateTime? addedBefore,
    ReadingStatus? status,
    bool clearStatus = false,
    String? shelfId,
    bool clearShelf = false,
    BooksSortOrder? sortOrder,
  }) {
    return BookFilter(
      author: clearAuthor ? null : (author ?? this.author),
      addedAfter: addedAfter ?? this.addedAfter,
      addedBefore: addedBefore ?? this.addedBefore,
      status: clearStatus ? null : (status ?? this.status),
      shelfId: clearShelf ? null : (shelfId ?? this.shelfId),
      sortOrder: sortOrder ?? this.sortOrder,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is BookFilter &&
        other.author == author &&
        other.addedAfter == addedAfter &&
        other.addedBefore == addedBefore &&
        other.status == status &&
        other.shelfId == shelfId &&
        other.sortOrder == sortOrder;
  }

  @override
  int get hashCode =>
      Object.hash(author, addedAfter, addedBefore, status, shelfId, sortOrder);
}

class BookWithProgress {
  const BookWithProgress({
    required this.book,
    required this.progress,
  });

  final Book book;
  final ReadingProgress? progress;

  double get completionRatio {
    if (book.pageCount <= 0 || progress == null) {
      return 0.0;
    }
    return (progress!.currentPage / book.pageCount).clamp(0.0, 1.0);
  }

  ReadingStatus get status => ReadingStatus.fromStorage(book.readingStatus);
}

@DriftAccessor(
  tables: [
    Books,
    Shelves,
    BookShelves,
    ReadingProgresses,
    BookTags,
    SyncQueueEntries,
  ],
)
class BooksDao extends DatabaseAccessor<AppDatabase> with _$BooksDaoMixin {
  BooksDao(super.db);

  Future<Book?> findActiveByHash(String fileHash) {
    return (select(books)
          ..where((t) => t.fileHash.equals(fileHash) & t.deletedAt.isNull()))
        .getSingleOrNull();
  }

  Stream<List<Shelf>> watchShelves() {
    return (select(shelves)
          ..orderBy([
            (t) => OrderingTerm(expression: t.sortOrder),
            (t) => OrderingTerm(expression: t.name),
          ]))
        .watch();
  }

  Stream<List<BookShelf>> watchBookShelfLinks() {
    return select(bookShelves).watch();
  }

  Stream<List<String>> watchDistinctAuthors() {
    final query = selectOnly(books, distinct: true)
      ..addColumns([books.author])
      ..where(books.deletedAt.isNull() & books.author.isNotNull())
      ..orderBy([OrderingTerm(expression: books.author)]);

    return query.watch().map(
          (rows) => rows
              .map((row) => row.read(books.author))
              .whereType<String>()
              .where((author) => author.trim().isNotEmpty)
              .toList(),
        );
  }

  Stream<List<BookWithProgress>> watchFilteredBooks(BookFilter filter) {
    final query = select(books).join([
      leftOuterJoin(
        readingProgresses,
        readingProgresses.bookId.equalsExp(books.id),
      ),
      if (filter.shelfId != null)
        innerJoin(
          bookShelves,
          bookShelves.bookId.equalsExp(books.id) &
              bookShelves.shelfId.equals(filter.shelfId!),
        ),
    ]);

    query.where(books.deletedAt.isNull());

    if (filter.author != null && filter.author!.trim().isNotEmpty) {
      query.where(books.author.equals(filter.author!.trim()));
    }
    if (filter.status != null) {
      query.where(books.readingStatus.equals(filter.status!.storageValue));
    }
    if (filter.addedAfter != null) {
      query.where(
        books.addedAt.isBiggerOrEqualValue(
          filter.addedAfter!.millisecondsSinceEpoch,
        ),
      );
    }
    if (filter.addedBefore != null) {
      query.where(
        books.addedAt.isSmallerOrEqualValue(
          filter.addedBefore!.millisecondsSinceEpoch,
        ),
      );
    }

    query.orderBy(_buildOrdering(filter.sortOrder));

    return query.watch().map((rows) {
      return rows
          .map(
            (row) => BookWithProgress(
              book: row.readTable(books),
              progress: row.readTableOrNull(readingProgresses),
            ),
          )
          .toList();
    });
  }

  List<OrderingTerm> _buildOrdering(BooksSortOrder sortOrder) {
    switch (sortOrder) {
      case BooksSortOrder.recentActivity:
        return [
          OrderingTerm.desc(readingProgresses.lastReadAt),
          OrderingTerm.desc(books.addedAt),
        ];
      case BooksSortOrder.addedNewest:
        return [OrderingTerm.desc(books.addedAt)];
      case BooksSortOrder.titleAsc:
        return [OrderingTerm.asc(books.title)];
      case BooksSortOrder.authorAsc:
        return [
          OrderingTerm.asc(books.author),
          OrderingTerm.asc(books.title),
        ];
    }
  }

  Future<void> insertImportedBook({
    required BooksCompanion book,
    String shelfId = 'shelf_inbox',
  }) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    final bookId = book.id.value;

    await transaction(() async {
      await into(books).insert(book);

      await into(readingProgresses).insert(
        ReadingProgressesCompanion.insert(
          bookId: bookId,
          lastReadAt: now,
          updatedAt: now,
        ),
      );

      await into(bookShelves).insert(
        BookShelvesCompanion.insert(
          bookId: bookId,
          shelfId: shelfId,
        ),
        mode: InsertMode.insertOrIgnore,
      );

      await _enqueueSync(
        entityType: 'book',
        entityId: bookId,
        operation: 'upsert',
        payload: {
          'id': bookId,
          'title': book.title.value,
          'author': book.author.present ? book.author.value : null,
          'file_hash': book.fileHash.value,
          'page_count': book.pageCount.present ? book.pageCount.value : 0,
          'spine_color_hex': book.spineColorHex.value,
          'updated_at': book.updatedAt.value,
        },
        nowMs: now,
      );
    });
  }

  Future<void> updateReadingProgress({
    required String bookId,
    required int currentPage,
    int additionalSeconds = 0,
  }) async {
    final now = DateTime.now().millisecondsSinceEpoch;

    await transaction(() async {
      final book = await (select(books)..where((t) => t.id.equals(bookId)))
          .getSingleOrNull();
      if (book == null) return;

      final existingProgress = await (select(readingProgresses)
            ..where((t) => t.bookId.equals(bookId)))
          .getSingleOrNull();

      final clampedPage = book.pageCount > 0
          ? currentPage.clamp(1, book.pageCount)
          : (currentPage < 1 ? 1 : currentPage);

      final prevFurthest = existingProgress?.furthestPage ?? 1;
      final nextFurthest =
          clampedPage > prevFurthest ? clampedPage : prevFurthest;
      final safeAdditionalSeconds =
          additionalSeconds < 0 ? 0 : additionalSeconds;
      final nextSeconds =
          (existingProgress?.totalReadingSeconds ?? 0) + safeAdditionalSeconds;

      await into(readingProgresses).insertOnConflictUpdate(
        ReadingProgressesCompanion(
          bookId: Value(bookId),
          currentPage: Value(clampedPage),
          furthestPage: Value(nextFurthest),
          totalReadingSeconds: Value(nextSeconds),
          lastReadAt: Value(now),
          updatedAt: Value(now),
        ),
      );

      final nextStatus = _deriveStatus(
        currentPage: clampedPage,
        pageCount: book.pageCount,
      );

      await (update(books)..where((t) => t.id.equals(bookId))).write(
        BooksCompanion(
          readingStatus: Value(nextStatus.storageValue),
          updatedAt: Value(now),
        ),
      );

      await _enqueueSync(
        entityType: 'progress',
        entityId: bookId,
        operation: 'upsert',
        payload: {
          'book_id': bookId,
          'current_page': clampedPage,
          'furthest_page': nextFurthest,
          'reading_status': nextStatus.storageValue,
          'total_reading_seconds': nextSeconds,
          'last_read_at': now,
          'updated_at': now,
        },
        nowMs: now,
      );
    });
  }

  ReadingStatus _deriveStatus({
    required int currentPage,
    required int pageCount,
  }) {
    if (pageCount > 0 && currentPage >= pageCount) {
      return ReadingStatus.completed;
    }
    return ReadingStatus.inProgress;
  }

  Future<void> _enqueueSync({
    required String entityType,
    required String entityId,
    required String operation,
    required Map<String, Object?> payload,
    required int nowMs,
  }) async {
    await into(syncQueueEntries).insert(
      SyncQueueEntriesCompanion.insert(
        entityType: entityType,
        entityId: entityId,
        operation: operation,
        payloadJson: jsonEncode(payload),
        createdAt: nowMs,
      ),
    );
  }
}
