import 'dart:async';

import 'package:flutter/services.dart';

import '../../../core/platform/platform_channels.dart';

/// Standard wake phrase for hands-free Curator activation in foreground.
const String kCuratorWakePhrase = 'Hey, Curador!';

/// Standardized greeting returned whenever the Curator is summoned by button or voice.
const String kCuratorGreeting = 'Olá, como posso ajudar?';

/// Operational states of the foreground offline [WakeWordEngine].
enum WakeWordState {
  stopped,
  listening,
  detected,
  unavailable,
  permissionDenied,
}

/// Thrown by a [PermissionAwareSpeechFrameSource] when microphone or speech
/// recognition permission is denied by the user or OS policy.
class WakeWordPermissionDeniedException implements Exception {
  const WakeWordPermissionDeniedException([this.message]);

  final String? message;

  @override
  String toString() => message == null
      ? 'WakeWordPermissionDeniedException'
      : 'WakeWordPermissionDeniedException($message)';
}

/// Event emitted when the wake phrase is recognized locally.
class WakeWordDetection {
  const WakeWordDetection({
    required this.transcript,
    required this.greeting,
    required this.detectedAt,
    this.trailingCommand = '',
  });

  final String transcript;
  final String greeting;
  final String trailingCommand;
  final DateTime detectedAt;
}

/// Low-level audio/transcript frame capture contract so offline engines such as
/// Sherpa-ONNX, Porcupine, or a platform recognizer can be swapped without
/// altering [WakeWordEngine] callers, Curator UI, or Settings.
abstract class OfflineSpeechFrameSource {
  Stream<String> get transcripts;

  Future<bool> startCapture();

  Future<void> stopCapture();
}

/// Extended speech frame source capable of on-demand runtime permission prompts,
/// native lifecycle stop notifications, and deep-linking to app settings.
abstract class PermissionAwareSpeechFrameSource
    implements OfflineSpeechFrameSource {
  Future<bool> startCaptureWithOptions({bool requestPermission = true});

  Stream<String> get captureStoppedReasons;

  Future<bool> openAppSettings();
}

