import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:projeto_leitor/app/di/core_providers.dart';
import 'package:projeto_leitor/core/database/app_database.dart';
import 'package:projeto_leitor/features/focus_mode/domain/focus_mode_bridge.dart';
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
  Future<void> speak(String text, {double rate = 1.0}) {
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
}
