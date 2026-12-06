import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../core/platform/focus_mode_bridge.dart';
import '../../features/focus_mode/domain/focus_session_controller.dart';
import '../../features/tts_audio/domain/tts_orchestrator.dart';
import '../../features/tts_audio/domain/tts_page_content.dart';
import '../../features/tts_audio/domain/tts_ports.dart';
import 'database_providers.dart';
import 'sync_providers.dart';

/// Cloned-voice credentials kept in memory until a secure credential store
/// entry is configured by the user.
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
