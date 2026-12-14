import 'dart:io';

import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:projeto_leitor/app/theme/reading_themes.dart';
import 'package:projeto_leitor/core/database/app_database.dart';
import 'package:projeto_leitor/core/database/tables/tables.dart';
import 'package:projeto_leitor/core/network/network_probe.dart';
import 'package:projeto_leitor/features/annotations/domain/ink_stroke.dart';
import 'package:projeto_leitor/features/annotations/domain/text_line_index.dart';
import 'package:projeto_leitor/features/annotations/presentation/annotation_canvas_layer.dart';
import 'package:projeto_leitor/features/bookshelf/domain/library_filter_state.dart';
import 'package:projeto_leitor/features/reader/application/reader_controller.dart';
import 'package:projeto_leitor/features/reader/domain/page_turn_mode.dart';
import 'package:projeto_leitor/features/reader/presentation/widgets/reader_guide_overlay.dart';
import 'package:projeto_leitor/features/reader/presentation/widgets/reader_overlays_stack.dart';
import 'package:projeto_leitor/features/settings/domain/app_settings.dart';

class _CountingDummyPdfPage extends StatelessWidget {
  const _CountingDummyPdfPage({required this.onBuild});

  final VoidCallback onBuild;

  @override
  Widget build(BuildContext context) {
    onBuild();
    return const ColoredBox(color: Colors.white);
  }
}

