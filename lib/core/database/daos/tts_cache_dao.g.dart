// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'tts_cache_dao.dart';

// ignore_for_file: type=lint
mixin _$TtsCacheDaoMixin on DatabaseAccessor<AppDatabase> {
  $BooksTable get books => attachedDatabase.books;
  $TtsAudioCachesTable get ttsAudioCaches => attachedDatabase.ttsAudioCaches;
  TtsCacheDaoManager get managers => TtsCacheDaoManager(this);
}

class TtsCacheDaoManager {
  final _$TtsCacheDaoMixin _db;
  TtsCacheDaoManager(this._db);
  $$BooksTableTableManager get books =>
      $$BooksTableTableManager(_db.attachedDatabase, _db.books);
  $$TtsAudioCachesTableTableManager get ttsAudioCaches =>
      $$TtsAudioCachesTableTableManager(
          _db.attachedDatabase, _db.ttsAudioCaches);
}
