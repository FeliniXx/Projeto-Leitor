import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/database/app_database.dart';
import '../../core/database/daos/annotations_dao.dart';
import '../../core/database/daos/bookmarks_dao.dart';
import '../../core/database/daos/books_dao.dart';
import '../../core/database/daos/curator_dao.dart';
import '../../core/database/daos/focus_dao.dart';
import '../../core/database/daos/search_dao.dart';
import '../../core/database/daos/sync_dao.dart';
import '../../core/database/daos/tts_cache_dao.dart';
import '../../core/storage/cache_eviction_service.dart';
import '../../core/storage/file_vault.dart';

final appDatabaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(db.close);
  return db;
});

final booksDaoProvider = Provider<BooksDao>((ref) {
  return ref.watch(appDatabaseProvider).booksDao;
});

final annotationsDaoProvider = Provider<AnnotationsDao>((ref) {
  return ref.watch(appDatabaseProvider).annotationsDao;
});

final bookmarksDaoProvider = Provider<BookmarksDao>((ref) {
  return ref.watch(appDatabaseProvider).bookmarksDao;
});

final searchDaoProvider = Provider<SearchDao>((ref) {
  return ref.watch(appDatabaseProvider).searchDao;
});

final curatorDaoProvider = Provider<CuratorDao>((ref) {
  return ref.watch(appDatabaseProvider).curatorDao;
});

final ttsCacheDaoProvider = Provider<TtsCacheDao>((ref) {
  return ref.watch(appDatabaseProvider).ttsCacheDao;
});

final focusDaoProvider = Provider<FocusDao>((ref) {
  return ref.watch(appDatabaseProvider).focusDao;
});

final syncDaoProvider = Provider<SyncDao>((ref) {
  return ref.watch(appDatabaseProvider).syncDao;
});

final fileVaultProvider = Provider<FileVault>((ref) {
  return FileVault();
});

final cacheEvictionServiceProvider = Provider<CacheEvictionService>((ref) {
  return CacheEvictionService(
    fileVault: ref.watch(fileVaultProvider),
    booksDao: ref.watch(booksDaoProvider),
    ttsCacheDao: ref.watch(ttsCacheDaoProvider),
  );
});
