import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/curator_search/domain/wake_word_engine.dart';
import '../../features/reader/domain/page_turn_mode.dart';
import '../../features/settings/domain/app_settings.dart';

final appSettingsStoreProvider = Provider<AppSettingsStore>((ref) {
  return FileAppSettingsStore();
});

final speechFrameSourceProvider = Provider<OfflineSpeechFrameSource>((ref) {
  final source = MethodChannelSpeechFrameSource();
  ref.onDispose(() => unawaited(source.dispose()));
  return source;
});

final wakeWordEngineProvider = Provider<WakeWordEngine>((ref) {
  final engine = OfflineKeywordWakeWordEngine(
    source: ref.watch(speechFrameSourceProvider),
  );
  ref.onDispose(() => unawaited(engine.dispose()));
  return engine;
});

final wakeWordStateProvider = StreamProvider<WakeWordState>((ref) {
  final engine = ref.watch(wakeWordEngineProvider);
  return engine.states;
});

/// Manages persistent app preferences synchronously at boot without blocking
/// cold start, automatically starting or stopping [WakeWordEngine].
class AppSettingsNotifier extends Notifier<AppSettings> {
  bool _hydrated = false;

  @override
  AppSettings build() {
    if (!_hydrated) {
      _hydrated = true;
      unawaited(_hydrateFromStore());
    }
    return const AppSettings();
  }

  Future<void> _hydrateFromStore() async {
    final loaded = await ref.read(appSettingsStoreProvider).load();
    if (!ref.mounted) return;
    state = loaded;
    if (loaded.enableWakeWord) {
      await _syncWakeWordEngine(true, requestPermission: false);
      if (!ref.mounted) return;
      if (ref.read(wakeWordEngineProvider).state ==
          WakeWordState.permissionDenied) {
        state = state.copyWith(enableWakeWord: false);
        await ref.read(appSettingsStoreProvider).save(state);
      }
    }
  }

  Future<void> updateSettings(AppSettings next) async {
    final prevWake = state.enableWakeWord;
    state = next;
    await ref.read(appSettingsStoreProvider).save(next);
    if (!ref.mounted) return;
    if (prevWake != next.enableWakeWord) {
      await _syncWakeWordEngine(
        next.enableWakeWord,
        requestPermission: next.enableWakeWord,
      );
      if (!ref.mounted) return;
      if (next.enableWakeWord &&
          ref.read(wakeWordEngineProvider).state ==
              WakeWordState.permissionDenied) {
        state = state.copyWith(enableWakeWord: false);
        await ref.read(appSettingsStoreProvider).save(state);
      }
    }
  }

  Future<void> setEntranceAnimation(bool enabled) =>
      updateSettings(state.copyWith(enableEntranceAnimation: enabled));

  Future<void> setWakeWordEnabled(bool enabled) async {
    state = state.copyWith(enableWakeWord: enabled);
    // Stop microphone immediately when disabled before writing disk preferences.
    await _syncWakeWordEngine(enabled, requestPermission: enabled);
    if (!ref.mounted) return;
    if (enabled &&
        ref.read(wakeWordEngineProvider).state ==
            WakeWordState.permissionDenied) {
      state = state.copyWith(enableWakeWord: false);
    }
    await ref.read(appSettingsStoreProvider).save(state);
  }

  Future<void> setCuratorSpokenGreeting(bool enabled) =>
      updateSettings(state.copyWith(curatorSpokenGreeting: enabled));

  Future<void> setStylusOnlyAnnotation(bool enabled) =>
      updateSettings(state.copyWith(stylusOnlyAnnotation: enabled));

  Future<void> setMaxTtsCacheMb(int mb) =>
      updateSettings(state.copyWith(maxTtsCacheMb: mb));

  Future<void> setMaxPdfVaultMb(int mb) =>
      updateSettings(state.copyWith(maxPdfVaultMb: mb));

  Future<void> setAutoSyncEnabled(bool enabled) =>
      updateSettings(state.copyWith(autoSyncEnabled: enabled));

  Future<void> setAutoSyncOnWifiOnly(bool enabled) =>
      updateSettings(state.copyWith(autoSyncOnWifiOnly: enabled));

  Future<void> markReaderGuideSeen({DateTime? now}) {
    final ts = (now ?? DateTime.now()).millisecondsSinceEpoch;
    return updateSettings(
      state.copyWith(
        readerGuideLastSeenAtMs: ts,
        lastReaderOpenedAtMs: ts,
      ),
    );
  }

  Future<void> recordReaderOpened({DateTime? now}) {
    final ts = (now ?? DateTime.now()).millisecondsSinceEpoch;
    return updateSettings(state.copyWith(lastReaderOpenedAtMs: ts));
  }

  Future<void> resetReaderGuide() => updateSettings(
        state.copyWith(clearReaderGuideLastSeen: true),
      );

  Future<void> setPageTurnMode(PageTurnMode mode) =>
      updateSettings(state.copyWith(pageTurnMode: mode));

  Future<void> _syncWakeWordEngine(
    bool enabled, {
    bool requestPermission = true,
  }) async {
    final engine = ref.read(wakeWordEngineProvider);
    if (enabled) {
      await engine.startListening(requestPermission: requestPermission);
    } else if (engine.isMicrophoneActive ||
        engine.state == WakeWordState.listening ||
        engine.state == WakeWordState.detected) {
      await engine.stopListening();
    }
  }
}

final appSettingsProvider =
    NotifierProvider<AppSettingsNotifier, AppSettings>(
  AppSettingsNotifier.new,
);
