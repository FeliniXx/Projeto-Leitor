// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'curator_dao.dart';

// ignore_for_file: type=lint
mixin _$CuratorDaoMixin on DatabaseAccessor<AppDatabase> {
  $BooksTable get books => attachedDatabase.books;
  $ShelvesTable get shelves => attachedDatabase.shelves;
  $BookShelvesTable get bookShelves => attachedDatabase.bookShelves;
  $BookTagsTable get bookTags => attachedDatabase.bookTags;
  $CuratorProfilesTable get curatorProfiles => attachedDatabase.curatorProfiles;
  $SyncQueueEntriesTable get syncQueueEntries =>
      attachedDatabase.syncQueueEntries;
  CuratorDaoManager get managers => CuratorDaoManager(this);
}

class CuratorDaoManager {
  final _$CuratorDaoMixin _db;
  CuratorDaoManager(this._db);
  $$BooksTableTableManager get books =>
      $$BooksTableTableManager(_db.attachedDatabase, _db.books);
  $$ShelvesTableTableManager get shelves =>
      $$ShelvesTableTableManager(_db.attachedDatabase, _db.shelves);
  $$BookShelvesTableTableManager get bookShelves =>
      $$BookShelvesTableTableManager(_db.attachedDatabase, _db.bookShelves);
  $$BookTagsTableTableManager get bookTags =>
      $$BookTagsTableTableManager(_db.attachedDatabase, _db.bookTags);
  $$CuratorProfilesTableTableManager get curatorProfiles =>
      $$CuratorProfilesTableTableManager(
          _db.attachedDatabase, _db.curatorProfiles);
  $$SyncQueueEntriesTableTableManager get syncQueueEntries =>
      $$SyncQueueEntriesTableTableManager(
          _db.attachedDatabase, _db.syncQueueEntries);
}
