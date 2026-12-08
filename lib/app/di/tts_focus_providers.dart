import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../core/network/secure_token_store.dart';
import '../../core/platform/focus_mode_bridge.dart';
import '../../features/focus_mode/domain/focus_session_controller.dart';
import '../../features/tts_audio/domain/tts_orchestrator.dart';
import '../../features/tts_audio/domain/tts_page_content.dart';
import '../../features/tts_audio/domain/tts_ports.dart';
import 'database_providers.dart';
import 'sync_providers.dart';

/// Cloned-voice credentials persisted encrypted in Keystore / Keychain.
class VoiceCloneConfig {
  const VoiceCloneConfig({required this.apiKey, required this.voiceId});
  final String apiKey;
  final String voiceId;
}

class VoiceCloneConfigNotifier extends Notifier<VoiceCloneConfig?> {
  static const _secretKey = 'voice_clone_config';
  bool _hydrated = false;
  bool _userModified = false;

  @override
  VoiceCloneConfig? build() {
    if (!_hydrated) {
      _hydrated = true;
      unawaited(_hydrate());
    }
    return null;
  }

  Future<void> _hydrate() async {
    try {
      final store = ref.read(secureTokenStoreProvider);
      if (store is! SecureSecretStore) return;
      final secretStore = store as SecureSecretStore;
      final raw = await secretStore.readSecret(_secretKey);
      if (!ref.mounted || _userModified || raw == null || raw.trim().isEmpty) {
        return;
      }
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      final apiKey = (decoded['api_key'] as String?)?.trim() ?? '';
      final voiceId = (decoded['voice_id'] as String?)?.trim() ?? '';
      if (apiKey.isNotEmpty && voiceId.isNotEmpty) {
        state = VoiceCloneConfig(apiKey: apiKey, voiceId: voiceId);
      }
    } catch (_) {
      // Never block cold start when secure storage is unavailable or corrupt.
    }
  }

  void set(VoiceCloneConfig? config) {
    _userModified = true;
    state = config;
    unawaited(_persist(config));
  }

  Future<void> _persist(VoiceCloneConfig? config) async {
    try {
      final store = ref.read(secureTokenStoreProvider);
      if (store is! SecureSecretStore) return;
      final secretStore = store as SecureSecretStore;
      if (config == null) {
        await secretStore.deleteSecret(_secretKey);
      } else {
        await secretStore.writeSecret(
          _secretKey,
          jsonEncode({
            'api_key': config.apiKey,
            'voice_id': config.voiceId,
          }),
        );
      }
    } catch (_) {
      // Keep UI responsive even if secure storage write fails on test hosts.
    }
  }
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
