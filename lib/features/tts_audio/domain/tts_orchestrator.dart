import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;

import '../../../core/database/app_database.dart';
import '../../../core/database/daos/tts_cache_dao.dart';
import 'tts_page_content.dart';
import 'tts_ports.dart';
import 'tts_segmenter.dart';

enum TtsPlaybackStatus { idle, loading, playing, paused, completed, error }

/// Where the audio of the segment being played came from.
enum TtsAudioSource {
  /// Previously synthesized cloned-voice file — works offline, **no API charge**.
  cache,

  /// Freshly synthesized by the cloud voice API (billed, then cached).
  cloned,

  /// OS text-to-speech (offline fallback, free).
  native,
}

class TtsVoiceSelection {
  const TtsVoiceSelection.native({this.speed = 1.0, this.language})
      : cloned = false,
        voiceProfileId = 'native';

  const TtsVoiceSelection.cloned({
    required String voiceId,
    this.speed = 1.0,
    this.language,
  })  : cloned = true,
        voiceProfileId = voiceId;

  final bool cloned;
  final String voiceProfileId;
  final double speed;

  /// Optional BCP-47 language lock per book (e.g., `pt-BR`, `en-US`, `es-ES`).
  final String? language;
}

class TtsPlaybackState {
  const TtsPlaybackState({
    required this.status,
    this.bookId,
    this.pageNumber,
    this.segmentIndex = 0,
    this.segmentCount = 0,
    this.source,
    this.message,
  });

  const TtsPlaybackState.idle() : this(status: TtsPlaybackStatus.idle);

  final TtsPlaybackStatus status;
  final String? bookId;
  final int? pageNumber;
  final int segmentIndex;
  final int segmentCount;
  final TtsAudioSource? source;
  final String? message;

  bool get isActive =>
      status == TtsPlaybackStatus.loading ||
      status == TtsPlaybackStatus.playing ||
      status == TtsPlaybackStatus.paused;
}

class _Resolved {
  const _Resolved(this.source, [this.path]);
  final TtsAudioSource source;
  final String? path;
}

/// Hybrid TTS orchestrator.
///
/// For each segment, in order:
/// 1. **Cache hit** (cloned voice, same text+voice+speed hash) → play local file.
/// 2. **Cloned voice** if configured *and* online → synthesize once, cache, play.
/// 3. **Native OS TTS** otherwise (offline / API failure / no voice configured).
///
/// While a segment plays, the next [prefetchAhead] segments are synthesized in
/// the background (deduplicated by cache key) so playback has no gaps.
class TtsOrchestrator {
  TtsOrchestrator({
    required TtsCacheDao cacheDao,
    required NativeSpeechEngine nativeEngine,
    required AudioFilePlayer filePlayer,
    required Future<Directory> Function() cacheDirectory,
    required Future<bool> Function() isOnline,
    VoiceCloneClient? Function()? cloneClient,
    NowPlayingSink? nowPlaying,
    Stream<String>? remoteCommands,
    this.prefetchAhead = 2,
    this.maxCacheBytes = 300 * 1024 * 1024,
  })  : _cacheDao = cacheDao,
        _native = nativeEngine,
        _files = filePlayer,
        _cacheDirectory = cacheDirectory,
        _isOnline = isOnline,
        _cloneClient = cloneClient ?? (() => null),
        _nowPlaying = nowPlaying {
    _remoteSub = remoteCommands?.listen(handleRemoteCommand);
  }

  final TtsCacheDao _cacheDao;
  final NativeSpeechEngine _native;
  final AudioFilePlayer _files;
  final Future<Directory> Function() _cacheDirectory;
  final Future<bool> Function() _isOnline;
  final VoiceCloneClient? Function() _cloneClient;
  final NowPlayingSink? _nowPlaying;
  StreamSubscription<String>? _remoteSub;

  final int prefetchAhead;
  final int maxCacheBytes;

  final StreamController<TtsPlaybackState> _controller =
      StreamController<TtsPlaybackState>.broadcast();
  TtsPlaybackState _state = const TtsPlaybackState.idle();

  int _generation = 0;
  List<TtsSegment> _segments = const [];
  int _index = 0;
  int? _jumpTo;
  bool _paused = false;
  bool _nativeInterrupted = false;
  Completer<void>? _resumeSignal;
  TtsAudioSource? _activeSource;
  String _bookId = '';
  int _pageNumber = 0;
  String _title = '';
  TtsVoiceSelection _voice = const TtsVoiceSelection.native();
  TtsPageContent? _currentPageContent;
  final Map<String, Future<String>> _inFlight = {};

  /// Cloud synthesis requests issued (each one is billed by the provider).
  int apiCalls = 0;

