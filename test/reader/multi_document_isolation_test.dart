import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:projeto_leitor/app/di/core_providers.dart';
import 'package:projeto_leitor/app/theme/reading_themes.dart';
import 'package:projeto_leitor/core/database/app_database.dart';
import 'package:projeto_leitor/core/database/daos/books_dao.dart';
import 'package:projeto_leitor/features/annotations/domain/ink_stroke.dart';
import 'package:projeto_leitor/features/annotations/domain/text_line_index.dart';
import 'package:projeto_leitor/features/annotations/presentation/annotation_canvas_layer.dart';
import 'package:projeto_leitor/features/reader/domain/reader_pane_state.dart';
import 'package:projeto_leitor/features/reader/presentation/widgets/reader_overlays_stack.dart';
import 'package:projeto_leitor/features/tts_audio/domain/tts_page_content.dart';

void main() {
  late AppDatabase db;
  late BookWithProgress book1;
  late BookWithProgress book2;

  setUp(() async {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    final now = DateTime.now().millisecondsSinceEpoch;

    await db.booksDao.insertImportedBook(
      book: BooksCompanion.insert(
        id: 'book-left',
        title: 'Livro Esquerda',
        fileHash: 'hash-left',
        spineColorHex: '#7F3F2B',
        pageCount: const Value(200),
        addedAt: now,
        updatedAt: now,
      ),
    );
    await db.booksDao.insertImportedBook(
      book: BooksCompanion.insert(
        id: 'book-right',
        title: 'Livro Direita',
        fileHash: 'hash-right',
        spineColorHex: '#2F5249',
        pageCount: const Value(300),
        addedAt: now + 1,
        updatedAt: now + 1,
      ),
    );

    final b1 = (await db.booksDao.findById('book-left'))!;
    final b2 = (await db.booksDao.findById('book-right'))!;
    book1 = BookWithProgress(book: b1, progress: null);
    book2 = BookWithProgress(book: b2, progress: null);
  });

  tearDown(() async {
    await db.close();
  });

  test('two open panes in readerControllerProvider stay completely isolated',
      () async {
    final container = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
      ],
    );
    addTearDown(() async {
      container.dispose();
      await Future<void>.delayed(const Duration(milliseconds: 25));
    });

    const keyPrimary = ReaderPaneKey(
      paneId: 'primary',
      bookId: 'book-left',
      initialPage: 10,
      initialTotalPages: 200,
    );
    const keySecondary = ReaderPaneKey(
      paneId: 'secondary',
      bookId: 'book-right',
      initialPage: 80,
      initialTotalPages: 300,
    );

    final sub1 = container.listen(
      readerControllerProvider(keyPrimary),
      (_, __) {},
    );
    final sub2 = container.listen(
      readerControllerProvider(keySecondary),
      (_, __) {},
    );
    addTearDown(sub1.close);
    addTearDown(sub2.close);

    final c1 = sub1.read();
    final c2 = sub2.read();
    expect(identical(c1, c2), isFalse);

    // Independent pagination, color profile, zoom, and S Pen tool settings.
    c1.setCurrentPage(24);
    c1.setColorProfile(ReadingColorProfile.sepia);
    c1.selectTool(AnnotationToolMode.hybridPen);
    c1.selectInkColor('#9B2C2C');
    c1.setActiveDrawing(true);

    expect(c2.currentPage, equals(80));
    expect(c2.colorProfile, equals(ReadingColorProfile.naturalPaper));
    expect(c2.toolState.value.toolMode, equals(AnnotationToolMode.navigate));
    expect(c2.toolState.value.inkColorHex, equals('#1E293B'));
    expect(c2.isActivelyDrawing.value, isFalse);

    await c1.flushProgress(forceImmediate: true);
    await c2.flushProgress(forceImmediate: true);

    final p1 = await (db.select(db.readingProgresses)
          ..where((t) => t.bookId.equals('book-left')))
        .getSingle();
    final p2 = await (db.select(db.readingProgresses)
          ..where((t) => t.bookId.equals('book-right')))
        .getSingle();
    expect(p1.currentPage, equals(24));
    expect(p2.currentPage, equals(80));
  });

  test('SplitReaderSessionNotifier and OpenReaderBooksNotifier track split panes and reference counts',
      () {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    final split = container.read(splitReaderSessionProvider.notifier);
    split.openPrimary(book1);
    expect(container.read(splitReaderSessionProvider)?.isSplitActive, isFalse);

    split.openSecondary(book2);
    final session = container.read(splitReaderSessionProvider)!;
    expect(session.isSplitActive, isTrue);
    expect(session.openBookIds, equals({'book-left', 'book-right'}));

    split.setSplitRatio(0.95);
    expect(container.read(splitReaderSessionProvider)!.splitRatio, equals(0.75));

    split.swapPanes();
    expect(
      container.read(splitReaderSessionProvider)!.primaryBook.book.id,
      equals('book-right'),
    );

    // Reference counting keeps protected book active while a second pane still shows it.
    final openBooks = container.read(openReaderBooksProvider.notifier);
    openBooks.register('book-left');
    openBooks.register('book-left');
    openBooks.register('book-right');
    expect(
      container.read(openReaderBooksProvider),
      equals({'book-left', 'book-right'}),
    );

    openBooks.unregister('book-left');
    expect(
      container.read(openReaderBooksProvider),
      equals({'book-left', 'book-right'}),
    );

    openBooks.unregister('book-left');
    expect(container.read(openReaderBooksProvider), equals({'book-right'}));
  });

  testWidgets(
    'side-by-side ReaderOverlaysStack widgets isolate S Pen tools and scope TTS highlight by bookId',
    (tester) async {
      final container = ProviderContainer(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
        ],
      );

      final c1 = container.read(
        readerControllerProvider(
          const ReaderPaneKey(
            paneId: 'primary',
            bookId: 'book-left',
            initialPage: 5,
            initialTotalPages: 200,
          ),
        ),
      );
      final c2 = container.read(
        readerControllerProvider(
          const ReaderPaneKey(
            paneId: 'secondary',
            bookId: 'book-right',
            initialPage: 5,
            initialTotalPages: 300,
          ),
        ),
      );

      final emptyIndex = Future.value(TextLineIndex(fragments: const []));

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            home: Scaffold(
              body: Row(
                children: [
                  SizedBox(
                    width: 240,
                    height: 360,
                    child: ReaderOverlaysStack(
                      bookId: 'book-left',
                      pageNumber: 5,
                      pageWidthPt: 600,
                      pageHeightPt: 800,
                      annotationsDao: db.annotationsDao,
                      lineIndexFuture: emptyIndex,
                      controller: c1,
                    ),
                  ),
                  SizedBox(
                    width: 240,
                    height: 360,
                    child: ReaderOverlaysStack(
                      bookId: 'book-right',
                      pageNumber: 5,
                      pageWidthPt: 600,
                      pageHeightPt: 800,
                      annotationsDao: db.annotationsDao,
                      lineIndexFuture: emptyIndex,
                      controller: c2,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      // Mutate S Pen state only on pane 1; verify pane 2 remains unaffected.
      c1.selectTool(AnnotationToolMode.hybridPen);
      c1.selectInkColor('#9B2C2C');
      await tester.pump();

      final canvases = tester
          .widgetList<AnnotationCanvasLayer>(find.byType(AnnotationCanvasLayer))
          .toList();
      expect(canvases, hasLength(2));
      expect(canvases[0].toolMode, equals(AnnotationToolMode.hybridPen));
      expect(canvases[0].inkColorHex, equals('#9B2C2C'));
      expect(canvases[1].toolMode, equals(AnnotationToolMode.navigate));
      expect(canvases[1].inkColorHex, equals('#1E293B'));

      // Trigger a TTS highlight scoped to 'book-left' page 5; only 1 CustomPaint inside
      // TtsHighlightOverlay should be visible even though both panes are on page 5.
      container.read(ttsHighlightProvider.notifier).set(
            const TtsHighlight(
              bookId: 'book-left',
              pageNumber: 5,
              rects: [Rect.fromLTWH(0.1, 0.1, 0.5, 0.05)],
            ),
          );
      await tester.pump();

      final customPaintsInHighlights = find.descendant(
        of: find.byKey(const ValueKey<String>('tts_highlight_book-left'))
            .evaluate()
            .isNotEmpty
            ? find.byKey(const ValueKey<String>('tts_highlight_book-left'))
            : find.byType(ReaderOverlaysStack).first,
        matching: find.byType(CustomPaint),
      );
      final rightPaints = find.descendant(
        of: find.byType(ReaderOverlaysStack).last,
        matching: find.byType(CustomPaint),
      );
      // Pane 1 has canvas CustomPaints + 1 TTS highlight CustomPaint; pane 2 has 1 fewer CustomPaint.
      expect(
        customPaintsInHighlights.evaluate().length,
        greaterThan(rightPaints.evaluate().length),
      );

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 20));
      container.dispose();
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 25)),
      );
    },
  );
}
