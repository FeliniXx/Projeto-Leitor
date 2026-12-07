// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'sync_dao.dart';

// ignore_for_file: type=lint
mixin _$SyncDaoMixin on DatabaseAccessor<AppDatabase> {
  $BooksTable get books => attachedDatabase.books;
  $ReadingProgressesTable get readingProgresses =>
      attachedDatabase.readingProgresses;
  $AnnotationsTable get annotations => attachedDatabase.annotations;
  $StickyNotesTable get stickyNotes => attachedDatabase.stickyNotes;
  $BookmarksTable get bookmarks => attachedDatabase.bookmarks;
  $SyncQueueEntriesTable get syncQueueEntries =>
      attachedDatabase.syncQueueEntries;
  SyncDaoManager get managers => SyncDaoManager(this);
}

class SyncDaoManager {
  final _$SyncDaoMixin _db;
  SyncDaoManager(this._db);
  $$BooksTableTableManager get books =>
      $$BooksTableTableManager(_db.attachedDatabase, _db.books);
  $$ReadingProgressesTableTableManager get readingProgresses =>
      $$ReadingProgressesTableTableManager(
          _db.attachedDatabase, _db.readingProgresses);
  $$AnnotationsTableTableManager get annotations =>
      $$AnnotationsTableTableManager(_db.attachedDatabase, _db.annotations);
  $$StickyNotesTableTableManager get stickyNotes =>
      $$StickyNotesTableTableManager(_db.attachedDatabase, _db.stickyNotes);
  $$BookmarksTableTableManager get bookmarks =>
      $$BookmarksTableTableManager(_db.attachedDatabase, _db.bookmarks);
  $$SyncQueueEntriesTableTableManager get syncQueueEntries =>
      $$SyncQueueEntriesTableTableManager(
          _db.attachedDatabase, _db.syncQueueEntries);
}
