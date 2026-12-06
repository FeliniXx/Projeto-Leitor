import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../core/database/app_database.dart';
import '../../core/database/daos/annotations_dao.dart';
import '../../core/database/daos/books_dao.dart';
import '../../core/database/daos/curator_dao.dart';
import '../../core/database/daos/focus_dao.dart';
import '../../core/database/daos/search_dao.dart';
import '../../core/database/daos/sync_dao.dart';
import '../../core/database/daos/tts_cache_dao.dart';
import '../../core/network/oauth2_pkce_client.dart';
import '../../core/network/secure_token_store.dart';
import '../../core/storage/file_vault.dart';
import '../../features/ai_indexing/application/auto_shelf_service.dart';
import '../../features/ai_indexing/domain/embedding_provider.dart';
import '../../features/ai_indexing/domain/llm_client.dart';
import '../../features/bookshelf/domain/bookshelf_metrics.dart';
import '../../features/bookshelf/presentation/widgets/library_filter_bar.dart';
import '../../features/curator_search/domain/hybrid_search_engine.dart';
import '../../features/focus_mode/domain/focus_mode_bridge.dart';
import '../../features/focus_mode/domain/focus_session_controller.dart';
import '../../features/sync/application/sync_engine.dart';
import '../../features/sync/domain/cloud_storage_provider.dart';
import '../../features/tts_audio/domain/tts_orchestrator.dart';
import '../../features/tts_audio/domain/tts_page_content.dart';
import '../../features/tts_audio/domain/tts_ports.dart';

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

final searchDaoProvider = Provider<SearchDao>((ref) {
  return ref.watch(appDatabaseProvider).searchDao;
});

final curatorDaoProvider = Provider<CuratorDao>((ref) {
  return ref.watch(appDatabaseProvider).curatorDao;
});

final fileVaultProvider = Provider<FileVault>((ref) {
  return FileVault();
});

final embeddingProvider = Provider<EmbeddingProvider>((ref) {
  return const LocalSemanticEmbeddingProvider();
});

final llmClientProvider = Provider<LlmClient>((ref) {
  return const OfflineCuratorLlmClient();
});

final autoShelfServiceProvider = Provider<AutoShelfService>((ref) {
  return AutoShelfService(
    curatorDao: ref.watch(curatorDaoProvider),
    searchDao: ref.watch(searchDaoProvider),
    booksDao: ref.watch(booksDaoProvider),
    llmClient: ref.watch(llmClientProvider),
  );
});

final hybridSearchEngineProvider = Provider<HybridSearchEngine>((ref) {
  return HybridSearchEngine(
    searchDao: ref.watch(searchDaoProvider),
    embeddingProvider: ref.watch(embeddingProvider),
  );
});

final curatorProfileProvider = StreamProvider<CuratorProfile?>((ref) {
  return ref.watch(curatorDaoProvider).watchProfile();
});

class BookFilterNotifier extends Notifier<BookFilter> {
  @override
  BookFilter build() => const BookFilter();

  void update(BookFilter next) => state = next;

  void reset() => state = const BookFilter();
}

final bookFilterProvider = NotifierProvider<BookFilterNotifier, BookFilter>(
  BookFilterNotifier.new,
);

class DateFilterPresetNotifier extends Notifier<DateFilterPreset> {
  @override
  DateFilterPreset build() => DateFilterPreset.all;

  void setPreset(DateFilterPreset preset) => state = preset;
}

final dateFilterPresetProvider =
    NotifierProvider<DateFilterPresetNotifier, DateFilterPreset>(
  DateFilterPresetNotifier.new,
);

final filteredBooksProvider = StreamProvider<List<BookWithProgress>>((ref) {
  final dao = ref.watch(booksDaoProvider);
  final filter = ref.watch(bookFilterProvider);
  return dao.watchFilteredBooks(filter);
});

final shelvesProvider = StreamProvider<List<Shelf>>((ref) {
  return ref.watch(booksDaoProvider).watchShelves();
});

