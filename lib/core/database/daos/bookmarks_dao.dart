import 'package:drift/drift.dart';

import '../app_database.dart';
import '../tables/tables.dart';
import 'sync_queue_compactor.dart';

part 'bookmarks_dao.g.dart';

/// Manages named per-book bookmarks with soft delete and compacted cloud sync.
@DriftAccessor(tables: [Bookmarks, SyncQueueEntries])
class BookmarksDao extends DatabaseAccessor<AppDatabase>
    with _$BookmarksDaoMixin {
  BookmarksDao(super.db);

  Stream<List<Bookmark>> watchBookBookmarks(String bookId) {
    return (select(bookmarks)
          ..where((t) => t.bookId.equals(bookId) & t.deletedAt.isNull())
          ..orderBy([
            (t) => OrderingTerm.asc(t.pageNumber),
            (t) => OrderingTerm.asc(t.createdAt),
          ]))
        .watch();
  }

  Stream<List<Bookmark>> watchPageBookmarks(String bookId, int pageNumber) {
    return (select(bookmarks)
          ..where(
            (t) =>
                t.bookId.equals(bookId) &
                t.pageNumber.equals(pageNumber) &
                t.deletedAt.isNull(),
          )
          ..orderBy([(t) => OrderingTerm.asc(t.createdAt)]))
        .watch();
  }

  Future<List<Bookmark>> getBookBookmarks(String bookId) {
    return (select(bookmarks)
          ..where((t) => t.bookId.equals(bookId) & t.deletedAt.isNull())
          ..orderBy([
            (t) => OrderingTerm.asc(t.pageNumber),
            (t) => OrderingTerm.asc(t.createdAt),
          ]))
        .get();
  }

  Future<void> upsertBookmark(BookmarksCompanion companion) {
    final now = DateTime.now().millisecondsSinceEpoch;
    return transaction(() async {
      await into(bookmarks).insertOnConflictUpdate(companion);
      final id = companion.id.value;
      await enqueueCompactedSyncEntry(
        db: attachedDatabase,
        entityType: 'bookmark',
        entityId: id,
        operation: 'upsert',
        payload: {
          'id': id,
          'book_id': companion.bookId.value,
          'page_number': companion.pageNumber.value,
          'label': companion.label.value,
          'note': companion.note.present ? companion.note.value : null,
          'updated_at':
              companion.updatedAt.present ? companion.updatedAt.value : now,
        },
        nowMs: now,
      );
    });
  }

  Future<void> renameBookmark(
    String id, {
    required String label,
    String? note,
  }) {
    final now = DateTime.now().millisecondsSinceEpoch;
    return transaction(() async {
      final existing = await (select(bookmarks)..where((t) => t.id.equals(id)))
          .getSingleOrNull();
      if (existing == null) return;

      await (update(bookmarks)..where((t) => t.id.equals(id))).write(
        BookmarksCompanion(
          label: Value(label),
          note: note != null ? Value(note) : const Value.absent(),
          updatedAt: Value(now),
        ),
      );

      await enqueueCompactedSyncEntry(
        db: attachedDatabase,
        entityType: 'bookmark',
        entityId: id,
        operation: 'upsert',
        payload: {
          'id': id,
          'book_id': existing.bookId,
          'page_number': existing.pageNumber,
          'label': label,
          'note': note ?? existing.note,
          'updated_at': now,
        },
        nowMs: now,
      );
    });
  }

  /// Reverts [softDeleteBookmark], keeping the original label and note.
  Future<void> restoreBookmark(String id) {
    final now = DateTime.now().millisecondsSinceEpoch;
    return transaction(() async {
      final existing = await (select(bookmarks)..where((t) => t.id.equals(id)))
          .getSingleOrNull();
      if (existing == null || existing.deletedAt == null) return;

      await upsertBookmark(
        existing
            .copyWith(deletedAt: const Value(null), updatedAt: now)
            .toCompanion(false),
      );
    });
  }

  Future<void> softDeleteBookmark(String id) {
    final now = DateTime.now().millisecondsSinceEpoch;
    return transaction(() async {
      await (update(bookmarks)..where((t) => t.id.equals(id))).write(
        BookmarksCompanion(
          deletedAt: Value(now),
          updatedAt: Value(now),
        ),
      );
      await enqueueCompactedSyncEntry(
        db: attachedDatabase,
        entityType: 'bookmark',
        entityId: id,
        operation: 'delete',
        payload: {'id': id, 'deleted_at': now},
        nowMs: now,
      );
    });
  }
}