void main() {
  late AppDatabase db;

  setUp(() async {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    final now = DateTime.now().millisecondsSinceEpoch;
    await db.booksDao.insertImportedBook(
      book: BooksCompanion.insert(
        id: 'book-reader-test',
        title: 'Livro Teste Refatoração',
        fileHash: 'hash-reader-test',
        spineColorHex: '#7F3F2B',
        pageCount: const Value(120),
        addedAt: now,
        updatedAt: now,
      ),
    );
  });

  tearDown(() async {
    await db.close();
  });

  group('ReaderController', () {
    test('resolves single/double page layouts cleanly', () async {
      final controller = ReaderController(
        bookId: 'book-reader-test',
        initialPage: 1,
        initialTotalPages: 120,
        booksDao: db.booksDao,
        annotationsDao: db.annotationsDao,
        bookmarksDao: db.bookmarksDao,
      );
      addTearDown(() async {
        controller.dispose();
        await Future<void>.delayed(const Duration(milliseconds: 25));
      });

      expect(
        controller.resolveDoublePage(
          const BoxConstraints(maxWidth: 400, maxHeight: 800),
        ),
        isFalse,
      );
      expect(
        controller.resolveDoublePage(
          const BoxConstraints(maxWidth: 1024, maxHeight: 700),
        ),
        isTrue,
      );

      controller.toggleDoublePage(true);
      expect(
        controller.resolveDoublePage(
          const BoxConstraints(maxWidth: 1024, maxHeight: 700),
        ),
        isFalse,
      );
    });

    test(
      'persists page progress and ink annotations without notifying layout listeners on S Pen draw events',
      () async {
        final controller = ReaderController(
          bookId: 'book-reader-test',
          initialPage: 5,
          initialTotalPages: 120,
          booksDao: db.booksDao,
          annotationsDao: db.annotationsDao,
          bookmarksDao: db.bookmarksDao,
          progressDebounceDuration: const Duration(milliseconds: 20),
        );

        var controllerNotifications = 0;
        var colorNotifications = 0;
        var doublePageNotifications = 0;
        controller.addListener(() => controllerNotifications++);
        controller.colorProfileNotifier.addListener(() => colorNotifications++);
        controller.doublePageOverrideNotifier
            .addListener(() => doublePageNotifications++);

        // Switching into hybridPen while stylusOnlyMode is true updates
        // isNavigateMode without blocking finger page swipes.
        expect(controller.isNavigateMode.value, isTrue);
        controller.selectTool(AnnotationToolMode.hybridPen);
        expect(controller.isNavigateMode.value, isFalse);
        expect(controller.blockPageSwipe.value, isFalse);

        // High-frequency drawing/zoom/tool updates must NOT rebuild the PDF layout.
        controller.setActiveDrawing(true);
        controller.selectInkColor('#9B2C2C');
        controller.cycleStrokeWidth();
        controller.updateZoom(2.0);
        controller.setActiveDrawing(false);

        expect(controllerNotifications, equals(0));
        expect(colorNotifications, equals(0));
        expect(doublePageNotifications, equals(0));
        expect(controller.toolState.value.inkColorHex, equals('#9B2C2C'));
        expect(controller.toolState.value.strokeWidth, closeTo(4.2, 1e-6));
        expect(controller.isZoomed.value, isTrue);

        // Changing page & toggling overlay trigger main controller notifications
        // without notifying colorProfileNotifier or doublePageOverrideNotifier.
        expect(controller.showOverlay, isFalse);
        controller.setCurrentPage(18);
        controller.toggleOverlay();
        expect(controller.showOverlay, isTrue);
        expect(controllerNotifications, equals(2));
        expect(colorNotifications, equals(0));
        expect(doublePageNotifications, equals(0));
        await Future<void>.delayed(const Duration(milliseconds: 60));

        // Explicit color profile change notifies colorProfileNotifier cleanly.
        controller.setColorProfile(ReadingColorProfile.sepia);
        expect(colorNotifications, equals(1));

        // PageTurnMode switching updates pageTurnModeNotifier & controller listeners.
        var pageTurnNotifications = 0;
        controller.pageTurnModeNotifier
            .addListener(() => pageTurnNotifications++);
        controller.setPageTurnMode(PageTurnMode.slideVertical);
        expect(controller.pageTurnMode, equals(PageTurnMode.slideVertical));
        expect(pageTurnNotifications, equals(1));
        expect(controllerNotifications, equals(4));

        final progress = await (db.select(db.readingProgresses)
              ..where((t) => t.bookId.equals('book-reader-test')))
            .getSingle();
        expect(progress.currentPage, equals(18));

        // Commit ink stroke & undo via controller.
        const stroke = InkStroke(
          colorHex: '#9B2C2C',
          baseWidth: 4.2,
          points: [
            InkPoint(offset: Offset(0.1, 0.2), pressure: 0.6, timestamp: 1),
            InkPoint(offset: Offset(0.3, 0.4), pressure: 0.8, timestamp: 12),
          ],
        );
        await controller.commitInkStroke(18, stroke);
        var activePageAnnotations =
            await db.annotationsDao.watchPageAnnotations('book-reader-test', 18).first;
        expect(activePageAnnotations, hasLength(1));

        await controller.undoLastAnnotation();
        activePageAnnotations =
            await db.annotationsDao.watchPageAnnotations('book-reader-test', 18).first;
        expect(activePageAnnotations, isEmpty);

        controller.dispose();
        await Future<void>.delayed(const Duration(milliseconds: 20));
      },
    );
  });

  group('ReaderOverlaysStack isolation', () {
    testWidgets(
      'S Pen state changes do not rebuild sibling PDF page widget',
      (tester) async {
        final controller = ReaderController(
          bookId: 'book-reader-test',
          initialPage: 1,
          initialTotalPages: 120,
          booksDao: db.booksDao,
          annotationsDao: db.annotationsDao,
          bookmarksDao: db.bookmarksDao,
        );

        var pdfPageBuilds = 0;
        final emptyIndex = Future.value(TextLineIndex(fragments: const []));

        await tester.runAsync(() async {
          await controller.commitInkStroke(
            1,
            const InkStroke(
              colorHex: '#1E293B',
              baseWidth: 2.6,
              points: [
                InkPoint(offset: Offset(0.1, 0.1), pressure: 0.5, timestamp: 1),
                InkPoint(offset: Offset(0.2, 0.2), pressure: 0.7, timestamp: 5),
              ],
            ),
          );
        });

        await tester.pumpWidget(
          ProviderScope(
            child: MaterialApp(
              home: Scaffold(
                body: SizedBox(
                  width: 300,
                  height: 400,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      RepaintBoundary(
                        child: _CountingDummyPdfPage(
                          onBuild: () => pdfPageBuilds++,
                        ),
                      ),
                      ReaderOverlaysStack(
                        bookId: 'book-reader-test',
                        pageNumber: 1,
                        pageWidthPt: 600,
                        pageHeightPt: 800,
                        annotationsDao: db.annotationsDao,
                        lineIndexFuture: emptyIndex,
                        controller: controller,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pump();
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 25)),
        );
        await tester.pump();
        expect(pdfPageBuilds, equals(1));
        expect(
          tester
              .widget<AnnotationCanvasLayer>(
                find.byType(AnnotationCanvasLayer),
              )
              .committedAnnotations,
          hasLength(1),
        );

        // Mutate S Pen state repeatedly; committedAnnotations must remain cached
        // without stream recreation/flicker, and pdfPageBuilds stays at 1.
        controller.selectTool(AnnotationToolMode.hybridPen);
        controller.setActiveDrawing(true);
        controller.selectInkColor('#1D4ED8');
        controller.cycleStrokeWidth();
        controller.updateZoom(1.8);
        controller.setActiveDrawing(false);
        await tester.pump();

        expect(pdfPageBuilds, equals(1));
        expect(
          tester
              .widget<AnnotationCanvasLayer>(
                find.byType(AnnotationCanvasLayer),
              )
              .committedAnnotations,
          hasLength(1),
        );
        expect(find.byType(RepaintBoundary), findsWidgets);

        controller.dispose();
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump(const Duration(milliseconds: 20));
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 25)),
        );
      },
    );
  });

  group('LibraryFilterState', () {
    test('updates date presets, author, status, and resets cleanly', () {
      final now = DateTime(2026, 6, 15, 12);
      const initial = LibraryFilterState();
      expect(initial.hasActiveFilter, isFalse);

      final withAuthor = initial.withAuthor('Machado de Assis');
      expect(withAuthor.hasActiveFilter, isTrue);
      expect(withAuthor.filter.author, equals('Machado de Assis'));

      final withDate = withAuthor.withDatePreset(
        DateFilterPreset.last7Days,
        now: now,
      );
      expect(withDate.datePreset, equals(DateFilterPreset.last7Days));
      expect(withDate.filter.addedAfter, equals(now.subtract(const Duration(days: 7))));
      expect(withDate.filter.author, equals('Machado de Assis'));

      final withStatus = withDate.withStatus(ReadingStatus.inProgress);
      expect(withStatus.filter.status, equals(ReadingStatus.inProgress));

      final reset = withStatus.reset();
      expect(reset, equals(const LibraryFilterState()));
      expect(reset.hasActiveFilter, isFalse);
    });
  });

  group('NetworkReachabilityProbe', () {
    test('caches reachability within TTL and returns false on lookup errors',
        () async {
      var now = DateTime(2026, 6, 15, 12);
      var lookupCount = 0;
      var shouldThrow = false;

      final probe = NetworkReachabilityProbe(
        clock: () => now,
        cacheTtl: const Duration(seconds: 20),
        lookup: (_) async {
          lookupCount++;
          if (shouldThrow) {
            throw const SocketException('offline');
          }
          return [InternetAddress.loopbackIPv4];
        },
      );

      expect(await probe.isOnline(), isTrue);
      expect(lookupCount, equals(1));

      // Within 20s TTL -> cached result, no extra DNS lookup.
      now = now.add(const Duration(seconds: 10));
      expect(await probe.isOnline(), isTrue);
      expect(lookupCount, equals(1));

      // After TTL expires -> performs fresh DNS lookup.
      shouldThrow = true;
      now = now.add(const Duration(seconds: 15));
      expect(await probe.isOnline(), isFalse);
      expect(lookupCount, equals(2));
    });
  });

  group('Fullscreen Default & Reading Guide Policy (#11)', () {
    test('AppSettings shows reading guide on first read and after 14+ days away',
        () {
      final now = DateTime(2026, 12, 9, 12);
      const fresh = AppSettings();
      expect(fresh.shouldShowReaderGuide(now), isTrue);

      final recent = AppSettings(
        readerGuideLastSeenAtMs:
            now.subtract(const Duration(days: 5)).millisecondsSinceEpoch,
        lastReaderOpenedAtMs:
            now.subtract(const Duration(days: 5)).millisecondsSinceEpoch,
      );
      expect(recent.shouldShowReaderGuide(now), isFalse);

      final stale = AppSettings(
        readerGuideLastSeenAtMs:
            now.subtract(const Duration(days: 20)).millisecondsSinceEpoch,
        lastReaderOpenedAtMs:
            now.subtract(const Duration(days: 14)).millisecondsSinceEpoch,
      );
      expect(stale.shouldShowReaderGuide(now), isTrue);
    });

    testWidgets('ReaderGuideOverlay renders gesture cues and dismisses cleanly',
        (tester) async {
      var dismissed = false;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Stack(
              children: [
                ReaderGuideOverlay(onDismiss: () => dismissed = true),
              ],
            ),
          ),
        ),
      );

      expect(find.byKey(const ValueKey('reader-guide-overlay')), findsOneWidget);
      expect(find.text('Guia Rápido de Leitura'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('btn-dismiss-reader-guide')));
      await tester.pump();
      expect(dismissed, isTrue);
    });
  });
}
