// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'focus_dao.dart';

// ignore_for_file: type=lint
mixin _$FocusDaoMixin on DatabaseAccessor<AppDatabase> {
  $BooksTable get books => attachedDatabase.books;
  $FocusSessionsTable get focusSessions => attachedDatabase.focusSessions;
  FocusDaoManager get managers => FocusDaoManager(this);
}

class FocusDaoManager {
  final _$FocusDaoMixin _db;
  FocusDaoManager(this._db);
  $$BooksTableTableManager get books =>
      $$BooksTableTableManager(_db.attachedDatabase, _db.books);
  $$FocusSessionsTableTableManager get focusSessions =>
      $$FocusSessionsTableTableManager(_db.attachedDatabase, _db.focusSessions);
}
