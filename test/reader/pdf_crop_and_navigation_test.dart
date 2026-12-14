import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:projeto_leitor/app/di/core_providers.dart';
import 'package:projeto_leitor/core/database/app_database.dart';
import 'package:projeto_leitor/features/ai_indexing/domain/llm_client.dart';
import 'package:projeto_leitor/features/annotations/domain/ink_stroke.dart';
import 'package:projeto_leitor/features/annotations/domain/text_line_index.dart';
import 'package:projeto_leitor/features/annotations/presentation/annotation_canvas_layer.dart';
import 'package:projeto_leitor/features/annotations/presentation/sticky_note_overlay.dart';
import 'package:projeto_leitor/features/reader/application/reader_controller.dart';
import 'package:projeto_leitor/features/reader/domain/chapter_progress_calculator.dart';
import 'package:projeto_leitor/features/reader/domain/navigation_jump_history.dart';
import 'package:projeto_leitor/features/reader/domain/offline_dictionary.dart';
import 'package:projeto_leitor/features/reader/domain/pdf_page_crop_calculator.dart';
import 'package:projeto_leitor/features/reader/presentation/widgets/edge_brightness_gesture.dart';
import 'package:projeto_leitor/features/reader/presentation/widgets/pdf_cropped_page_frame.dart';
import 'package:projeto_leitor/features/reader/presentation/widgets/word_lookup_sheet.dart';

class _RecordingCuratorLlmClient implements LlmClient {
  CuratorPromptRequest? lastRequest;

  @override
  Future<BookCategorizationResult> categorizeBook(
    BookCategorizationInput input,
  ) async {
    return const BookCategorizationResult(
      tags: ['teste'],
      shelves: [],
      summary: 'Resumo',
    );
  }

  @override
  Future<CuratorReply> askCurator(CuratorPromptRequest request) async {
    lastRequest = request;
    return CuratorReply(
      message: 'Conceito conectado ao capítulo 2 do livro.',
      suggestedFollowUps: const ['Ver exemplo na p. 14'],
      appliedTone: request.voiceTone,
    );
  }
}

