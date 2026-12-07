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

/// Safe default native bridge that starts/stops microphone capture via
/// [PlatformChannels.wakeWord] and gracefully reports unavailable when no
/// native offline recognizer plugin is bound on the current target.
class MethodChannelSpeechFrameSource implements OfflineSpeechFrameSource {
  MethodChannelSpeechFrameSource({MethodChannel? channel})
      : _channel = channel ?? const MethodChannel(PlatformChannels.wakeWord) {
    _channel.setMethodCallHandler(_handleNativeCall);
  }

  final MethodChannel _channel;
  final StreamController<String> _controller =
      StreamController<String>.broadcast();

  @override
  Stream<String> get transcripts => _controller.stream;

  Future<dynamic> _handleNativeCall(MethodCall call) async {
    if (call.method == 'onTranscript' && call.arguments is String) {
      if (!_controller.isClosed) {
        _controller.add(call.arguments as String);
      }
    }
    return null;
  }

  @override
  Future<bool> startCapture() async {
    try {
      final started = await _channel.invokeMethod<bool>('startWakeWordCapture');
      return started ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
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

  Future<void> dispose() async {
    _channel.setMethodCallHandler(null);
    await _controller.close();
  }
}

/// Decoupled foreground-only offline wake-word engine abstraction.
abstract class WakeWordEngine {
  WakeWordState get state;

  bool get isMicrophoneActive;

  Stream<WakeWordState> get states;

  Stream<WakeWordDetection> get detections;

  Future<void> startListening();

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
  })  : _source = source,
        _clock = clock ?? DateTime.now;

  final OfflineSpeechFrameSource _source;
  final DateTime Function() _clock;

  final StreamController<WakeWordState> _stateController =
      StreamController<WakeWordState>.broadcast();
  final StreamController<WakeWordDetection> _detectionController =
      StreamController<WakeWordDetection>.broadcast();

  StreamSubscription<String>? _sub;
  WakeWordState _state = WakeWordState.stopped;
  bool _microphoneActive = false;
  bool _disposed = false;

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

  @override
  Future<void> startListening() async {
    if (_disposed || _microphoneActive) return;

    await _sub?.cancel();
    _sub = _source.transcripts.listen(_onTranscript);

    final started = await _source.startCapture();
    if (_disposed) {
      await _sub?.cancel();
      _sub = null;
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
          detectedAt: _clock(),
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
    _microphoneActive = false;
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
