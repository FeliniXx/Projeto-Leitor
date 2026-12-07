import 'dart:async';
import 'dart:io';

import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:projeto_leitor/core/database/app_database.dart';
import 'package:projeto_leitor/features/annotations/domain/text_line_index.dart';
import 'package:projeto_leitor/features/tts_audio/domain/tts_orchestrator.dart';
import 'package:projeto_leitor/features/tts_audio/domain/tts_page_content.dart';
import 'package:projeto_leitor/features/tts_audio/domain/tts_ports.dart';
import 'package:projeto_leitor/features/tts_audio/domain/tts_segmenter.dart';

class _FakeNativeSpeech implements NativeSpeechEngine {
  final List<String> spoken = [];
  final List<String?> spokenLanguages = [];
  Completer<void>? _active;
  bool autoComplete = true;

  @override
  Future<void> speak(
    String text, {
    double rate = 1.0,
    String? language,
  }) async {
    spoken.add(text);
    spokenLanguages.add(language);
    if (autoComplete) return;
    _active = Completer<void>();
    return _active!.future;
  }

  void finishCurrent() {
    if (_active != null && !_active!.isCompleted) {
      _active!.complete();
    }
  }

  @override
  Future<void> stop() async {
    finishCurrent();
  }
}

class _FakeFilePlayer implements AudioFilePlayer {
  final List<String> playedPaths = [];
  bool paused = false;
  Completer<void>? _active;
  bool autoComplete = true;

  @override
  Future<void> play(String path) async {
    playedPaths.add(path);
    paused = false;
    if (autoComplete) return;
    _active = Completer<void>();
    return _active!.future;
  }

  void finishCurrent() {
    if (_active != null && !_active!.isCompleted) {
      _active!.complete();
    }
  }

  @override
  Future<void> pause() async {
    paused = true;
  }

  @override
  Future<void> resume() async {
    paused = false;
  }

  @override
  Future<void> stop() async {
    finishCurrent();
  }
}

class _FakeCloneClient implements VoiceCloneClient {
  bool shouldThrow = false;
  int payloadSize = 64;
  final List<String> requestedTexts = [];

  @override
  Future<Uint8List> synthesize({
    required String text,
    required String voiceId,
    required double speed,
  }) async {
    if (shouldThrow) {
      throw const VoiceCloneException('API indisponível', statusCode: 503);
    }
    requestedTexts.add(text);
    return Uint8List.fromList(List<int>.filled(payloadSize, 42));
  }
}

class _FakeNowPlaying implements NowPlayingSink {
  final List<({String title, String subtitle, bool playing})> updates = [];

  @override
  Future<void> update({
    required String title,
    required String subtitle,
    required bool playing,
  }) async {
    updates.add((title: title, subtitle: subtitle, playing: playing));
  }
}

