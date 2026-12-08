import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:projeto_leitor/app/di/core_providers.dart';
import 'package:projeto_leitor/core/database/app_database.dart';
import 'package:projeto_leitor/core/platform/focus_mode_bridge.dart';
import 'package:projeto_leitor/features/focus_mode/presentation/focus_session_sheet.dart';
import 'package:projeto_leitor/features/tts_audio/domain/tts_orchestrator.dart';
import 'package:projeto_leitor/features/tts_audio/domain/tts_page_content.dart';
import 'package:projeto_leitor/features/tts_audio/domain/tts_ports.dart';
import 'package:projeto_leitor/features/tts_audio/domain/tts_segmenter.dart';
import 'package:projeto_leitor/features/tts_audio/presentation/tts_highlight_overlay.dart';
import 'package:projeto_leitor/features/tts_audio/presentation/tts_player_panel.dart';

class _HoldSpeechEngine implements NativeSpeechEngine {
  Completer<void>? _active;

  @override
  Future<void> speak(String text, {double rate = 1.0, String? language}) {
    _active = Completer<void>();
    return _active!.future;
  }

  @override
  Future<void> stop() async {
    if (_active != null && !_active!.isCompleted) {
      _active!.complete();
    }
  }
}

class _NoopFilePlayer implements AudioFilePlayer {
  @override
  Future<void> play(String path) async {}

  @override
  Future<void> pause() async {}

  @override
  Future<void> resume() async {}

  @override
  Future<void> stop() async {}
}

class _DummyClone implements VoiceCloneClient {
  @override
  Future<Uint8List> synthesize({
    required String text,
    required String voiceId,
    required double speed,
  }) async =>
      Uint8List(8);
}

class _DeniedFocusBridge implements FocusModeBridge {
  @override
  Future<FocusStatus> getStatus() async => const FocusStatus(
        platform: 'android',
        supportsSystemDnd: true,
        permissionGranted: false,
      );

  @override
  Future<void> openPermissionSettings() async {}

  @override
  Future<FocusEnableResult> enable() async =>
      const FocusEnableResult.failed(FocusEnableFailure.permissionDenied);

  @override
  Future<FocusRestoreResult> restore() async =>
      const FocusRestoreResult(restored: false);
}