  /// Characters sent to the cloud voice API.
  int billedCharacters = 0;

  /// Segments served from the local cache without any API call.
  int cacheHits = 0;

  TtsPlaybackState get state => _state;
  TtsPageContent? get currentPageContent => _currentPageContent;
  TtsSegment? get currentSegment =>
      (_index >= 0 && _index < _segments.length) ? _segments[_index] : null;

  Stream<TtsPlaybackState> get states async* {
    yield _state;
    yield* _controller.stream;
  }

  void _emit(
    TtsPlaybackStatus status, {
    TtsAudioSource? source,
    String? message,
  }) {
    _state = TtsPlaybackState(
      status: status,
      bookId: _bookId.isEmpty ? null : _bookId,
      pageNumber: _pageNumber == 0 ? null : _pageNumber,
      segmentIndex: _index,
      segmentCount: _segments.length,
      source: source,
      message: message,
    );
    if (!_controller.isClosed) _controller.add(_state);
  }

  bool _isCurrent(int gen) => gen == _generation;

  /// Narrates [segments] on a single page starting at [startIndex]. Completes
  /// when the page finishes, is stopped, or fails.
  Future<void> play({
    required String bookId,
    required int pageNumber,
    required List<TtsSegment> segments,
    required TtsVoiceSelection voice,
    int startIndex = 0,
    String title = '',
  }) async {
    await _halt();
    final gen = ++_generation;
    _bookId = bookId;
    _pageNumber = pageNumber;
    _segments = segments;
    _currentPageContent = null;
    _voice = voice;
    _title = title;
    _index = startIndex.clamp(0, segments.isEmpty ? 0 : segments.length - 1);
    _jumpTo = null;
    _paused = false;

    if (segments.isEmpty) {
      _emit(TtsPlaybackStatus.completed);
      return;
    }
    final completed = await _runPageLoop(gen);
    if (completed && _isCurrent(gen)) {
      _emit(TtsPlaybackStatus.completed);
      await _nowPlaying?.update(title: _title, subtitle: '', playing: false);
    }
  }

  /// Continuously narrates pages from [startPage] through [totalPages],
  /// pre-loading the next page in parallel so page turns stay gapless.
  Future<void> playContinuous({
    required String bookId,
    required int startPage,
    required int totalPages,
    required TtsPageContentLoader loader,
    required TtsVoiceSelection voice,
    int startSegmentIndex = 0,
    String title = '',
    ValueChanged<TtsPageContent>? onPageLoaded,
    int maxConsecutiveEmptyPages = 3,
  }) async {
    await _halt();
    final gen = ++_generation;
    _bookId = bookId;
    _voice = voice;
    _title = title;

    var page = startPage < 1 ? 1 : startPage;
    var emptyPages = 0;
    Future<TtsPageContent?>? prefetchedNext =
        page <= totalPages ? loader(page) : null;
    var isFirstPage = true;

    while (_isCurrent(gen) && page <= totalPages) {
      final content = await (prefetchedNext ?? loader(page));
      prefetchedNext = null;
      if (!_isCurrent(gen)) return;

      if (content == null || content.segments.isEmpty) {
        if (++emptyPages >= maxConsecutiveEmptyPages) {
          _currentPageContent = null;
          _emit(
            TtsPlaybackStatus.completed,
            message: 'Sem texto narrável nas próximas páginas.',
          );
          await _nowPlaying?.update(title: _title, subtitle: '', playing: false);
          return;
        }
        page++;
        if (page <= totalPages) {
          prefetchedNext = loader(page);
        }
        continue;
      }

      emptyPages = 0;
      _pageNumber = content.pageNumber;
      _segments = content.segments;
      _currentPageContent = content;
      _index = isFirstPage
          ? startSegmentIndex.clamp(0, content.segments.length - 1)
          : 0;
      isFirstPage = false;
      _jumpTo = null;
      _paused = false;

      onPageLoaded?.call(content);

      final nextPage = page + 1;
      if (nextPage <= totalPages) {
        prefetchedNext = loader(nextPage);
      }

      final completedPage = await _runPageLoop(gen);
      if (!_isCurrent(gen) || !completedPage) return;
      page++;
    }

    if (_isCurrent(gen)) {
      _currentPageContent = null;
      _emit(TtsPlaybackStatus.completed);
      await _nowPlaying?.update(title: _title, subtitle: '', playing: false);
    }
  }

  Future<void> _halt() async {
    _generation++;
    _paused = false;
    _nativeInterrupted = false;
    _jumpTo = null;
    final signal = _resumeSignal;
    _resumeSignal = null;
    if (signal != null && !signal.isCompleted) signal.complete();
    await _native.stop();
    await _files.stop();
  }

