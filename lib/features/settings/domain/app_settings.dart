import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../../core/storage/cache_eviction_service.dart';
import '../../reader/domain/page_turn_mode.dart';

/// User preferences persisted locally on-device for instant offline startup.
class AppSettings {
  static const int readerGuideReappearDays = 14;

  const AppSettings({
    this.enableEntranceAnimation = true,
    this.enableWakeWord = false,
    this.curatorSpokenGreeting = true,
    this.stylusOnlyAnnotation = true,
    this.maxTtsCacheMb = 300,
    this.maxPdfVaultMb = 2048,
    this.autoSyncEnabled = true,
    this.autoSyncOnWifiOnly = true,
    this.readerGuideLastSeenAtMs,
    this.lastReaderOpenedAtMs,
    this.pageTurnMode = PageTurnMode.curl,
    this.shelfBookends = const {},
  });

  final bool enableEntranceAnimation;
  final bool enableWakeWord;
  final bool curatorSpokenGreeting;
  final bool stylusOnlyAnnotation;
  final int maxTtsCacheMb;
  final int maxPdfVaultMb;
  final bool autoSyncEnabled;
  final bool autoSyncOnWifiOnly;
  final int? readerGuideLastSeenAtMs;
  final int? lastReaderOpenedAtMs;
  final PageTurnMode pageTurnMode;

  /// Bookend style the reader chose for each shelf, by shelf id. Shelves
  /// missing here keep the one picked for them.
  final Map<String, String> shelfBookends;

  bool shouldShowReaderGuide(DateTime now) {
    if (readerGuideLastSeenAtMs == null) return true;
    final lastOpened = lastReaderOpenedAtMs;
    if (lastOpened == null) return false;
    const thresholdMs = readerGuideReappearDays * Duration.millisecondsPerDay;
    return now.millisecondsSinceEpoch - lastOpened >= thresholdMs;
  }

  CacheQuotaPolicy toCacheQuotaPolicy() {
    final safeTtsMb = maxTtsCacheMb.clamp(50, 2048);
    final safePdfMb = maxPdfVaultMb.clamp(256, 32768);
    return CacheQuotaPolicy(
      maxTtsCacheBytes: safeTtsMb * 1024 * 1024,
      maxPdfVaultBytes: safePdfMb * 1024 * 1024,
    );
  }

  AppSettings copyWith({
    bool? enableEntranceAnimation,
    bool? enableWakeWord,
    bool? curatorSpokenGreeting,
    bool? stylusOnlyAnnotation,
    int? maxTtsCacheMb,
    int? maxPdfVaultMb,
    bool? autoSyncEnabled,
    bool? autoSyncOnWifiOnly,
    int? readerGuideLastSeenAtMs,
    bool clearReaderGuideLastSeen = false,
    int? lastReaderOpenedAtMs,
    bool clearLastReaderOpened = false,
    PageTurnMode? pageTurnMode,
    Map<String, String>? shelfBookends,
  }) {
    return AppSettings(
      enableEntranceAnimation:
          enableEntranceAnimation ?? this.enableEntranceAnimation,
      enableWakeWord: enableWakeWord ?? this.enableWakeWord,
      curatorSpokenGreeting:
          curatorSpokenGreeting ?? this.curatorSpokenGreeting,
      stylusOnlyAnnotation: stylusOnlyAnnotation ?? this.stylusOnlyAnnotation,
      maxTtsCacheMb: (maxTtsCacheMb ?? this.maxTtsCacheMb).clamp(50, 2048),
      maxPdfVaultMb: (maxPdfVaultMb ?? this.maxPdfVaultMb).clamp(256, 32768),
      autoSyncEnabled: autoSyncEnabled ?? this.autoSyncEnabled,
      autoSyncOnWifiOnly: autoSyncOnWifiOnly ?? this.autoSyncOnWifiOnly,
      readerGuideLastSeenAtMs: clearReaderGuideLastSeen
          ? null
          : (readerGuideLastSeenAtMs ?? this.readerGuideLastSeenAtMs),
      lastReaderOpenedAtMs: clearLastReaderOpened
          ? null
          : (lastReaderOpenedAtMs ?? this.lastReaderOpenedAtMs),
      pageTurnMode: pageTurnMode ?? this.pageTurnMode,
      shelfBookends: shelfBookends ?? this.shelfBookends,
    );
  }

  Map<String, Object?> toJson() => {
        'v': 1,
        'enableEntranceAnimation': enableEntranceAnimation,
        'enableWakeWord': enableWakeWord,
        'curatorSpokenGreeting': curatorSpokenGreeting,
        'stylusOnlyAnnotation': stylusOnlyAnnotation,
        'maxTtsCacheMb': maxTtsCacheMb,
        'maxPdfVaultMb': maxPdfVaultMb,
        'autoSyncEnabled': autoSyncEnabled,
        'autoSyncOnWifiOnly': autoSyncOnWifiOnly,
        'readerGuideLastSeenAtMs': readerGuideLastSeenAtMs,
        'lastReaderOpenedAtMs': lastReaderOpenedAtMs,
        'pageTurnMode': pageTurnMode.storageValue,
        'shelfBookends': shelfBookends,
      };

