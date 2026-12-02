// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'annotations_dao.dart';

// ignore_for_file: type=lint
mixin _$AnnotationsDaoMixin on DatabaseAccessor<AppDatabase> {
  $BooksTable get books => attachedDatabase.books;
  $AnnotationsTable get annotations => attachedDatabase.annotations;
  $StickyNotesTable get stickyNotes => attachedDatabase.stickyNotes;
  $SyncQueueEntriesTable get syncQueueEntries =>
      attachedDatabase.syncQueueEntries;
  AnnotationsDaoManager get managers => AnnotationsDaoManager(this);
}

class AnnotationsDaoManager {
  final _$AnnotationsDaoMixin _db;
  AnnotationsDaoManager(this._db);
  $$BooksTableTableManager get books =>
      $$BooksTableTableManager(_db.attachedDatabase, _db.books);
  $$AnnotationsTableTableManager get annotations =>
      $$AnnotationsTableTableManager(_db.attachedDatabase, _db.annotations);
  $$StickyNotesTableTableManager get stickyNotes =>
      $$StickyNotesTableTableManager(_db.attachedDatabase, _db.stickyNotes);
  $$SyncQueueEntriesTableTableManager get syncQueueEntries =>
      $$SyncQueueEntriesTableTableManager(
          _db.attachedDatabase, _db.syncQueueEntries);
}
