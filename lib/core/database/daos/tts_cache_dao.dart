import 'package:drift/drift.dart';

import '../app_database.dart';
import '../tables/tables.dart';

part 'tts_cache_dao.g.dart';

@DriftAccessor(tables: [TtsAudioCaches])
class TtsCacheDao extends DatabaseAccessor<AppDatabase>
    with _$TtsCacheDaoMixin {
  TtsCacheDao(super.db);

  Future<TtsAudioCache?> findByKey(String key) {
    return (select(ttsAudioCaches)..where((t) => t.cacheKey.equals(key)))
        .getSingleOrNull();
  }

  Future<void> upsert(TtsAudioCachesCompanion entry) {
    return into(ttsAudioCaches).insertOnConflictUpdate(entry);
  }

  Future<void> touch(String key) {
    return (update(ttsAudioCaches)..where((t) => t.cacheKey.equals(key)))
        .write(
      TtsAudioCachesCompanion(
        lastAccessedAt: Value(DateTime.now().millisecondsSinceEpoch),
      ),
    );
  }

  Future<void> deleteByKey(String key) {
    return (delete(ttsAudioCaches)..where((t) => t.cacheKey.equals(key))).go();
  }

  /// Oldest-accessed first; used for LRU eviction.
  Future<List<TtsAudioCache>> listLeastRecentlyUsed() {
    return (select(ttsAudioCaches)
          ..orderBy([(t) => OrderingTerm.asc(t.lastAccessedAt)]))
        .get();
  }

  Future<int> countForBook(String bookId) async {
    final row = await customSelect(
      'SELECT COUNT(*) AS cnt FROM tts_audio_caches WHERE book_id = ?',
      variables: [Variable.withString(bookId)],
      readsFrom: {ttsAudioCaches},
    ).getSingle();
    return row.read<int>('cnt');
  }

  /// Distinct pages of [bookId] that have at least one narrated (cached) segment.
  Future<List<int>> narratedPages(String bookId) async {
    final rows = await customSelect(
      'SELECT DISTINCT page_number AS p FROM tts_audio_caches '
      'WHERE book_id = ? ORDER BY page_number',
      variables: [Variable.withString(bookId)],
      readsFrom: {ttsAudioCaches},
    ).get();
    return rows.map((r) => r.read<int>('p')).toList(growable: false);
  }
}