final bookShelfLinksProvider = StreamProvider<List<BookShelf>>((ref) {
  return ref.watch(booksDaoProvider).watchBookShelfLinks();
});

final bookshelfGroupsProvider = Provider<AsyncValue<List<BookshelfGroup>>>((ref) {
  final shelvesAsync = ref.watch(shelvesProvider);
  final linksAsync = ref.watch(bookShelfLinksProvider);
  final booksAsync = ref.watch(filteredBooksProvider);

  if (shelvesAsync.hasError) {
    return AsyncValue.error(shelvesAsync.error!, shelvesAsync.stackTrace!);
  }
  if (linksAsync.hasError) {
    return AsyncValue.error(linksAsync.error!, linksAsync.stackTrace!);
  }
  if (booksAsync.hasError) {
    return AsyncValue.error(booksAsync.error!, booksAsync.stackTrace!);
  }
  if (!shelvesAsync.hasValue || !linksAsync.hasValue || !booksAsync.hasValue) {
    return const AsyncValue.loading();
  }

  return AsyncValue.data(
    BookshelfMetrics.groupBooksByShelf(
      shelves: shelvesAsync.requireValue,
      links: linksAsync.requireValue,
      books: booksAsync.requireValue,
    ),
  );
});

final distinctAuthorsProvider = StreamProvider<List<String>>((ref) {
  return ref.watch(booksDaoProvider).watchDistinctAuthors();
});

// ── Milestone 4: hybrid TTS + Focus Mode ───────────────────────────────────

final ttsCacheDaoProvider = Provider<TtsCacheDao>((ref) {
  return ref.watch(appDatabaseProvider).ttsCacheDao;
});

final focusDaoProvider = Provider<FocusDao>((ref) {
  return ref.watch(appDatabaseProvider).focusDao;
});

/// Cloned-voice credentials. Kept **in memory only** for now: persist them with
/// a secure store (Android Keystore / iOS Keychain) before shipping.
class VoiceCloneConfig {
  const VoiceCloneConfig({required this.apiKey, required this.voiceId});
  final String apiKey;
  final String voiceId;
}

class VoiceCloneConfigNotifier extends Notifier<VoiceCloneConfig?> {
  @override
  VoiceCloneConfig? build() => null;

  void set(VoiceCloneConfig? config) => state = config;
}

final voiceCloneConfigProvider =
    NotifierProvider<VoiceCloneConfigNotifier, VoiceCloneConfig?>(
  VoiceCloneConfigNotifier.new,
);

class TtsSettings {
  const TtsSettings({this.useClonedVoice = false, this.speed = 1.0});
  final bool useClonedVoice;
  final double speed;

  TtsSettings copyWith({bool? useClonedVoice, double? speed}) => TtsSettings(
        useClonedVoice: useClonedVoice ?? this.useClonedVoice,
        speed: speed ?? this.speed,
      );
}

class TtsSettingsNotifier extends Notifier<TtsSettings> {
  @override
  TtsSettings build() => const TtsSettings();

  void update(TtsSettings next) => state = next;
}

final ttsSettingsProvider =
    NotifierProvider<TtsSettingsNotifier, TtsSettings>(TtsSettingsNotifier.new);

final ttsBridgeProvider = Provider<MethodChannelTtsBridge>((ref) {
  return MethodChannelTtsBridge();
});

/// Cheap reachability probe (cached for 20 s) used to decide cloud vs native voice.
final networkProbeProvider = Provider<Future<bool> Function()>((ref) {
  var lastCheck = DateTime.fromMillisecondsSinceEpoch(0);
  var lastResult = false;
  return () async {
    final now = DateTime.now();
    if (now.difference(lastCheck) < const Duration(seconds: 20)) {
      return lastResult;
    }
    try {
      final r = await InternetAddress.lookup('example.com')
          .timeout(const Duration(seconds: 2));
      lastResult = r.isNotEmpty && r.first.rawAddress.isNotEmpty;
    } catch (_) {
      lastResult = false;
    }
    lastCheck = now;
    return lastResult;
  };
});