void main() {
  group('TtsSegmenter & TtsCacheKey & mergeRectsIntoLines', () {
    test('splits paragraphs/sentences, merges short ones and bounds long lines', () {
      const segmenter = TtsSegmenter(maxChars: 80, minChars: 20);
      final text = 'Oi! Curto.\n\n'
          'Primeira frase suficientemente longa para passar do mínimo. '
          'Segunda frase também longa para fechar separadamente.\n\n'
          '${List.generate(18, (i) => 'palavra$i').join(' ')}';

      final segments = segmenter.split(text);
      expect(segments.length, greaterThanOrEqualTo(4));
      expect(segments.first.text, 'Oi! Curto.');
      for (final seg in segments) {
        expect(seg.text.length, lessThanOrEqualTo(80));
        expect(seg.end, greaterThan(seg.start));
      }
    });

    test('computes deterministic SHA-256 key sensitive to voice and speed', () {
      final k1 = TtsCacheKey.compute(
        text: 'Olá   mundo  ',
        voiceProfileId: 'voice-1',
        speed: 1.0,
      );
      final k2 = TtsCacheKey.compute(
        text: 'Olá mundo',
        voiceProfileId: 'voice-1',
        speed: 1.0,
      );
      final k3 = TtsCacheKey.compute(
        text: 'Olá mundo',
        voiceProfileId: 'voice-2',
        speed: 1.0,
      );
      final k4 = TtsCacheKey.compute(
        text: 'Olá mundo',
        voiceProfileId: 'voice-1',
        speed: 1.25,
      );

      expect(k1, equals(k2));
      expect(k1, isNot(equals(k3)));
      expect(k1, isNot(equals(k4)));
    });

    test('merges per-fragment rects on the same line without merging lines', () {
      final merged = mergeRectsIntoLines(const [
        TextRect(10, 100, 40, 88),
        TextRect(45, 100, 90, 88),
        TextRect(10, 80, 60, 68),
      ]);
      expect(merged, hasLength(2));
      expect(merged.first, equals(const TextRect(10, 100, 90, 88)));
      expect(merged.last, equals(const TextRect(10, 80, 60, 68)));
    });
  });

  group('TtsOrchestrator', () {
    late AppDatabase db;
    late Directory tempDir;
    late _FakeNativeSpeech native;
    late _FakeFilePlayer filePlayer;
    late _FakeCloneClient cloneClient;
    late _FakeNowPlaying nowPlaying;
    late StreamController<String> remoteCmds;
    late bool online;

    setUp(() async {
      db = AppDatabase.forTesting(NativeDatabase.memory());
      tempDir = await Directory.systemTemp.createTemp('tts_orch_test_');
      native = _FakeNativeSpeech();
      filePlayer = _FakeFilePlayer();
      cloneClient = _FakeCloneClient();
      nowPlaying = _FakeNowPlaying();
      remoteCmds = StreamController<String>.broadcast();
      online = true;

      final now = DateTime.now().millisecondsSinceEpoch;
      await db.booksDao.insertImportedBook(
        book: BooksCompanion.insert(
          id: 'book-tts',
          title: 'Livro Narrado',
          fileHash: 'hash-tts',
          spineColorHex: '#7F3F2B',
          pageCount: const Value(10),
          addedAt: now,
          updatedAt: now,
        ),
      );
    });

    tearDown(() async {
      await remoteCmds.close();
      await db.close();
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    });

    TtsOrchestrator buildOrchestrator({
      int prefetchAhead = 2,
      int maxCacheBytes = 10 * 1024 * 1024,
    }) {
      return TtsOrchestrator(
        cacheDao: db.ttsCacheDao,
        nativeEngine: native,
        filePlayer: filePlayer,
        cacheDirectory: () async => tempDir,
        isOnline: () async => online,
        cloneClient: () => cloneClient,
        nowPlaying: nowPlaying,
        remoteCommands: remoteCmds.stream,
        prefetchAhead: prefetchAhead,
        maxCacheBytes: maxCacheBytes,
      );
    }

    test('synthesizes + prefetches cloned voice online, then replays 100% offline with 0 API calls',
        () async {
      final orch = buildOrchestrator(prefetchAhead: 2);
      const segments = [
        TtsSegment(index: 0, start: 0, end: 15, text: 'Primeiro trecho.'),
        TtsSegment(index: 1, start: 16, end: 30, text: 'Segundo trecho.'),
        TtsSegment(index: 2, start: 31, end: 46, text: 'Terceiro trecho.'),
      ];
      const voice = TtsVoiceSelection.cloned(voiceId: 'v-custom', speed: 1.0);

      // 1. Online pass: synthesizes and caches all 3 segments.
      await orch.play(
        bookId: 'book-tts',
        pageNumber: 1,
        segments: segments,
        voice: voice,
        title: 'Livro Narrado',
      );
      await Future<void>.delayed(const Duration(milliseconds: 20));

      expect(orch.apiCalls, equals(3));
      expect(filePlayer.playedPaths, hasLength(3));
      expect(native.spoken, isEmpty);
      expect(await db.ttsCacheDao.countForBook('book-tts'), equals(3));
      expect(await db.ttsCacheDao.narratedPages('book-tts'), equals([1]));

      // 2. Switch offline and replay same chapter: 0 new API calls, served from cache!
      online = false;
      cloneClient.shouldThrow = true; // even if called, would fail
      filePlayer.playedPaths.clear();
      final hitsBeforeOffline = orch.cacheHits;

      final sources = <TtsAudioSource?>[];
      final sub = orch.states.listen((s) {
        if (s.status == TtsPlaybackStatus.playing) {
          sources.add(s.source);
        }
      });

      await orch.play(
        bookId: 'book-tts',
        pageNumber: 1,
        segments: segments,
        voice: voice,
        title: 'Livro Narrado',
      );
      await sub.cancel();

      expect(orch.apiCalls, equals(3)); // unchanged: zero new billing
      expect(orch.cacheHits - hitsBeforeOffline, equals(3));
      expect(filePlayer.playedPaths, hasLength(3));
      expect(sources, everyElement(TtsAudioSource.cache));
      expect(native.spoken, isEmpty);

      await orch.dispose();
    });

    test('falls back to native offline TTS when offline or clone API fails', () async {
      final orch = buildOrchestrator();
      online = false;
      const segments = [
        TtsSegment(index: 0, start: 0, end: 18, text: 'Texto sem cache.'),
      ];

      await orch.play(
        bookId: 'book-tts',
        pageNumber: 2,
        segments: segments,
        voice: const TtsVoiceSelection.cloned(voiceId: 'v-custom'),
      );

      expect(orch.apiCalls, equals(0));
      expect(native.spoken, equals(['Texto sem cache.']));

      // Also falls back when online but API returns HTTP error.
      online = true;
      cloneClient.shouldThrow = true;
      await orch.play(
        bookId: 'book-tts',
        pageNumber: 2,
        segments: segments,
        voice: const TtsVoiceSelection.cloned(voiceId: 'v-custom'),
      );

      expect(native.spoken, hasLength(2));
      await orch.dispose();
    });

    test('supports pause, resume, skipNext, skipPrevious and remote lock-screen commands',
        () async {
      final orch = buildOrchestrator(prefetchAhead: 0);
      filePlayer.autoComplete = false;
      const segments = [
        TtsSegment(index: 0, start: 0, end: 10, text: 'Trecho um.'),
        TtsSegment(index: 1, start: 11, end: 23, text: 'Trecho dois.'),
        TtsSegment(index: 2, start: 24, end: 36, text: 'Trecho três.'),
      ];

      final playFuture = orch.play(
        bookId: 'book-tts',
        pageNumber: 1,
        segments: segments,
        voice: const TtsVoiceSelection.cloned(voiceId: 'v-custom'),
        title: 'Livro Narrado',
      );

      for (var i = 0;
          i < 40 && orch.state.status != TtsPlaybackStatus.playing;
          i++) {
        await Future<void>.delayed(const Duration(milliseconds: 10));
      }
      expect(orch.state.segmentIndex, equals(0));
      expect(orch.state.status, TtsPlaybackStatus.playing);

      remoteCmds.add('pause');
      await Future<void>.delayed(const Duration(milliseconds: 10));
      expect(orch.state.status, TtsPlaybackStatus.paused);
      expect(filePlayer.paused, isTrue);

      remoteCmds.add('play');
      await Future<void>.delayed(const Duration(milliseconds: 10));
      expect(orch.state.status, TtsPlaybackStatus.playing);
      expect(filePlayer.paused, isFalse);

      // Skip forward from 0 -> 1, then back -> 0
      await orch.skipNext();
      for (var i = 0;
          i < 40 &&
              (orch.state.segmentIndex != 1 ||
                  orch.state.status != TtsPlaybackStatus.playing);
          i++) {
        await Future<void>.delayed(const Duration(milliseconds: 10));
      }
      expect(orch.state.segmentIndex, equals(1));

      await orch.skipPrevious();
      for (var i = 0;
          i < 40 &&
              (orch.state.segmentIndex != 0 ||
                  orch.state.status != TtsPlaybackStatus.playing);
          i++) {
        await Future<void>.delayed(const Duration(milliseconds: 10));
      }
      expect(orch.state.segmentIndex, equals(0));

      remoteCmds.add('stop');
      await playFuture;
      expect(orch.state.status, TtsPlaybackStatus.idle);
      expect(nowPlaying.updates, isNotEmpty);

      await orch.dispose();
    });

    test('evicts least-recently-used cache entry when exceeding maxCacheBytes',
        () async {
      cloneClient.payloadSize = 60;
      final orch = buildOrchestrator(prefetchAhead: 0, maxCacheBytes: 100);
      const segments = [
        TtsSegment(index: 0, start: 0, end: 10, text: 'Primeiro item.'),
        TtsSegment(index: 1, start: 11, end: 22, text: 'Segundo item.'),
      ];

      await orch.play(
        bookId: 'book-tts',
        pageNumber: 1,
        segments: segments,
        voice: const TtsVoiceSelection.cloned(voiceId: 'v-custom'),
      );

      // Only the newest item (60 <= 100) survives LRU eviction (120 > 100).
      final rows = await db.ttsCacheDao.listLeastRecentlyUsed();
      expect(rows, hasLength(1));
      expect(await File(rows.single.localAudioPath).exists(), isTrue);

      await orch.dispose();
    });

    test('coalesces abbreviations and decimal numbers without splitting', () {
      const segmenter = TtsSegmenter(maxChars: 120, minChars: 10);
      final segments = segmenter.split(
        'Dr. Silva analisou a Fig. 2 na p. 42 com fator 3.14 neste estudo. '
        'Depois concluiu o capítulo.',
      );
      expect(segments, hasLength(2));
      expect(
        segments.first.text,
        'Dr. Silva analisou a Fig. 2 na p. 42 com fator 3.14 neste estudo.',
      );
      expect(segments.last.text, 'Depois concluiu o capítulo.');
    });

    test('playContinuous advances smoothly across pages and passes language lock',
        () async {
      final orch = buildOrchestrator();
      final loadedPages = <int>[];

      await orch.playContinuous(
        bookId: 'book-cont',
        startPage: 1,
        totalPages: 3,
        voice: const TtsVoiceSelection.native(language: 'en-US'),
        onPageLoaded: (c) => loadedPages.add(c.pageNumber),
        loader: (page) async => TtsPageContent(
          pageNumber: page,
          segments: [
            TtsSegment(
              index: 0,
              start: 0,
              end: 18,
              text: 'Sentence on page $page.',
            ),
          ],
          highlightRectsFor: (_) => const [],
        ),
      );

      expect(
        native.spoken,
        ['Sentence on page 1.', 'Sentence on page 2.', 'Sentence on page 3.'],
      );
      expect(native.spokenLanguages, ['en-US', 'en-US', 'en-US']);
      expect(loadedPages, [1, 2, 3]);
      expect(orch.state.status, TtsPlaybackStatus.completed);

      await orch.dispose();
    });
  });
}