  Future<void> stop() async {
    _generation++;
    _paused = false;
    _nativeInterrupted = false;
    _jumpTo = null;
    _currentPageContent = null;
    final signal = _resumeSignal;
    _resumeSignal = null;
    if (signal != null && !signal.isCompleted) signal.complete();
    _activeSource = null;
    _emit(TtsPlaybackStatus.idle);
    await _native.stop();
    await _files.stop();
    await _nowPlaying?.update(title: _title, subtitle: '', playing: false);
  }

  Future<void> pause() async {
    if (_state.status != TtsPlaybackStatus.playing) return;
    _paused = true;
    if (_activeSource == TtsAudioSource.native) {
      // OS engines can't pause mid-utterance: stop now, replay segment on resume.
      _nativeInterrupted = true;
      await _native.stop();
    } else {
      await _files.pause();
    }
    _emit(TtsPlaybackStatus.paused, source: _activeSource);
    await _nowPlaying?.update(
      title: _title,
      subtitle: _subtitle(),
      playing: false,
    );
  }

  Future<void> resume() async {
    if (!_paused) return;
    _paused = false;
    if (_activeSource == TtsAudioSource.native) {
      final signal = _resumeSignal;
      if (signal != null && !signal.isCompleted) signal.complete();
    } else {
      await _files.resume();
      _emit(TtsPlaybackStatus.playing, source: _activeSource);
    }
    await _nowPlaying?.update(
      title: _title,
      subtitle: _subtitle(),
      playing: true,
    );
  }

  Future<void> skipNext() => _jump(_index + 1);

  Future<void> skipPrevious() => _jump(_index - 1);

  Future<void> _jump(int target) async {
    if (!_state.isActive) return;
    _jumpTo = target.clamp(0, _segments.length);
    _paused = false;
    _nativeInterrupted = false;
    final signal = _resumeSignal;
    if (signal != null && !signal.isCompleted) signal.complete();
    await _native.stop();
    await _files.stop();
  }

  /// Lock-screen / headset buttons.
  void handleRemoteCommand(String command) {
    switch (command) {
      case 'play':
        unawaited(resume());
      case 'pause':
        unawaited(pause());
      case 'toggle':
        unawaited(_paused ? resume() : pause());
      case 'next':
        unawaited(skipNext());
      case 'previous':
        unawaited(skipPrevious());
      case 'stop':
        unawaited(stop());
    }
  }

  String _subtitle() => 'Página $_pageNumber · trecho ${_index + 1}/${_segments.length}';

  Future<bool> _runPageLoop(int gen) async {
    while (_isCurrent(gen) && _index < _segments.length) {
      final i = _index;
      final segment = _segments[i];
      _emit(TtsPlaybackStatus.loading);

      final resolved = await _resolve(segment);
      if (!_isCurrent(gen)) return false;

      _activeSource = resolved.source;
      _prefetchFrom(i + 1);
      _emit(TtsPlaybackStatus.playing, source: resolved.source);
      unawaited(
        _nowPlaying?.update(
              title: _title,
              subtitle: _subtitle(),
              playing: true,
            ) ??
            Future<void>.value(),
      );

      try {
        await _playResolved(resolved, segment);
      } catch (_) {
        if (!_isCurrent(gen)) return false;
        if (resolved.source != TtsAudioSource.native) {
          // Corrupt cache file / player error: degrade to native voice.
          try {
            _activeSource = TtsAudioSource.native;
            _emit(TtsPlaybackStatus.playing, source: TtsAudioSource.native);
            await _native.speak(
              segment.text,
              rate: _voice.speed,
              language: _voice.language,
            );
          } catch (e) {
            _emit(TtsPlaybackStatus.error, message: 'Falha no áudio: $e');
            return false;
          }
        } else {
          _emit(TtsPlaybackStatus.error, message: 'Falha no TTS nativo.');
          return false;
        }
      }
      if (!_isCurrent(gen)) return false;

      if (_jumpTo != null) {
        _index = _jumpTo!;
        _jumpTo = null;
        _paused = false;
        continue;
      }

      if (_nativeInterrupted) {
        // Native utterance was cut by pause(): replay the same segment, but
        // only after resume() if we are still paused.
        _nativeInterrupted = false;
        if (_paused) {
          final signal = Completer<void>();
          _resumeSignal = signal;
          await signal.future;
          if (!_isCurrent(gen)) return false;
          if (_jumpTo != null) {
            _index = _jumpTo!;
            _jumpTo = null;
          }
        }
        continue;
      }

      _index = i + 1;
    }

    return _isCurrent(gen);
  }

  Future<void> _playResolved(_Resolved resolved, TtsSegment segment) {
    if (resolved.path != null) return _files.play(resolved.path!);
    return _native.speak(
      segment.text,
      rate: _voice.speed,
      language: _voice.language,
    );
  }