final ttsOrchestratorProvider = Provider<TtsOrchestrator>((ref) {
  final bridge = ref.watch(ttsBridgeProvider);
  final orchestrator = TtsOrchestrator(
    cacheDao: ref.watch(ttsCacheDaoProvider),
    nativeEngine: bridge,
    filePlayer: bridge.asFilePlayer,
    nowPlaying: bridge,
    remoteCommands: bridge.remoteCommands,
    isOnline: ref.watch(networkProbeProvider),
    cacheDirectory: () async {
      final base = await getApplicationSupportDirectory();
      return Directory(p.join(base.path, 'tts_cache'));
    },
    cloneClient: () {
      final cfg = ref.read(voiceCloneConfigProvider);
      if (cfg == null || cfg.apiKey.trim().isEmpty) return null;
      return HttpVoiceCloneClient(apiKey: cfg.apiKey.trim());
    },
  );
  ref.onDispose(() => unawaited(orchestrator.dispose()));
  return orchestrator;
});

final ttsPlaybackStateProvider = StreamProvider<TtsPlaybackState>((ref) {
  return ref.watch(ttsOrchestratorProvider).states;
});

class TtsHighlightNotifier extends Notifier<TtsHighlight?> {
  @override
  TtsHighlight? build() => null;

  void set(TtsHighlight? value) => state = value;
}

final ttsHighlightProvider =
    NotifierProvider<TtsHighlightNotifier, TtsHighlight?>(
  TtsHighlightNotifier.new,
);

final focusBridgeProvider = Provider<FocusModeBridge>((ref) {
  return MethodChannelFocusBridge();
});

final focusSessionControllerProvider = Provider<FocusSessionController>((ref) {
  final controller = FocusSessionController(
    dao: ref.watch(focusDaoProvider),
    bridge: ref.watch(focusBridgeProvider),
  );
  unawaited(controller.recoverPendingRestore());
  ref.onDispose(() => unawaited(controller.dispose()));
  return controller;
});

final focusSessionStateProvider = StreamProvider<FocusSessionState>((ref) {
  return ref.watch(focusSessionControllerProvider).states;
});

// ── Milestone 5: Cloud Sync (Drive, OneDrive, Dropbox) & OAuth2 PKCE ───────

final syncDaoProvider = Provider<SyncDao>((ref) {
  return ref.watch(appDatabaseProvider).syncDao;
});

final secureTokenStoreProvider = Provider<SecureTokenStore>((ref) {
  return MethodChannelSecureTokenStore();
});

final oauth2PkceClientProvider = Provider<OAuth2PkceClient>((ref) {
  return OAuth2PkceClient(tokenStore: ref.watch(secureTokenStoreProvider));
});

class ActiveCloudProviderNotifier extends Notifier<CloudProviderType?> {
  @override
  CloudProviderType? build() => null;

  void select(CloudProviderType? type) => state = type;
}

final activeCloudProviderTypeProvider =
    NotifierProvider<ActiveCloudProviderNotifier, CloudProviderType?>(
  ActiveCloudProviderNotifier.new,
);

final cloudStorageProvider = Provider<CloudStorageProvider?>((ref) => null);

final pendingCloudSyncCountProvider = StreamProvider<int>((ref) {
  return ref.watch(syncDaoProvider).watchPendingCloudCount();
});

final syncEngineProvider = Provider<SyncEngine>((ref) {
  final engine = SyncEngine(
    syncDao: ref.watch(syncDaoProvider),
    deviceId: 'local-device',
    providerResolver: () => ref.read(cloudStorageProvider),
    isOnline: ref.watch(networkProbeProvider),
  );
  ref.onDispose(() => unawaited(engine.dispose()));
  return engine;
});

final syncStateProvider = StreamProvider<SyncState>((ref) {
  return ref.watch(syncEngineProvider).states;
});
