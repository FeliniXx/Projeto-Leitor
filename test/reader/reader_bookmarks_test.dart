import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:projeto_leitor/app/di/core_providers.dart';
import 'package:projeto_leitor/core/database/app_database.dart';
import 'package:projeto_leitor/features/focus_mode/domain/focus_session_controller.dart';
import 'package:projeto_leitor/features/reader/application/reader_controller.dart';
import 'package:projeto_leitor/features/reader/domain/chapter_progress_calculator.dart';
import 'package:projeto_leitor/features/reader/presentation/widgets/reader_chrome.dart';
import 'package:projeto_leitor/features/reader/presentation/widgets/reader_navigation_sheet.dart';

const _bookId = 'book-marks';

void main() {
  late AppDatabase db;

  setUp(() async {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    await db.booksDao.insertImportedBook(
      book: BooksCompanion.insert(
        id: _bookId,
        title: 'Livro com Marcadores',
        fileHash: 'hash-marks',
        spineColorHex: '#7F3F2B',
        pageCount: const Value(40),
        addedAt: 1,
        updatedAt: 1,
      ),
    );
  });

  ReaderController buildController({int page = 10, bool overlay = false}) {
    return ReaderController(
      bookId: _bookId,
      initialPage: page,
      initialTotalPages: 40,
      initialShowOverlay: overlay,
      booksDao: db.booksDao,
      annotationsDao: db.annotationsDao,
      bookmarksDao: db.bookmarksDao,
    );
  }

  group('ReaderController.toggleBookmark', () {
    late ReaderController controller;

    setUp(() => controller = buildController());

    tearDown(() async {
      controller.dispose();
      await Future<void>.delayed(const Duration(milliseconds: 25));
      await db.close();
    });

    Future<List<Bookmark>> saved() => db.bookmarksDao.getBookBookmarks(_bookId);

    test('names the bookmark after the chapter, or the page without a TOC',
        () async {
      await controller.toggleBookmark(isDoublePage: false);
      controller
        ..setOutline(const [
          ChapterOutlineEntry(title: 'O Mago', startPage: 12),
        ])
        ..setCurrentPage(15, scheduleSave: false);
      await controller.toggleBookmark(isDoublePage: false);

      expect((await saved()).map((b) => (b.pageNumber, b.label)), [
        (10, 'Página 10'),
        (15, 'O Mago'),
      ]);
    });

    test('a second toggle removes it and restore brings the note back',
        () async {
      await controller.toggleBookmark(isDoublePage: false);
      final created = (await saved()).single;
      await db.bookmarksDao
          .renameBookmark(created.id, label: 'Trecho', note: 'Reler');

      final removed = await controller.toggleBookmark(isDoublePage: false);
      expect(removed.single.id, created.id);
      expect(await saved(), isEmpty);

      await db.bookmarksDao.restoreBookmark(created.id);
      final restored = (await saved()).single;
      expect((restored.label, restored.note), ('Trecho', 'Reler'));

      final queued = await (db.select(db.syncQueueEntries)
            ..where((t) => t.entityType.equals('bookmark')))
          .get();
      expect(queued.single.operation, 'upsert');
    });

    test('covers both pages of an open spread', () async {
      await controller.toggleBookmark(isDoublePage: false);
      controller.setCurrentPage(9, scheduleSave: false);

      expect(controller.visiblePages(isDoublePage: true), [9, 10]);
      expect(controller.visiblePages(isDoublePage: false), [9]);
      await controller.toggleBookmark(isDoublePage: true);
      expect(await saved(), isEmpty);
    });

    test('reading time pauses while the app is in the background', () async {
      Future<int> seconds() async =>
          (await db.select(db.readingProgresses).getSingle())
              .totalReadingSeconds;

      controller.setAppVisible(false);
      await Future<void>.delayed(const Duration(milliseconds: 1100));
      await controller.flushProgress();
      expect(await seconds(), 0);

      controller.setAppVisible(true);
      await Future<void>.delayed(const Duration(milliseconds: 1100));
      await controller.flushProgress();
      expect(await seconds(), greaterThanOrEqualTo(1));
    });

    test('ignores a double tap while the first toggle is being saved',
        () async {
      await Future.wait([
        controller.toggleBookmark(isDoublePage: false),
        controller.toggleBookmark(isDoublePage: false),
      ]);
      expect(await saved(), hasLength(1));
    });
  });

  group('bookmark widgets', () {
    Bookmark bookmark(int page, {String? note}) => Bookmark(
          id: 'm$page',
          bookId: _bookId,
          pageNumber: page,
          label: 'Marca $page',
          note: note,
          createdAt: 1,
          updatedAt: 1,
        );

    Widget host(List<Bookmark> bookmarks, Widget child) => ProviderScope(
          overrides: [
            appDatabaseProvider.overrideWithValue(db),
            bookBookmarksProvider(_bookId)
                .overrideWith((ref) => Stream.value(bookmarks)),
            focusSessionStateProvider.overrideWith(
              (ref) => const Stream<FocusSessionState>.empty(),
            ),
          ],
          child: MaterialApp(home: Scaffold(body: child)),
        );

    testWidgets('chrome shows the ribbon and the toggle for a marked page',
        (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 640);
      addTearDown(tester.view.reset);
      final controller = buildController();

      await tester.pumpWidget(
        host(
          [bookmark(10)],
          ReaderChrome(
            bookTitle: 'Livro',
            controller: controller,
            isDoublePage: false,
            ttsLoader: (_) async => null,
            onJumpToPage: (_) {},
            onStepSpread: (_) {},
            onOpenToc: () {},
            onResetZoom: () {},
            onOpenWordLookup: () {},
          ),
        ),
      );
      await tester.pump();

      final ribbon = find.byKey(const ValueKey('reader-bookmark-ribbon'));
      expect(ribbon, findsOneWidget);

      controller.toggleOverlay();
      await tester.pump();
      expect(ribbon, findsNothing);
      expect(find.byTooltip('Remover marcador'), findsOneWidget);
      // Every action must fit on a narrow phone without overflowing.
      expect(
        tester.getRect(find.byTooltip('Perfil de cor')).right,
        lessThanOrEqualTo(320),
      );

      controller.setCurrentPage(11, scheduleSave: false);
      await tester.pump();
      expect(find.byTooltip('Marcar página'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.runAsync(() async {
        controller.dispose();
        await Future<void>.delayed(const Duration(milliseconds: 25));
        await db.close();
      });
    });

    testWidgets('removing offers undo and the notice goes away by itself',
        (tester) async {
      final controller = buildController(overlay: true);
      await tester.runAsync(
        () => controller.toggleBookmark(isDoublePage: false),
      );
      await tester.pumpWidget(
        host(
          [bookmark(10)],
          ReaderChrome(
            bookTitle: 'Livro',
            controller: controller,
            isDoublePage: false,
            ttsLoader: (_) async => null,
            onJumpToPage: (_) {},
            onStepSpread: (_) {},
            onOpenToc: () {},
            onResetZoom: () {},
          ),
        ),
      );
      await tester.pump();

      await tester.tap(find.byTooltip('Remover marcador'));
      for (var i = 0; i < 5; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)),
        );
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(find.text('Desfazer'), findsOneWidget);

      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      expect(find.text('Desfazer'), findsNothing);

      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 1));
      await tester.runAsync(() async {
        controller.dispose();
        await Future<void>.delayed(const Duration(milliseconds: 25));
        await db.close();
      });
    });

    testWidgets('sheet lists bookmarks and jumps to the chosen page',
        (tester) async {
      int? selected;
      await tester.pumpWidget(
        host(
          [bookmark(10), bookmark(25, note: 'Reler com calma')],
          Builder(
            builder: (context) => TextButton(
              onPressed: () => showModalBottomSheet<void>(
                context: context,
                isScrollControlled: true,
                builder: (_) => ReaderNavigationSheet(
                  bookId: _bookId,
                  toc: const Text('conteúdo do sumário'),
                  onSelectBookmarkPage: (page) => selected = page,
                  onSelectAnnotationPage: (_) {},
                ),
              ),
              child: const Text('abrir'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('abrir'));
      await tester.pumpAndSettle();
      expect(find.text('conteúdo do sumário'), findsOneWidget);

      await tester.tap(find.text('Marcadores'));
      await tester.pumpAndSettle();
      expect(find.text('p. 10'), findsOneWidget);
      expect(find.text('p. 25 · Reler com calma'), findsOneWidget);

      await tester.tap(find.text('Marca 25'));
      await tester.pumpAndSettle();
      expect(selected, 25);
      expect(find.byType(ReaderNavigationSheet), findsNothing);
      await tester.runAsync(db.close);
    });
  });
}