  String _keyFor(TtsSegment segment) => TtsCacheKey.compute(
        text: segment.text,
        voiceProfileId: _voice.voiceProfileId,
        speed: _voice.speed,
        language: _voice.language,
      );

  Future<_Resolved> _resolve(TtsSegment segment) async {
    if (!_voice.cloned) return const _Resolved(TtsAudioSource.native);

    final key = _keyFor(segment);
    final cached = await _lookup(key);
    if (cached != null) {
      cacheHits++;
      return _Resolved(TtsAudioSource.cache, cached);
    }

    final client = _cloneClient();
    if (client != null && await _isOnline()) {
      try {
        final path = await _ensureCloned(segment, client);
        return _Resolved(TtsAudioSource.cloned, path);
      } catch (_) {
        // API/network/disk failure: fall through to the offline native voice.
      }
    }
    return const _Resolved(TtsAudioSource.native);
  }

  void _prefetchFrom(int from) {
    if (!_voice.cloned || prefetchAhead <= 0) return;
    final client = _cloneClient();
    if (client == null) return;
    for (var j = from; j < from + prefetchAhead && j < _segments.length; j++) {
      final segment = _segments[j];
      unawaited(
        _prefetchOne(segment, client).then((_) {}, onError: (_) {}),
      );
    }
  }

  Future<void> _prefetchOne(TtsSegment segment, VoiceCloneClient client) async {
    if (!await _isOnline()) return;
    await _ensureCloned(segment, client);
  }

  Future<String?> _lookup(String key) async {
    final row = await _cacheDao.findByKey(key);
    if (row == null) return null;
    if (await File(row.localAudioPath).exists()) {
      await _cacheDao.touch(key);
      return row.localAudioPath;
    }
    await _cacheDao.deleteByKey(key); // stale row: file was evicted/removed
    return null;
  }

  Future<String> _ensureCloned(TtsSegment segment, VoiceCloneClient client) {
    final key = _keyFor(segment);
    final bookId = _bookId;
    final page = _pageNumber;
    final voice = _voice;

    final existing = _inFlight[key];
    if (existing != null) return existing;

    final future = () async {
      try {
        final cached = await _lookup(key);
        if (cached != null) return cached;
        return await _synthesizeAndStore(
          key: key,
          segment: segment,
          client: client,
          bookId: bookId,
          page: page,
          voice: voice,
        );
      } finally {
        unawaited(_inFlight.remove(key));
      }
    }();
    _inFlight[key] = future;
    return future;
  }

  Future<String> _synthesizeAndStore({
    required String key,
    required TtsSegment segment,
    required VoiceCloneClient client,
    required String bookId,
    required int page,
    required TtsVoiceSelection voice,
  }) async {
    apiCalls++;
    billedCharacters += segment.text.length;
    final bytes = await client.synthesize(
      text: segment.text,
      voiceId: voice.voiceProfileId,
      speed: voice.speed,
    );

    final dir = await _cacheDirectory();
    await dir.create(recursive: true);
    final file = File(p.join(dir.path, '$key.mp3'));
    final tmp = File('${file.path}.part');
    await tmp.writeAsBytes(bytes, flush: true);
    await tmp.rename(file.path);

    final estimatedMs =
        ((segment.text.length / 14.0) * 1000 / voice.speed).round();
    await _cacheDao.upsert(
      TtsAudioCachesCompanion.insert(
        cacheKey: key,
        bookId: bookId,
        pageNumber: page,
        voiceProfileId: voice.voiceProfileId,
        localAudioPath: file.path,
        durationMs: estimatedMs,
        lastAccessedAt: DateTime.now().millisecondsSinceEpoch,
      ),
    );
    await _evictIfNeeded(protectedKey: key);
    return file.path;
  }

  Future<void> _evictIfNeeded({required String protectedKey}) async {
    final rows = await _cacheDao.listLeastRecentlyUsed();
    var total = 0;
    final sizes = <String, int>{};
    for (final r in rows) {
      final f = File(r.localAudioPath);
      final size = await f.exists() ? await f.length() : 0;
      sizes[r.cacheKey] = size;
      total += size;
    }
    for (final r in rows) {
      if (total <= maxCacheBytes) break;
      if (r.cacheKey == protectedKey) continue;
      final f = File(r.localAudioPath);
      if (await f.exists()) await f.delete();
      await _cacheDao.deleteByKey(r.cacheKey);
      total -= sizes[r.cacheKey] ?? 0;
    }
  }

  Future<void> dispose() async {
    await _remoteSub?.cancel();
    await _halt();
    await _controller.close();
  }
}
