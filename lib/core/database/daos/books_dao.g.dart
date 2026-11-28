// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'books_dao.dart';

// ignore_for_file: type=lint
mixin _$BooksDaoMixin on DatabaseAccessor<AppDatabase> {
  $BooksTable get books => attachedDatabase.books;
  $ShelvesTable get shelves => attachedDatabase.shelves;
  $BookShelvesTable get bookShelves => attachedDatabase.bookShelves;
  $ReadingProgressesTable get readingProgresses =>
      attachedDatabase.readingProgresses;
  $BookTagsTable get bookTags => attachedDatabase.bookTags;
  $SyncQueueEntriesTable get syncQueueEntries =>
      attachedDatabase.syncQueueEntries;
  BooksDaoManager get managers => BooksDaoManager(this);
}

class BooksDaoManager {
  final _$BooksDaoMixin _db;
  BooksDaoManager(this._db);
  $$BooksTableTableManager get books =>
      $$BooksTableTableManager(_db.attachedDatabase, _db.books);
  $$ShelvesTableTableManager get shelves =>
      $$ShelvesTableTableManager(_db.attachedDatabase, _db.shelves);
  $$BookShelvesTableTableManager get bookShelves =>
      $$BookShelvesTableTableManager(_db.attachedDatabase, _db.bookShelves);
  $$ReadingProgressesTableTableManager get readingProgresses =>
      $$ReadingProgressesTableTableManager(
          _db.attachedDatabase, _db.readingProgresses);
  $$BookTagsTableTableManager get bookTags =>
      $$BookTagsTableTableManager(_db.attachedDatabase, _db.bookTags);
  $$SyncQueueEntriesTableTableManager get syncQueueEntries =>
      $$SyncQueueEntriesTableTableManager(
          _db.attachedDatabase, _db.syncQueueEntries);
}