/// Safe default native bridge that starts/stops microphone capture via
/// [PlatformChannels.wakeWord] and gracefully reports unavailable when no
/// native offline recognizer plugin is bound on the current target.
class MethodChannelSpeechFrameSource
    implements PermissionAwareSpeechFrameSource {
  MethodChannelSpeechFrameSource({MethodChannel? channel})
      : _channel = channel ?? const MethodChannel(PlatformChannels.wakeWord) {
    _channel.setMethodCallHandler(_handleNativeCall);
  }

  final MethodChannel _channel;
  final StreamController<String> _controller =
      StreamController<String>.broadcast();
  final StreamController<String> _stoppedReasonController =
      StreamController<String>.broadcast();

  @override
  Stream<String> get transcripts => _controller.stream;

  @override
  Stream<String> get captureStoppedReasons => _stoppedReasonController.stream;

  Future<dynamic> _handleNativeCall(MethodCall call) async {
    if (call.method == 'onTranscript' && call.arguments is String) {
      if (!_controller.isClosed) {
        _controller.add(call.arguments as String);
      }
    } else if (call.method == 'onCaptureStopped') {
      final args = call.arguments;
      String? reason;
      if (args is String) {
        reason = args;
      } else if (args is Map) {
        reason = args['reason'] as String?;
      }
      if (!_stoppedReasonController.isClosed) {
        _stoppedReasonController.add(reason ?? 'stopped');
      }
    }
    return null;
  }

  @override
  Future<bool> startCapture() => startCaptureWithOptions(requestPermission: true);

  @override
  Future<bool> startCaptureWithOptions({bool requestPermission = true}) async {
    try {
      final started = await _channel.invokeMethod<bool>(
        'startWakeWordCapture',
        <String, Object?>{'requestPermission': requestPermission},
      );
      return started ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException catch (e) {
      if (e.code == 'permission_denied' ||
          e.code == 'permission_permanently_denied') {
        throw WakeWordPermissionDeniedException(e.message);
      }
      return false;
    }
  }

  @override
  Future<void> stopCapture() async {
    try {
      await _channel.invokeMethod<void>('stopWakeWordCapture');
    } on MissingPluginException {
      // No active native stream to tear down on headless platforms.
    } on PlatformException {
      // Best-effort teardown.
    }
  }

  @override
  Future<bool> openAppSettings() async {
    try {
      final opened = await _channel.invokeMethod<bool>('openAppSettings');
      return opened ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  Future<void> dispose() async {
    _channel.setMethodCallHandler(null);
    await _controller.close();
    await _stoppedReasonController.close();
  }
}

/// Decoupled foreground-only offline wake-word engine abstraction.
abstract class WakeWordEngine {
  WakeWordState get state;

  bool get isMicrophoneActive;

  Stream<WakeWordState> get states;

  Stream<WakeWordDetection> get detections;

  Future<void> startListening({bool requestPermission = true});

  Future<void> stopListening();

  Future<void> dispose();
}

/// Lightweight 100% offline keyword matcher sitting behind [WakeWordEngine].
///
/// Matches normalized variants of `"Hey, Curador!"` / `"Ei, Curador!"`, emits
/// [kCuratorGreeting] alongside any optional trailing voice command, and guarantees
/// immediate microphone release upon [stopListening].
class OfflineKeywordWakeWordEngine implements WakeWordEngine {
  OfflineKeywordWakeWordEngine({
    required OfflineSpeechFrameSource source,
    DateTime Function()? clock,
    Duration detectionCooldown = const Duration(milliseconds: 1200),
  })  : _source = source,
        _clock = clock ?? DateTime.now,
        _detectionCooldown = detectionCooldown {
    if (source case final PermissionAwareSpeechFrameSource awareSource) {
      _stoppedSub = awareSource.captureStoppedReasons.listen(_onCaptureStopped);
    }
  }

  final OfflineSpeechFrameSource _source;
  final DateTime Function() _clock;
  final Duration _detectionCooldown;

  final StreamController<WakeWordState> _stateController =
      StreamController<WakeWordState>.broadcast();
  final StreamController<WakeWordDetection> _detectionController =
      StreamController<WakeWordDetection>.broadcast();

  StreamSubscription<String>? _sub;
  StreamSubscription<String>? _stoppedSub;
  WakeWordState _state = WakeWordState.stopped;
  bool _microphoneActive = false;
  bool _disposed = false;
  int _startGeneration = 0;
  DateTime? _lastDetectedAt;

  static final RegExp _wakePhraseRegex = RegExp(
    r'\b(?:hey|ei|oi|ok)\s*,?\s*curador\b[!,.\s]*(.*)$',
    caseSensitive: false,
  );

  @override
  WakeWordState get state => _state;

  @override
  bool get isMicrophoneActive => _microphoneActive;

  @override
  Stream<WakeWordState> get states => _stateController.stream;

  @override
  Stream<WakeWordDetection> get detections => _detectionController.stream;

  void _emitState(WakeWordState next) {
    if (_state == next) return;
    _state = next;
    if (!_disposed && !_stateController.isClosed) {
      _stateController.add(next);
    }
  }

  void _onCaptureStopped(String reason) {
    if (_disposed) return;
    _startGeneration++;
    _microphoneActive = false;
    final previousSub = _sub;
    _sub = null;
    if (previousSub != null) {
      unawaited(previousSub.cancel());
    }
    switch (reason) {
      case 'permission_denied':
        _emitState(WakeWordState.permissionDenied);
      case 'unavailable':
        _emitState(WakeWordState.unavailable);
      default:
        _emitState(WakeWordState.stopped);
    }
  }

  @override
  Future<void> startListening({bool requestPermission = true}) async {
    if (_disposed || _microphoneActive) return;

    final generation = ++_startGeneration;
    await _sub?.cancel();
    if (_disposed || generation != _startGeneration) return;
    _sub = _source.transcripts.listen(_onTranscript);

    final bool started;
    try {
      if (_source case final PermissionAwareSpeechFrameSource awareSource) {
        started = await awareSource.startCaptureWithOptions(
          requestPermission: requestPermission,
        );
      } else {
        started = await _source.startCapture();
      }
    } on WakeWordPermissionDeniedException {
      if (_disposed || generation != _startGeneration) return;
      await _sub?.cancel();
      _sub = null;
      _microphoneActive = false;
      _emitState(WakeWordState.permissionDenied);
      return;
    }

    if (_disposed || generation != _startGeneration) {
      await _sub?.cancel();
      _sub = null;
      if (started) {
        await _source.stopCapture();
      }
      return;
    }

    if (!started) {
      await _sub?.cancel();
      _sub = null;
      _microphoneActive = false;
      _emitState(WakeWordState.unavailable);
      return;
    }

    _microphoneActive = true;
    _emitState(WakeWordState.listening);
  }

  void _onTranscript(String rawTranscript) {
    if (_disposed || !_microphoneActive) return;
    final clean = _stripDiacritics(rawTranscript.trim());
    final match = _wakePhraseRegex.firstMatch(clean);
    if (match == null) return;

    final now = _clock();
    if (_lastDetectedAt != null &&
        now.difference(_lastDetectedAt!) < _detectionCooldown) {
      return;
    }
    _lastDetectedAt = now;

    final rawCleanOriginal = rawTranscript.trim();
    final originalMatch = RegExp(
      r'(?:hey|ei|oi|ok)\s*,?\s*curador[!,.\s]*(.*)$',
      caseSensitive: false,
    ).firstMatch(rawCleanOriginal);
    final trailing = (originalMatch?.group(1) ?? match.group(1) ?? '').trim();

    _emitState(WakeWordState.detected);
    if (!_detectionController.isClosed) {
      _detectionController.add(
        WakeWordDetection(
          transcript: rawCleanOriginal,
          greeting: kCuratorGreeting,
          trailingCommand: trailing,
          detectedAt: now,
        ),
      );
    }
    if (_microphoneActive && !_disposed) {
      _emitState(WakeWordState.listening);
    }
  }

  @override
  Future<void> stopListening() async {
    // Release microphone and invoke native capture shutdown synchronously
    // before awaiting stream teardown so no listener stays active.
    _startGeneration++;
    _microphoneActive = false;
    final previousSub = _sub;
    _sub = null;
    _emitState(WakeWordState.stopped);
    final stopFuture = _source.stopCapture();
    if (previousSub != null) {
      await previousSub.cancel();
    }
    await stopFuture;
  }

  @override
  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    _startGeneration++;
    _microphoneActive = false;
    await _stoppedSub?.cancel();
    _stoppedSub = null;
    await _sub?.cancel();
    _sub = null;
    await _source.stopCapture();
    await _stateController.close();
    await _detectionController.close();
  }

  static String _stripDiacritics(String input) {
    const map = {
      'á': 'a',
      'à': 'a',
      'â': 'a',
      'ã': 'a',
      'ä': 'a',
      'é': 'e',
      'ê': 'e',
      'ë': 'e',
      'í': 'i',
      'ï': 'i',
      'ó': 'o',
      'ô': 'o',
      'õ': 'o',
      'ö': 'o',
      'ú': 'u',
      'ü': 'u',
      'ç': 'c',
    };
    final buf = StringBuffer();
    for (final rune in input.toLowerCase().runes) {
      final ch = String.fromCharCode(rune);
      buf.write(map[ch] ?? ch);
    }
    return buf.toString();
  }
}