  factory AppSettings.fromJson(Map<String, dynamic> json) {
    final rawTts = (json['maxTtsCacheMb'] as num?)?.toInt() ?? 300;
    final rawPdf = (json['maxPdfVaultMb'] as num?)?.toInt() ?? 2048;
    return AppSettings(
      enableEntranceAnimation: json['enableEntranceAnimation'] as bool? ?? true,
      enableWakeWord: json['enableWakeWord'] as bool? ?? false,
      curatorSpokenGreeting: json['curatorSpokenGreeting'] as bool? ?? true,
      stylusOnlyAnnotation: json['stylusOnlyAnnotation'] as bool? ?? true,
      maxTtsCacheMb: rawTts.clamp(50, 2048),
      maxPdfVaultMb: rawPdf.clamp(256, 32768),
      autoSyncEnabled: json['autoSyncEnabled'] as bool? ?? true,
      autoSyncOnWifiOnly: json['autoSyncOnWifiOnly'] as bool? ?? true,
      readerGuideLastSeenAtMs:
          (json['readerGuideLastSeenAtMs'] as num?)?.toInt(),
      lastReaderOpenedAtMs: (json['lastReaderOpenedAtMs'] as num?)?.toInt(),
      pageTurnMode: PageTurnMode.fromStorage(json['pageTurnMode'] as String?),
      shelfBookends: {
        if (json['shelfBookends'] case final Map<String, dynamic> ends)
          for (final MapEntry(:key, :value) in ends.entries)
            if (value is String) key: value,
      },
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is AppSettings &&
        other.enableEntranceAnimation == enableEntranceAnimation &&
        other.enableWakeWord == enableWakeWord &&
        other.curatorSpokenGreeting == curatorSpokenGreeting &&
        other.stylusOnlyAnnotation == stylusOnlyAnnotation &&
        other.maxTtsCacheMb == maxTtsCacheMb &&
        other.maxPdfVaultMb == maxPdfVaultMb &&
        other.autoSyncEnabled == autoSyncEnabled &&
        other.autoSyncOnWifiOnly == autoSyncOnWifiOnly &&
        other.readerGuideLastSeenAtMs == readerGuideLastSeenAtMs &&
        other.lastReaderOpenedAtMs == lastReaderOpenedAtMs &&
        other.pageTurnMode == pageTurnMode &&
        other.shelfBookends.length == shelfBookends.length &&
        shelfBookends.entries
            .every((e) => other.shelfBookends[e.key] == e.value);
  }

  @override
  int get hashCode => Object.hash(
        enableEntranceAnimation,
        enableWakeWord,
        curatorSpokenGreeting,
        stylusOnlyAnnotation,
        maxTtsCacheMb,
        maxPdfVaultMb,
        autoSyncEnabled,
        autoSyncOnWifiOnly,
        readerGuideLastSeenAtMs,
        lastReaderOpenedAtMs,
        pageTurnMode,
        Object.hashAllUnordered(
          shelfBookends.entries.map((e) => Object.hash(e.key, e.value)),
        ),
      );
}

/// Persistence contract for local [AppSettings].
abstract class AppSettingsStore {
  Future<AppSettings> load();

  Future<void> save(AppSettings settings);
}

/// Atomic JSON-file store residing inside the app support directory.
class FileAppSettingsStore implements AppSettingsStore {
  FileAppSettingsStore({Future<Directory> Function()? directoryProvider})
      : _directoryProvider =
            directoryProvider ?? getApplicationSupportDirectory;

  final Future<Directory> Function() _directoryProvider;

  Future<File> _resolveFile() async {
    final dir = await _directoryProvider();
    return File(p.join(dir.path, 'app_settings.json'));
  }

  @override
  Future<AppSettings> load() async {
    try {
      final file = await _resolveFile();
      if (!await file.exists()) return const AppSettings();
      final decoded = jsonDecode(await file.readAsString());
      if (decoded is Map<String, dynamic>) {
        return AppSettings.fromJson(decoded);
      }
      return const AppSettings();
    } catch (_) {
      return const AppSettings();
    }
  }

  @override
  Future<void> save(AppSettings settings) async {
    try {
      final file = await _resolveFile();
      await file.parent.create(recursive: true);
      final tmp = File('${file.path}.tmp');
      await tmp.writeAsString(jsonEncode(settings.toJson()), flush: true);
      if (await file.exists()) {
        await file.delete();
      }
      await tmp.rename(file.path);
    } catch (_) {
      // Never block UI preferences or cold start on ephemeral disk errors.
    }
  }
}

/// Deterministic in-memory store useful in unit and widget tests.
class InMemoryAppSettingsStore implements AppSettingsStore {
  InMemoryAppSettingsStore([this.current = const AppSettings()]);

  AppSettings current;
  int saveCount = 0;

  @override
  Future<AppSettings> load() async => current;

  @override
  Future<void> save(AppSettings settings) async {
    current = settings;
    saveCount++;
  }
}
