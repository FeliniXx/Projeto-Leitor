import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../app_database.dart';
import '../tables/tables.dart';
import 'sync_queue_compactor.dart';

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
    this.onlyFavorites,
    this.onlyToRead,
    this.seriesName,
    this.tag,
    this.keyword,
    this.sortOrder = BooksSortOrder.recentActivity,
  });

  final String? author;
  final DateTime? addedAfter;
  final DateTime? addedBefore;
  final ReadingStatus? status;
  final String? shelfId;
  final bool? onlyFavorites;
  final bool? onlyToRead;
  final String? seriesName;
  final String? tag;
  final String? keyword;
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
    bool? onlyFavorites,
    bool clearOnlyFavorites = false,
    bool? onlyToRead,
    bool clearOnlyToRead = false,
    String? seriesName,
    bool clearSeriesName = false,
    String? tag,
    bool clearTag = false,
    String? keyword,
    bool clearKeyword = false,
    BooksSortOrder? sortOrder,
  }) {
    return BookFilter(
      author: clearAuthor ? null : (author ?? this.author),
      addedAfter: addedAfter ?? this.addedAfter,
      addedBefore: addedBefore ?? this.addedBefore,
      status: clearStatus ? null : (status ?? this.status),
      shelfId: clearShelf ? null : (shelfId ?? this.shelfId),
      onlyFavorites:
          clearOnlyFavorites ? null : (onlyFavorites ?? this.onlyFavorites),
      onlyToRead: clearOnlyToRead ? null : (onlyToRead ?? this.onlyToRead),
      seriesName: clearSeriesName ? null : (seriesName ?? this.seriesName),
      tag: clearTag ? null : (tag ?? this.tag),
      keyword: clearKeyword ? null : (keyword ?? this.keyword),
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
        other.onlyFavorites == onlyFavorites &&
        other.onlyToRead == onlyToRead &&
        other.seriesName == seriesName &&
        other.tag == tag &&
        other.keyword == keyword &&
        other.sortOrder == sortOrder;
  }

  @override
  int get hashCode => Object.hash(
        author,
        addedAfter,
        addedBefore,
        status,
        shelfId,
        onlyFavorites,
        onlyToRead,
        seriesName,
        tag,
        keyword,
        sortOrder,
      );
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

  /// Link confidence of a shelf chosen by the user. It is above the 0..1 range
  /// of automatic suggestions, so those never override the choice.
  static const double manualShelfConfidence = 2;

  static const String _inboxShelfId = 'shelf_inbox';

  Future<Book?> findById(String bookId) {
    return (select(books)
          ..where((t) => t.id.equals(bookId) & t.deletedAt.isNull()))
        .getSingleOrNull();
  }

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

  Stream<List<String>> watchDistinctSeries() {
    final query = selectOnly(books, distinct: true)
      ..addColumns([books.seriesName])
      ..where(books.deletedAt.isNull() & books.seriesName.isNotNull())
      ..orderBy([OrderingTerm(expression: books.seriesName)]);

    return query.watch().map(
          (rows) => rows
              .map((row) => row.read(books.seriesName))
              .whereType<String>()
              .where((series) => series.trim().isNotEmpty)
              .toList(),
        );
  }

  /// What [bookId] is about: the names of its shelves, then its tags.
  Future<List<String>> subjectsOfBook(String bookId) async {
    final shelfRows = await (select(shelves).join([
      innerJoin(bookShelves, bookShelves.shelfId.equalsExp(shelves.id)),
    ])
          ..where(bookShelves.bookId.equals(bookId)))
        .get();
    final tagRows =
        await (select(bookTags)..where((t) => t.bookId.equals(bookId))).get();
    return {
      for (final row in shelfRows) row.readTable(shelves).name,
      for (final tag in tagRows) tag.tag,
    }.where((s) => s.trim().isNotEmpty).toList();
  }

  Stream<List<String>> watchDistinctTags() {
    final activeBookIds = selectOnly(books)
      ..addColumns([books.id])
      ..where(books.deletedAt.isNull());
    final query = selectOnly(bookTags, distinct: true)
      ..addColumns([bookTags.tag])
      ..where(bookTags.bookId.isInQuery(activeBookIds))
      ..orderBy([OrderingTerm(expression: bookTags.tag)]);

    return query.watch().map(
          (rows) => rows
              .map((row) => row.read(bookTags.tag))
              .whereType<String>()
              .where((tag) => tag.trim().isNotEmpty)
              .toList(),
        );
  }

  /// Watches strictly the books with active reading started (`in_progress`) for
  /// the foreground Reading Desk ("Mesa de Leitura").
  Stream<List<BookWithProgress>> watchInProgressBooks() {
    final query = select(books).join([
      leftOuterJoin(
        readingProgresses,
        readingProgresses.bookId.equalsExp(books.id),
      ),
    ])
      ..where(
        books.deletedAt.isNull() &
            books.readingStatus.equals(ReadingStatus.inProgress.storageValue),
      )
      ..orderBy([
        OrderingTerm.desc(readingProgresses.lastReadAt),
        OrderingTerm.desc(books.updatedAt),
      ]);

    return query.watch().map(
          (rows) => rows
              .map(
                (row) => BookWithProgress(
                  book: row.readTable(books),
                  progress: row.readTableOrNull(readingProgresses),
                ),
              )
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
    if (filter.onlyFavorites == true) {
      query.where(books.isFavorite.equals(true));
    }
    if (filter.onlyToRead == true) {
      query.where(books.isToRead.equals(true));
    }
    if (filter.seriesName != null && filter.seriesName!.trim().isNotEmpty) {
      query.where(books.seriesName.equals(filter.seriesName!.trim()));
    }
    if (filter.tag != null && filter.tag!.trim().isNotEmpty) {
      final trimmedTag = filter.tag!.trim().toLowerCase();
      final matchingTagIds = selectOnly(bookTags)
        ..addColumns([bookTags.bookId])
        ..where(bookTags.tag.lower().equals(trimmedTag));
      query.where(books.id.isInQuery(matchingTagIds));
    }
    if (filter.keyword != null && filter.keyword!.trim().isNotEmpty) {
      final kw = filter.keyword!.trim().toLowerCase();
      final tagMatches = selectOnly(bookTags)
        ..addColumns([bookTags.bookId])
        ..where(bookTags.tag.lower().contains(kw));
      query.where(
        books.title.lower().contains(kw) |
            (books.author.isNotNull() & books.author.lower().contains(kw)) |
            (books.aiSummary.isNotNull() &
                books.aiSummary.lower().contains(kw)) |
            (books.seriesName.isNotNull() &
                books.seriesName.lower().contains(kw)) |
            books.id.isInQuery(tagMatches),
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

      // A finished book stays finished when revisited, until unmarked.
      final wasCompleted =
          book.readingStatus == ReadingStatus.completed.storageValue;
      final nextStatus = wasCompleted
          ? ReadingStatus.completed
          : _deriveStatus(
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

  /// Marks a book as finished, or back to the status its progress implies.
  Future<void> setBookCompleted(String bookId, {required bool completed}) {
    final now = DateTime.now().millisecondsSinceEpoch;
    return transaction(() async {
      final progress = await (select(readingProgresses)
            ..where((t) => t.bookId.equals(bookId)))
          .getSingleOrNull();
      final status = completed
          ? ReadingStatus.completed
          : (progress?.furthestPage ?? 1) > 1
              ? ReadingStatus.inProgress
              : ReadingStatus.unread;

      await (update(books)..where((t) => t.id.equals(bookId))).write(
        BooksCompanion(
          readingStatus: Value(status.storageValue),
          updatedAt: Value(now),
        ),
      );
      await _enqueueSync(
        entityType: 'book',
        entityId: bookId,
        operation: 'upsert',
        payload: {
          'id': bookId,
          'reading_status': status.storageValue,
          'updated_at': now,
        },
        nowMs: now,
      );
    });
  }

  Future<void> renameShelf(String shelfId, String name) {
    final now = DateTime.now().millisecondsSinceEpoch;
    return transaction(() async {
      await (update(shelves)..where((t) => t.id.equals(shelfId))).write(
        ShelvesCompanion(name: Value(name.trim()), updatedAt: Value(now)),
      );
      await _enqueueSync(
        entityType: 'shelf',
        entityId: shelfId,
        operation: 'upsert',
        payload: {'id': shelfId, 'name': name.trim(), 'updated_at': now},
        nowMs: now,
      );
    });
  }

  /// Creates a shelf named [name] holding [bookId].
  Future<void> moveBookToNewShelf(String bookId, String name) {
    return transaction(() async {
      final shelfId = 'shelf_user_${const Uuid().v4()}';
      await into(shelves).insert(
        ShelvesCompanion.insert(
          id: shelfId,
          name: name.trim(),
          isAiGenerated: const Value(false),
          sortOrder: const Value(5),
          updatedAt: DateTime.now().millisecondsSinceEpoch,
        ),
      );
      await moveBookToShelf(bookId, shelfId);
    });
  }

  /// Moves a book to [shelfId] only, dropping shelves left without books.
  Future<void> moveBookToShelf(String bookId, String shelfId) {
    return transaction(() async {
      final previous = await (select(bookShelves)
            ..where((t) => t.bookId.equals(bookId)))
          .get();
      await (delete(bookShelves)..where((t) => t.bookId.equals(bookId))).go();
      await into(bookShelves).insert(
        BookShelvesCompanion.insert(
          bookId: bookId,
          shelfId: shelfId,
          confidence: const Value(manualShelfConfidence),
        ),
      );

      await dropShelvesIfEmpty(previous.map((link) => link.shelfId));

      // The shelf travels with the book, so the move reaches other devices.
      final now = DateTime.now().millisecondsSinceEpoch;
      await (update(books)..where((t) => t.id.equals(bookId)))
          .write(BooksCompanion(updatedAt: Value(now)));
      await _enqueueSync(
        entityType: 'book',
        entityId: bookId,
        operation: 'upsert',
        payload: {'id': bookId, 'shelf_id': shelfId, 'updated_at': now},
        nowMs: now,
      );
    });
  }

  /// Deletes those of [shelfIds] that hold no active book, except the inbox.
  Future<void> dropShelvesIfEmpty(Iterable<String> shelfIds) async {
    for (final shelfId in shelfIds.toSet()) {
      if (shelfId == _inboxShelfId) continue;
      final remaining = await (select(bookShelves).join([
        innerJoin(books, books.id.equalsExp(bookShelves.bookId)),
      ])
            ..where(
              bookShelves.shelfId.equals(shelfId) & books.deletedAt.isNull(),
            ))
          .get();
      if (remaining.isEmpty) {
        await (delete(shelves)..where((t) => t.id.equals(shelfId))).go();
      }
    }
  }

  /// Updates series, quick lists, or preferred TTS language and queues a
  /// compacted book metadata delta for cloud sync.
  Future<void> updateBookOrganization({
    required String bookId,
    String? seriesName,
    bool clearSeries = false,
    int? seriesIndex,
    bool? isFavorite,
    bool? isToRead,
    String? preferredTtsLanguage,
    bool clearPreferredTtsLanguage = false,
  }) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    await transaction(() async {
      final existing = await (select(books)..where((t) => t.id.equals(bookId)))
          .getSingleOrNull();
      if (existing == null) return;

      final nextSeriesName =
          clearSeries ? null : (seriesName ?? existing.seriesName);
      final nextSeriesIndex =
          clearSeries ? null : (seriesIndex ?? existing.seriesIndex);
      final nextFavorite = isFavorite ?? existing.isFavorite;
      final nextToRead = isToRead ?? existing.isToRead;
      final nextLang = clearPreferredTtsLanguage
          ? null
          : (preferredTtsLanguage ?? existing.preferredTtsLanguage);

      await (update(books)..where((t) => t.id.equals(bookId))).write(
        BooksCompanion(
          seriesName: Value(nextSeriesName),
          seriesIndex: Value(nextSeriesIndex),
          isFavorite: Value(nextFavorite),
          isToRead: Value(nextToRead),
          preferredTtsLanguage: Value(nextLang),
          updatedAt: Value(now),
        ),
      );

      await _enqueueSync(
        entityType: 'book',
        entityId: bookId,
        operation: 'upsert',
        payload: {
          'id': bookId,
          'series_name': nextSeriesName,
          'series_index': nextSeriesIndex,
          'is_favorite': nextFavorite,
          'is_to_read': nextToRead,
          'preferred_tts_language': nextLang,
          'updated_at': now,
        },
        nowMs: now,
      );
    });
  }

  /// Persists synchronized TTS position (`lastTtsPage`, `lastTtsSegmentIndex`)
  /// alongside visual reading progress and enqueues a compacted delta.
  Future<void> updateTtsSyncPosition({
    required String bookId,
    required int lastTtsPage,
    required int lastTtsSegmentIndex,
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
          ? lastTtsPage.clamp(1, book.pageCount)
          : (lastTtsPage < 1 ? 1 : lastTtsPage);
      final safeSeg = lastTtsSegmentIndex < 0 ? 0 : lastTtsSegmentIndex;

      if (existingProgress == null) {
        await into(readingProgresses).insert(
          ReadingProgressesCompanion.insert(
            bookId: bookId,
            currentPage: Value(clampedPage),
            furthestPage: Value(clampedPage),
            lastTtsPage: Value(clampedPage),
            lastTtsSegmentIndex: Value(safeSeg),
            lastReadAt: now,
            updatedAt: now,
          ),
        );
      } else {
        await (update(readingProgresses)..where((t) => t.bookId.equals(bookId)))
            .write(
          ReadingProgressesCompanion(
            lastTtsPage: Value(clampedPage),
            lastTtsSegmentIndex: Value(safeSeg),
            updatedAt: Value(now),
          ),
        );
      }

      await _enqueueSync(
        entityType: 'progress',
        entityId: bookId,
        operation: 'upsert',
        payload: {
          'book_id': bookId,
          'last_tts_page': clampedPage,
          'last_tts_segment_index': safeSeg,
          'updated_at': now,
        },
        nowMs: now,
      );
    });
  }

  /// Marks a book's local PDF binary as offloaded while keeping all metadata,
  /// cover thumbnail, reading progress, bookmarks, annotations, and sticky notes.
  /// Leaves `updatedAt` untouched because local disk state is device-specific.
  Future<void> markBookOffloaded(String bookId) async {
    await (update(books)..where((t) => t.id.equals(bookId))).write(
      const BooksCompanion(
        localPdfPath: Value(null),
        isDownloaded: Value(false),
      ),
    );
  }

  /// Re-links a reimported or re-downloaded local PDF binary back to [bookId].
  /// Leaves `updatedAt` untouched because local disk state is device-specific.
  Future<void> markBookDownloaded({
    required String bookId,
    required String localPdfPath,
  }) async {
    await (update(books)..where((t) => t.id.equals(bookId))).write(
      BooksCompanion(
        localPdfPath: Value(localPdfPath),
        isDownloaded: const Value(true),
      ),
    );
  }

  /// Updates visible title and/or author metadata and enqueues a sync delta.
  Future<void> updateBookMetadata({
    required String bookId,
    String? title,
    String? author,
    bool clearAuthor = false,
  }) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    await transaction(() async {
      final existing = await (select(books)..where((t) => t.id.equals(bookId)))
          .getSingleOrNull();
      if (existing == null) return;

      final cleanTitle = title?.trim();
      final nextTitle = (cleanTitle != null && cleanTitle.isNotEmpty)
          ? cleanTitle
          : existing.title;
      final cleanAuthor = author?.trim();
      final nextAuthor = clearAuthor
          ? null
          : (cleanAuthor != null
              ? (cleanAuthor.isEmpty ? null : cleanAuthor)
              : existing.author);

      await (update(books)..where((t) => t.id.equals(bookId))).write(
        BooksCompanion(
          title: Value(nextTitle),
          author: Value(nextAuthor),
          updatedAt: Value(now),
        ),
      );

      await _enqueueSync(
        entityType: 'book',
        entityId: bookId,
        operation: 'upsert',
        payload: {
          'id': bookId,
          'title': nextTitle,
          'author': nextAuthor,
          'updated_at': now,
        },
        nowMs: now,
      );
    });
  }

  /// Updates the rendered high-resolution cover thumbnail and dominant spine color.
  Future<void> updateBookCover({
    required String bookId,
    required String coverImagePath,
    required String spineColorHex,
  }) async {
    await (update(books)..where((t) => t.id.equals(bookId))).write(
      BooksCompanion(
        coverImagePath: Value(coverImagePath),
        spineColorHex: Value(spineColorHex),
        updatedAt: Value(DateTime.now().millisecondsSinceEpoch),
      ),
    );
  }

  /// Records the remote cloud backup metadata (`cloudProvider`, `cloudFileId`)
  /// after an upload/deduplication completes without emitting delta churn.
  Future<void> updateCloudBackupInfo({
    required String bookId,
    required String cloudProvider,
    required String cloudFileId,
  }) async {
    await (update(books)..where((t) => t.id.equals(bookId))).write(
      BooksCompanion(
        cloudProvider: Value(cloudProvider),
        cloudFileId: Value(cloudFileId),
      ),
    );
  }

  /// Lists active downloaded local books not yet backed up on [providerId].
  Future<List<Book>> listBooksPendingCloudUpload({
    required String providerId,
  }) {
    return (select(books)
          ..where(
            (t) =>
                t.deletedAt.isNull() &
                t.isDownloaded.equals(true) &
                t.localPdfPath.isNotNull() &
                (t.cloudFileId.isNull() |
                    t.cloudProvider.equals(providerId).not()),
          )
          ..orderBy([(t) => OrderingTerm.asc(t.addedAt)]))
        .get();
  }

  /// Soft-deletes a book locally (`deletedAt` tombstone), clears its local PDF
  /// path reference, and enqueues a compacted `delete` delta for cloud sync.
  Future<void> softDeleteBook(String bookId) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    await transaction(() async {
      final existing = await (select(books)..where((t) => t.id.equals(bookId)))
          .getSingleOrNull();
      if (existing == null) return;

      await (update(books)..where((t) => t.id.equals(bookId))).write(
        BooksCompanion(
          deletedAt: Value(now),
          updatedAt: Value(now),
          localPdfPath: const Value(null),
          isDownloaded: const Value(false),
        ),
      );

      await _enqueueSync(
        entityType: 'book',
        entityId: bookId,
        operation: 'delete',
        payload: {
          'id': bookId,
          'deleted_at': now,
          'updated_at': now,
        },
        nowMs: now,
      );
    });
  }

  /// Lists downloaded active books sorted oldest-read first for LRU cache eviction.
  Future<List<BookWithProgress>> listDownloadedBooksLeastRecentlyRead() async {
    final query = select(books).join([
      leftOuterJoin(
        readingProgresses,
        readingProgresses.bookId.equalsExp(books.id),
      ),
    ])
      ..where(
        books.deletedAt.isNull() &
            books.isDownloaded.equals(true) &
            books.localPdfPath.isNotNull(),
      );

    final rows = await query.get();
    final items = rows
        .map(
          (row) => BookWithProgress(
            book: row.readTable(books),
            progress: row.readTableOrNull(readingProgresses),
          ),
        )
        .toList();

    items.sort((a, b) {
      final aLast = a.progress?.lastReadAt ?? a.book.addedAt;
      final bLast = b.progress?.lastReadAt ?? b.book.addedAt;
      return aLast.compareTo(bLast);
    });
    return items;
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
  }) {
    return enqueueCompactedSyncEntry(
      db: attachedDatabase,
      entityType: entityType,
      entityId: entityId,
      operation: operation,
      payload: payload,
      nowMs: nowMs,
    );
  }
}