void main() {
  late AppDatabase db;
  late Directory tempDir;

  setUp(() async {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    tempDir = await Directory.systemTemp.createTemp('tts_ui_test_');
  });

  tearDown(() async {
    await db.close();
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  testWidgets('TtsPlayerPanel drives TtsHighlightOverlay while narrating offline',
      (tester) async {
    final orchestrator = TtsOrchestrator(
      cacheDao: db.ttsCacheDao,
      nativeEngine: _HoldSpeechEngine(),
      filePlayer: _NoopFilePlayer(),
      cacheDirectory: () async => tempDir,
      isOnline: () async => false,
      cloneClient: () => _DummyClone(),
    );

    final pageContent = TtsPageContent(
      pageNumber: 1,
      segments: const [
        TtsSegment(index: 0, start: 0, end: 20, text: 'Primeira sentença.'),
        TtsSegment(index: 1, start: 21, end: 40, text: 'Segunda sentença.'),
      ],
      highlightRectsFor: (_) => const [Rect.fromLTRB(0.1, 0.2, 0.8, 0.24)],
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          ttsOrchestratorProvider.overrideWithValue(orchestrator),
        ],
        child: MaterialApp(
          home: Scaffold(
            body: Stack(
              children: [
                const Positioned.fill(
                  child: TtsHighlightOverlay(pageNumber: 1),
                ),
                Positioned(
                  left: 16,
                  right: 16,
                  bottom: 16,
                  child: TtsPlayerPanel(
                    bookId: 'b1',
                    bookTitle: 'Livro',
                    currentPage: 1,
                    totalPages: 5,
                    loader: (_) async => pageContent,
                    onPageChanged: (_) {},
                    onClose: () {},
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    expect(find.text('Ouvir página 1'), findsOneWidget);

    await tester.tap(find.byTooltip('Ouvir'));
    await tester.pump();
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 30)),
    );
    await tester.pump();

    expect(
      find.text('Trecho 1/2 · Voz do sistema · offline'),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byType(TtsHighlightOverlay),
        matching: find.byType(CustomPaint),
      ),
      findsOneWidget,
    );

    await tester.tap(find.byTooltip('Parar'));
    await tester.pump();
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await tester.pump();

    expect(
      find.descendant(
        of: find.byType(TtsHighlightOverlay),
        matching: find.byType(CustomPaint),
      ),
      findsNothing,
    );

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 10));
    await orchestrator.dispose();
  });

  testWidgets('FocusSessionSheet shows clear permission-denied guidance while timer runs',
      (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          focusBridgeProvider.overrideWithValue(_DeniedFocusBridge()),
        ],
        child: const MaterialApp(
          home: Scaffold(
            body: FocusSessionSheet(),
          ),
        ),
      ),
    );
    await tester.pump();

    await tester.tap(find.text('Iniciar foco'));
    await tester.pump();
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 40)),
    );
    await tester.pump();

    // Countdown UI is running normally even though DND permission was denied.
    expect(find.text('25:00'), findsOneWidget);
    expect(find.text('Pausar'), findsOneWidget);
    expect(find.text('Cancelar'), findsOneWidget);
    expect(
      find.textContaining('Acesso ao Não Perturbe não concedido'),
      findsOneWidget,
    );
    expect(find.text('Conceder acesso'), findsOneWidget);
    expect(find.text('Tentar novamente'), findsOneWidget);

    await tester.tap(find.text('Cancelar'));
    await tester.pump();
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 40)),
    );
    await tester.pump();

    expect(find.textContaining('Sessão cancelada após'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 10));
  });

  testWidgets(
      'TtsPlayerPanel supports 1-tap Highlight/Sticky capture and debounced progress sync',
      (tester) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    await db.booksDao.insertImportedBook(
      book: BooksCompanion.insert(
        id: 'b-sync',
        title: 'Livro Narração',
        fileHash: 'hash-sync',
        spineColorHex: '#5A3A28',
        pageCount: const Value(5),
        addedAt: now,
        updatedAt: now,
      ),
    );

    final orchestrator = TtsOrchestrator(
      cacheDao: db.ttsCacheDao,
      nativeEngine: _HoldSpeechEngine(),
      filePlayer: _NoopFilePlayer(),
      cacheDirectory: () async => tempDir,
      isOnline: () async => false,
      cloneClient: () => _DummyClone(),
    );

    final pageContent = TtsPageContent(
      pageNumber: 2,
      segments: const [
        TtsSegment(index: 0, start: 0, end: 22, text: 'Trecho importante aqui.'),
      ],
      highlightRectsFor: (_) => const [Rect.fromLTRB(0.1, 0.2, 0.8, 0.25)],
    );

    (int page, List<Rect> rects, String text)? highlighted;
    (int page, List<Rect> rects, String excerpt)? stickyCreated;

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          ttsOrchestratorProvider.overrideWithValue(orchestrator),
        ],
        child: MaterialApp(
          home: Scaffold(
            body: TtsPlayerPanel(
              bookId: 'b-sync',
              bookTitle: 'Livro Narração',
              currentPage: 2,
              totalPages: 5,
              syncDebounceDuration: const Duration(milliseconds: 60),
              loader: (_) async => pageContent,
              onPageChanged: (_) {},
              onHighlightCurrentSegment: (page, rects, text) async {
                highlighted = (page, rects, text);
              },
              onCreateStickyForCurrentSegment: (page, rects, excerpt) async {
                stickyCreated = (page, rects, excerpt);
              },
              onClose: () {},
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.byTooltip('Ouvir'));
    await tester.pump();
    // Advance FakeAsync past the 60ms sync debounce timer, then let Drift SQLite IO finish.
    await tester.pump(const Duration(milliseconds: 80));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 40)),
    );
    await tester.pump();

    // Debounced TTS position sync persisted (page=2, segmentIndex=0).
    final progress = await (db.select(db.readingProgresses)
          ..where((t) => t.bookId.equals('b-sync')))
        .getSingleOrNull();
    expect(progress?.lastTtsPage, 2);
    expect(progress?.lastTtsSegmentIndex, 0);

    // 1-tap Highlight button triggers callback with active segment rects & text.
    await tester.tap(find.byTooltip('Destacar trecho narrado'));
    await tester.pump();
    expect(highlighted, isNotNull);
    expect(highlighted!.$1, 2);
    expect(highlighted!.$3, 'Trecho importante aqui.');

    // 1-tap Sticky Note button triggers callback with excerpt.
    await tester.tap(find.byTooltip('Criar post-it do trecho narrado'));
    await tester.pump();
    expect(stickyCreated, isNotNull);
    expect(stickyCreated!.$1, 2);
    expect(stickyCreated!.$3, 'Trecho importante aqui.');

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 20));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 25)),
    );
    await orchestrator.dispose();
  });
}