void main() {
  group('PdfPageCropCalculator', () {
    test('crops white margins with padding and honors sparse safeguard', () {
      // Page 600x800 pt (Y-up in PDF space).
      final lineIndex = TextLineIndex(
        fragments: const [
          TextFragmentBox(
            text: 'Bloco principal',
            bounds: TextRect(120, 640, 480, 160),
          ),
        ],
      );

      final cropped = PdfPageCropCalculator.computeVisibleRect(
        half: ScannedHalf.full,
        autoCropMargins: true,
        lineIndex: lineIndex,
        pageWidthPt: 600,
        pageHeightPt: 800,
        paddingRatio: 0.02,
      );

      // Horizontal: 120/600=0.20, 480/600=0.80 -> with 0.02 pad: 0.18..0.82
      expect(cropped.left, closeTo(0.18, 1e-4));
      expect(cropped.right, closeTo(0.82, 1e-4));
      // Vertical (PDF top=640 -> UI top=1-640/800=0.20; bottom=160 -> UI bottom=0.80)
      expect(cropped.top, closeTo(0.18, 1e-4));
      expect(cropped.bottom, closeTo(0.82, 1e-4));

      // Tiny single page number near bottom edge should trigger minVisibleFraction safeguard.
      final sparseIndex = TextLineIndex(
        fragments: const [
          TextFragmentBox(
            text: '42',
            bounds: TextRect(290, 50, 310, 30),
          ),
        ],
      );
      final sparseRect = PdfPageCropCalculator.computeVisibleRect(
        half: ScannedHalf.full,
        autoCropMargins: true,
        lineIndex: sparseIndex,
        pageWidthPt: 600,
        pageHeightPt: 800,
      );
      expect(sparseRect.width, greaterThanOrEqualTo(0.35));
      expect(sparseRect.height, greaterThanOrEqualTo(0.35));
    });

    test('splits double scanned pages into virtual left/right slots', () {
      expect(
        PdfPageCropCalculator.spreadCount(
          totalPages: 3,
          isDoublePage: true,
          splitDoubleScannedPages: true,
        ),
        6,
      );

      final slot0 = PdfPageCropCalculator.slotsForSpread(
        spreadIndex: 0,
        totalPages: 3,
        isDoublePage: true,
        splitDoubleScannedPages: true,
      );
      final slot1 = PdfPageCropCalculator.slotsForSpread(
        spreadIndex: 1,
        totalPages: 3,
        isDoublePage: true,
        splitDoubleScannedPages: true,
      );
      final slot5 = PdfPageCropCalculator.slotsForSpread(
        spreadIndex: 5,
        totalPages: 3,
        isDoublePage: true,
        splitDoubleScannedPages: true,
      );

      expect(slot0.single.pageNumber, 1);
      expect(slot0.single.half, ScannedHalf.left);
      expect(slot1.single.pageNumber, 1);
      expect(slot1.single.half, ScannedHalf.right);
      expect(slot5.single.pageNumber, 3);
      expect(slot5.single.half, ScannedHalf.right);
    });

    test('normalized viewport <-> full-page coordinates round-trip accurately',
        () {
      const visibleRect = Rect.fromLTRB(0.5, 0.15, 0.95, 0.85);
      const original = Offset(0.725, 0.5);
      final viewport =
          PdfPageCropCalculator.pageToViewportNormalized(original, visibleRect);
      expect(viewport.dx, closeTo(0.5, 1e-6));
      expect(viewport.dy, closeTo(0.5, 1e-6));

      final restored =
          PdfPageCropCalculator.viewportToPageNormalized(viewport, visibleRect);
      expect(restored.dx, closeTo(original.dx, 1e-6));
      expect(restored.dy, closeTo(original.dy, 1e-6));
    });
  });

  group('PdfCroppedPageFrame overlay alignment', () {
    testWidgets(
        'preserves [0..1] S Pen magnetic highlight & sticky-note alignment under auto-crop + right split',
        (tester) async {
      // Full page: 800 x 600 pt. Right-half content sits at PDF X=[440..760], Y=[120..480]
      // which in normalized UI space is X=[0.55..0.95], Y=[0.20..0.80].
      const pageW = 800.0;
      const pageH = 600.0;
      final lineIndex = TextLineIndex(
        fragments: const [
          TextFragmentBox(
            text: 'Coluna esquerda',
            bounds: TextRect(40, 340, 320, 310),
          ),
          TextFragmentBox(
            text: 'Parágrafo direito',
            bounds: TextRect(440, 320, 760, 280),
          ),
        ],
      );

      final visibleRect = PdfPageCropCalculator.computeVisibleRect(
        half: ScannedHalf.right,
        autoCropMargins: true,
        lineIndex: lineIndex,
        pageWidthPt: pageW,
        pageHeightPt: pageH,
        paddingRatio: 0.02,
      );
      expect(visibleRect.left, greaterThanOrEqualTo(0.5));

      MagneticHighlightGeometry? committedHighlight;
      final now = DateTime.now().millisecondsSinceEpoch;
      final notes = [
        StickyNote(
          id: 'note-right',
          bookId: 'b1',
          pageNumber: 1,
          relX: 0.72,
          relY: 0.45,
          colorHex: '#FFF3A8',
          content: 'Nota direita',
          createdAt: now,
          updatedAt: now,
        ),
      ];

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: 360,
                child: PdfCroppedPageFrame(
                  fullAspectRatio: pageW / pageH,
                  visibleRect: visibleRect,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      const ColoredBox(color: Colors.white),
                      AnnotationCanvasLayer(
                        pageWidthPt: pageW,
                        pageHeightPt: pageH,
                        lineIndex: lineIndex,
                        toolMode: AnnotationToolMode.hybridPen,
                        stylusOnlyMode: true,
                        inkColorHex: '#1E293B',
                        highlightColorHex: '#FFE066',
                        strokeWidth: 3.0,
                        zoomScale: 1.0,
                        committedAnnotations: const [],
                        onCommitInkStroke: (_) async {},
                        onCommitMagneticHighlight: (hl) async {
                          committedHighlight = hl;
                        },
                        onEraseAtNormalized: (_, __) async {},
                        onCreateStickyNoteAtNormalized: (_) async {},
                      ),
                      StickyNoteOverlay(
                        notes: notes,
                        onUpdateContent: (_, __) async {},
                        onUpdatePosition: (_, __, ___) async {},
                        onDeleteNote: (_) async {},
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      final frameBox = tester.getRect(find.byType(PdfCroppedPageFrame));
      final stickyCenter =
          tester.getCenter(find.byKey(const ValueKey('sticky-pin-note-right')));
      expect(frameBox.contains(stickyCenter), isTrue);

      // Drag a stylus stroke horizontally across the center of the cropped right frame.
      final yMid = frameBox.center.dy;
      final pointer = TestPointer(1, PointerDeviceKind.stylus);
      await tester.sendEventToBinding(
        pointer.down(Offset(frameBox.left + frameBox.width * 0.25, yMid)),
      );
      await tester.sendEventToBinding(
        pointer.move(Offset(frameBox.left + frameBox.width * 0.75, yMid)),
      );
      await tester.sendEventToBinding(pointer.up());
      await tester.pump();

      expect(committedHighlight, isNotNull);
      expect(committedHighlight!.extractedText, contains('Parágrafo direito'));
      expect(committedHighlight!.normalizedRects.first.left, greaterThanOrEqualTo(0.5));
    });
  });

  group('NavigationJumpHistory, ChapterProgressCalculator & Brightness', () {
    test('NavigationJumpHistory skips no-ops and unwinds jumps LIFO', () {
      final history = NavigationJumpHistory();
      history.recordJump(fromPage: 5, toPage: 5, source: 'toc');
      expect(history.canGoBack, isFalse);

      history.recordJump(fromPage: 5, toPage: 40, source: 'toc');
      history.recordJump(fromPage: 40, toPage: 92, source: 'curator');
      expect(history.length, 2);
      expect(history.peek?.pageNumber, 40);
      expect(history.peek?.source, 'curator');

      expect(history.popBack()?.pageNumber, 40);
      expect(history.popBack()?.pageNumber, 5);
      expect(history.popBack(), isNull);
    });

    test('ChapterProgressCalculator reports current chapter and remaining pages',
        () {
      const outline = [
        ChapterOutlineEntry(title: 'Prefácio', startPage: 1),
        ChapterOutlineEntry(title: 'Capítulo 1', startPage: 5),
        ChapterOutlineEntry(title: 'Capítulo 2', startPage: 20),
      ];

      final p12 = ChapterProgressCalculator.forPage(
        currentPage: 12,
        totalPages: 40,
        outline: outline,
      );
      expect(p12, isNotNull);
      expect(p12!.chapterTitle, 'Capítulo 1');
      expect(p12.chapterStartPage, 5);
      expect(p12.chapterEndPage, 19);
      expect(p12.pagesRemainingInChapter, 7);

      final lastChap = ChapterProgressCalculator.forPage(
        currentPage: 35,
        totalPages: 40,
        outline: outline,
      );
      expect(lastChap!.chapterTitle, 'Capítulo 2');
      expect(lastChap.chapterEndPage, 40);
      expect(lastChap.pagesRemainingInChapter, 5);
    });

    test('ReaderController.setBrightness debounces persistence at 500ms',
        () async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);

      final persisted = <double>[];
      final controller = ReaderController(
        bookId: 'b-bright',
        initialPage: 1,
        initialTotalPages: 10,
        booksDao: db.booksDao,
        annotationsDao: db.annotationsDao,
        bookmarksDao: db.bookmarksDao,
        onPersistBrightness: persisted.add,
        brightnessDebounceDuration: const Duration(milliseconds: 80),
      );
      addTearDown(controller.dispose);

      controller.setBrightness(0.8);
      controller.setBrightness(0.5);
      controller.setBrightness(0.1); // Clamped to 0.2
      expect(controller.brightnessLevel.value, closeTo(0.2, 1e-6));
      expect(persisted, isEmpty);

      await Future<void>.delayed(const Duration(milliseconds: 120));
      expect(persisted, [closeTo(0.2, 1e-6)]);
    });

    testWidgets(
        'EdgeBrightnessGesture adjusts on touch vertical drag and ignores stylus/horizontal',
        (tester) async {
      var brightness = 1.0;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Stack(
              children: [
                const SizedBox(width: 400, height: 600),
                EdgeBrightnessGesture(
                  brightness: brightness,
                  edgeWidth: 40,
                  sensitivity: 200,
                  onBrightnessChanged: (next) => brightness = next,
                ),
              ],
            ),
          ),
        ),
      );

      // Stylus drag on left edge must NOT change brightness.
      final stylus = TestPointer(10, PointerDeviceKind.stylus);
      await tester.sendEventToBinding(stylus.down(const Offset(16, 150)));
      await tester.sendEventToBinding(stylus.move(const Offset(16, 300)));
      await tester.sendEventToBinding(stylus.up());
      await tester.pump();
      expect(brightness, 1.0);

      // Vertical touch drag down on left edge decreases brightness.
      final touch = TestPointer(11, PointerDeviceKind.touch);
      await tester.sendEventToBinding(touch.down(const Offset(16, 150)));
      await tester.sendEventToBinding(touch.move(const Offset(16, 250)));
      await tester.sendEventToBinding(touch.up());
      await tester.pump();
      expect(brightness, lessThan(0.9));
    });
  });

  group('OfflineDictionary & WordLookupSheet', () {
    test('OfflineDictionary resolves accented and normalized terms offline',
        () {
      final found = OfflineDictionary.lookup('Heurística!');
      expect(found.isFound, isTrue);
      expect(found.headword, 'heurística');

      final fallback = OfflineDictionary.lookup('termoinexistente123');
      expect(fallback.isFound, isFalse);
      expect(fallback.definition, contains('Curador'));
    });

    testWidgets(
        'WordLookupSheet queries Curator with saved voice tone and triggers citation jump',
        (tester) async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      final fakeLlm = _RecordingCuratorLlmClient();
      final now = DateTime.now().millisecondsSinceEpoch;

      await db.booksDao.insertImportedBook(
        book: BooksCompanion.insert(
          id: 'book-dict',
          title: 'Design Offline-First',
          author: const Value('Autor Teste'),
          fileHash: 'hash-dict',
          spineColorHex: '#5A3A28',
          pageCount: const Value(30),
          addedAt: now,
          updatedAt: now,
        ),
      );
      await db.curatorDao.updateProfile(
        name: 'Curadora Luna',
        avatarConfigJson: '{"hat":"none"}',
        voiceTone: CuratorVoiceTone.socratic.storageValue,
      );
      await db.searchDao.replaceBookChunksAndMarkIndexed(
        bookId: 'book-dict',
        chunks: [
          DocumentChunksCompanion.insert(
            bookId: 'book-dict',
            pageNumber: 14,
            chunkIndex: 0,
            content:
                'Heurística orienta a resolução incremental de conflitos offline.',
            chapterTitle: const Value('Cap. 2'),
            createdAt: now,
          ),
        ],
      );

      int? jumpedPage;

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appDatabaseProvider.overrideWithValue(db),
            llmClientProvider.overrideWithValue(fakeLlm),
          ],
          child: MaterialApp(
            home: Scaffold(
              body: WordLookupSheet(
                bookId: 'book-dict',
                bookTitle: 'Design Offline-First',
                currentPage: 3,
                selectedTerm: 'heurística',
                contextExcerpt: 'Uma heurística local acelera a resposta.',
                onJumpToPage: (page) => jumpedPage = page,
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)),
      );
      await tester.pump();

      expect(find.text('heurística'), findsWidgets);
      expect(find.text('substantivo feminino'), findsOneWidget);

      await tester.tap(find.text('Perguntar ao Curador'));
      await tester.pump();
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 40)),
      );
      await tester.pump();

      expect(fakeLlm.lastRequest, isNotNull);
      expect(fakeLlm.lastRequest!.voiceTone, CuratorVoiceTone.socratic);
      expect(fakeLlm.lastRequest!.curatorName, 'Curadora Luna');
      expect(
        fakeLlm.lastRequest!.snippets.any((s) => s.pageNumber == 14),
        isTrue,
      );
      expect(
        find.text('Conceito conectado ao capítulo 2 do livro.'),
        findsOneWidget,
      );

      final citationFinder = find.textContaining('p. 14');
      expect(citationFinder, findsOneWidget);
      await tester.tap(citationFinder);
      await tester.pump();
      expect(jumpedPage, 14);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 20));
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 25)),
      );
      await db.close();
    });
  });
}
