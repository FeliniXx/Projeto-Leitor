import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/services.dart';

import '../../../core/platform/platform_channels.dart';

/// Speaks text with the OS TTS engine (offline, free). Completes when the
/// utterance finishes **or** is stopped via [stop].
abstract class NativeSpeechEngine {
  Future<void> speak(String text, {double rate = 1.0, String? language});
  Future<void> stop();
}

/// Plays a cached audio file. [play] completes when playback ends or [stop]
/// is called; [pause]/[resume] keep the [play] future pending.
abstract class AudioFilePlayer {
  Future<void> play(String path);
  Future<void> pause();
  Future<void> resume();
  Future<void> stop();
}

/// Publishes metadata for lock-screen / notification media controls.
abstract class NowPlayingSink {
  Future<void> update({
    required String title,
    required String subtitle,
    required bool playing,
  });
}

/// Cloud voice-cloning synthesis (e.g. ElevenLabs / Cartesia). Billed per call.
abstract class VoiceCloneClient {
  Future<Uint8List> synthesize({
    required String text,
    required String voiceId,
    required double speed,
  });
}

class VoiceCloneException implements Exception {
  const VoiceCloneException(this.message, {this.statusCode});
  final String message;
  final int? statusCode;

  @override
  String toString() => 'VoiceCloneException($statusCode): $message';
}

/// ElevenLabs-compatible REST client (`POST /v1/text-to-speech/{voice_id}`).
class HttpVoiceCloneClient implements VoiceCloneClient {
  HttpVoiceCloneClient({
    required this.apiKey,
    this.baseUrl = 'https://api.elevenlabs.io',
    this.modelId = 'eleven_multilingual_v2',
    this.timeout = const Duration(seconds: 30),
  });

  final String apiKey;
  final String baseUrl;
  final String modelId;
  final Duration timeout;

  @override
  Future<Uint8List> synthesize({
    required String text,
    required String voiceId,
    required double speed,
  }) async {
    final client = HttpClient()..connectionTimeout = timeout;
    try {
      final uri = Uri.parse(
        '$baseUrl/v1/text-to-speech/$voiceId?output_format=mp3_44100_64',
      );
      final req = await client.postUrl(uri).timeout(timeout);
      req.headers.contentType = ContentType.json;
      req.headers.set('xi-api-key', apiKey);
      req.headers.set(HttpHeaders.acceptHeader, 'audio/mpeg');
      req.write(
        jsonEncode({
          'text': text,
          'model_id': modelId,
          'voice_settings': {'speed': speed.clamp(0.7, 1.2)},
        }),
      );
      final resp = await req.close().timeout(timeout);
      final bytes = await resp.fold<BytesBuilder>(
        BytesBuilder(copy: false),
        (b, chunk) => b..add(chunk),
      );
      if (resp.statusCode < 200 || resp.statusCode >= 300) {
        throw VoiceCloneException(
          'Falha na API de voz (HTTP ${resp.statusCode}).',
          statusCode: resp.statusCode,
        );
      }
      final data = bytes.takeBytes();
      if (data.isEmpty) {
        throw const VoiceCloneException('A API de voz retornou áudio vazio.');
      }
      return data;
    } finally {
      client.close(force: true);
    }
  }
}

/// MethodChannel bridge to the Android (`TextToSpeech`/`MediaPlayer`/`MediaSession`)
/// and iOS (`AVSpeechSynthesizer`/`AVAudioPlayer`/`MPRemoteCommandCenter`) engines.
///
/// Implements [NativeSpeechEngine] directly (its [stop] stops speech) and exposes
/// the file-playback side through [asFilePlayer], because both ports define `stop()`.
class MethodChannelTtsBridge implements NativeSpeechEngine, NowPlayingSink {
  MethodChannelTtsBridge({MethodChannel? channel})
      : _channel = channel ?? const MethodChannel(PlatformChannels.tts) {
    _channel.setMethodCallHandler(_onNativeCall);
  }

  final MethodChannel _channel;
  final Map<int, Completer<void>> _speaking = {};
  final Map<int, Completer<void>> _playing = {};
  final StreamController<String> _remote = StreamController.broadcast();
  int _nextId = 1;

  /// `play`, `pause`, `next`, `previous`, `stop` from lock screen / headset.
  Stream<String> get remoteCommands => _remote.stream;

  Future<dynamic> _onNativeCall(MethodCall call) async {
    final args = (call.arguments as Map?)?.cast<String, dynamic>() ?? const {};
    switch (call.method) {
      case 'onDone':
        final id = args['id'] as int?;
        (_speaking.remove(id) ?? _playing.remove(id))?.complete();
      case 'onError':
        final id = args['id'] as int?;
        final c = _speaking.remove(id) ?? _playing.remove(id);
        c?.completeError(
          StateError((args['message'] as String?) ?? 'Erro de áudio nativo'),
        );
      case 'remoteCommand':
        final cmd = args['command'] as String?;
        if (cmd != null) _remote.add(cmd);
    }
    return null;
  }

  @override
  Future<void> speak(
    String text, {
    double rate = 1.0,
    String? language,
  }) async {
    final id = _nextId++;
    final completer = Completer<void>();
    _speaking[id] = completer;
    try {
      await _channel.invokeMethod<void>(
        'speak',
        {
          'id': id,
          'text': text,
          'rate': rate,
          if (language != null && language.trim().isNotEmpty)
            'language': language.trim(),
        },
      );
    } catch (e) {
      _speaking.remove(id);
      rethrow;
    }
    return completer.future;
  }

  @override
  Future<void> stop() async {
    final pending = _speaking.values.toList();
    _speaking.clear();
    try {
      await _channel.invokeMethod<void>('stopSpeaking');
    } on MissingPluginException {
      // Running without native side (tests/desktop).
    }
    for (final c in pending) {
      if (!c.isCompleted) c.complete();
    }
  }

  Future<void> play(String path) async {
    final id = _nextId++;
    final completer = Completer<void>();
    _playing[id] = completer;
    try {
      await _channel.invokeMethod<void>('playFile', {'id': id, 'path': path});
    } catch (e) {
      _playing.remove(id);
      rethrow;
    }
    return completer.future;
  }

  Future<void> pause() => _channel.invokeMethod<void>('pauseFile');

  Future<void> resume() => _channel.invokeMethod<void>('resumeFile');

  Future<void> _stopFile() async {
    final pending = _playing.values.toList();
    _playing.clear();
    try {
      await _channel.invokeMethod<void>('stopFile');
    } on MissingPluginException {
      // Running without native side.
    }
    for (final c in pending) {
      if (!c.isCompleted) c.complete();
    }
  }

  /// File-playback view of this bridge (its `stop()` stops the file player).
  AudioFilePlayer get asFilePlayer => _FilePlayerView(this);

  @override
  Future<void> update({
    required String title,
    required String subtitle,
    required bool playing,
  }) async {
    try {
      await _channel.invokeMethod<void>('setNowPlaying', {
        'title': title,
        'subtitle': subtitle,
        'playing': playing,
      });
    } on MissingPluginException {
      // Running without native side.
    }
  }
}

class _FilePlayerView implements AudioFilePlayer {
  _FilePlayerView(this._bridge);
  final MethodChannelTtsBridge _bridge;

  @override
  Future<void> play(String path) => _bridge.play(path);

  @override
  Future<void> pause() => _bridge.pause();

  @override
  Future<void> resume() => _bridge.resume();

  @override
  Future<void> stop() => _bridge._stopFile();
}
