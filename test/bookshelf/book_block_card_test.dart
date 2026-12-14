import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:projeto_leitor/core/database/app_database.dart';
import 'package:projeto_leitor/core/database/daos/books_dao.dart';
import 'package:projeto_leitor/features/bookshelf/domain/bookshelf_metrics.dart';
import 'package:projeto_leitor/features/bookshelf/presentation/widgets/book_block_card.dart';
import 'package:projeto_leitor/features/bookshelf/presentation/widgets/red_ribbon_bookmark.dart';

void main() {
  testWidgets('expands collapsed spine block to show covers, progress, and bookmark',
      (tester) async {
    const book = Book(
      id: 'b-active',
      title: 'O Nome do Vento',
      author: 'Patrick Rothfuss',
      fileHash: 'hash-active',
      spineColorHex: '#7F3F2B',
      pageCount: 200,
      readingStatus: 'in_progress',
      indexingStatus: 'pending',
      isFavorite: false,
      isToRead: false,
      isDownloaded: true,
      addedAt: 1,
      updatedAt: 1,
    );
    const progress = ReadingProgress(
      bookId: 'b-active',
      currentPage: 80,
      furthestPage: 80,
      zoomScale: 1.0,
      viewportOffsetX: 0.0,
      viewportOffsetY: 0.0,
      totalReadingSeconds: 600,
      lastReadAt: 1,
      updatedAt: 1,
    );

    const group = BookshelfGroup(
      shelf: Shelf(
        id: 's1',
        name: 'Fantasia',
        isAiGenerated: true,
        sortOrder: 0,
        updatedAt: 1,
      ),
      books: [BookWithProgress(book: book, progress: progress)],
    );

    BookWithProgress? tappedBook;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: BookBlockCard(
              group: group,
              onBookTap: (item) => tappedBook = item,
            ),
          ),
        ),
      ),
    );

    // Initially collapsed: spine bookmark visible, progress percentage hidden.
    final collapsedRibbon = tester.widget<RedRibbonBookmark>(
      find.byType(RedRibbonBookmark),
    );
    expect(collapsedRibbon.isSpineView, isTrue);
    expect(find.byType(LinearProgressIndicator), findsNothing);

    // Tap Expandir to reveal front covers and progress bar.
    await tester.tap(find.text('Expandir'));
    await tester.pumpAndSettle();

    final expandedRibbon = tester.widget<RedRibbonBookmark>(
      find.byType(RedRibbonBookmark),
    );
    expect(expandedRibbon.isSpineView, isFalse);
    expect(find.byType(LinearProgressIndicator), findsOneWidget);
    expect(find.text('40% • p.80'), findsOneWidget);

    // Tap the cover tile opens the book.
    await tester.tap(find.text('40% • p.80'));
    await tester.pump();
    expect(tappedBook?.book.id, equals('b-active'));
  });

  testWidgets('precaches valid cover image without crashing on missing path',
      (tester) async {
    const book = Book(
      id: 'b-missing-cover',
      title: 'Livro Sem Capa em Disco',
      fileHash: 'hash-missing',
      coverImagePath: 'C:/nonexistent_path/cover.png',
      spineColorHex: '#324A6D',
      pageCount: 120,
      readingStatus: 'unread',
      indexingStatus: 'pending',
      isFavorite: false,
      isToRead: false,
      isDownloaded: true,
      addedAt: 1,
      updatedAt: 1,
    );

    const group = BookshelfGroup(
      shelf: Shelf(
        id: 's1',
        name: 'Técnicos',
        isAiGenerated: false,
        sortOrder: 0,
        updatedAt: 1,
      ),
      books: [BookWithProgress(book: book, progress: null)],
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: BookBlockCard(
              group: group,
              initiallyExpanded: true,
              onBookTap: (_) {},
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Livro Sem Capa em Disco'), findsOneWidget);
    expect(find.text('Não lido'), findsOneWidget);
  });

  testWidgets('keeps badges clear of the title on covers without an image',
      (tester) async {
    const book = Book(
      id: 'b-badges',
      title: 'Triste Fim de Policarpo Quaresma e Outras Histórias Reunidas',
      author: 'Lima Barreto',
      fileHash: 'hash-badges',
      spineColorHex: '#324A6D',
      pageCount: 120,
      readingStatus: 'unread',
      indexingStatus: 'pending',
      isFavorite: true,
      isToRead: false,
      isDownloaded: false,
      addedAt: 1,
      updatedAt: 1,
    );

    await tester.pumpWidget(
      MaterialApp(
        // Large system text must not overflow the cover either.
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: const TextScaler.linear(1.6)),
          child: child!,
        ),
        home: Scaffold(
          body: SingleChildScrollView(
            child: BookBlockCard(
              group: const BookshelfGroup(
                shelf: Shelf(
                  id: 's1',
                  name: 'Romance',
                  isAiGenerated: false,
                  sortOrder: 0,
                  updatedAt: 1,
                ),
                books: [BookWithProgress(book: book, progress: null)],
              ),
              initiallyExpanded: true,
              onBookTap: (_) {},
            ),
          ),
        ),
      ),
    );

    // The title shows on the cover first, then in the caption below it.
    final title = tester.getRect(find.text(book.title).first);
    for (final icon in [Icons.star_rounded, Icons.cloud_outlined]) {
      expect(tester.getRect(find.byIcon(icon)).overlaps(title), isFalse);
    }
  });

  group('shelf zoom dialog', () {
    final dialog = find.byKey(const ValueKey('shelf-zoom-dialog'));

    BookshelfGroup buildGroup(int count) => BookshelfGroup(
          shelf: const Shelf(
            id: 's1',
            name: 'Fantasia',
            isAiGenerated: false,
            sortOrder: 0,
            updatedAt: 1,
          ),
          books: [
            for (var i = 0; i < count; i++)
              BookWithProgress(
                book: Book(
                  id: 'b$i',
                  title: 'Livro $i',
                  fileHash: 'hash-$i',
                  spineColorHex: '#324A6D',
                  pageCount: 120,
                  readingStatus: 'unread',
                  indexingStatus: 'pending',
                  isFavorite: false,
                  isToRead: false,
                  isDownloaded: true,
                  addedAt: 1,
                  updatedAt: 1,
                ),
                progress: null,
              ),
          ],
        );

    Future<void> openZoom(
      WidgetTester tester, {
      required int count,
      ValueChanged<BookWithProgress>? onBookTap,
      ValueChanged<BookWithProgress>? onBookActions,
    }) async {
      tester.view.devicePixelRatio = 1.0;
      tester.view.physicalSize = const Size(360, 740);
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: BookBlockCard(
                group: buildGroup(count),
                onBookTap: onBookTap ?? (_) {},
                onBookActions: onBookActions,
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Livro 0'));
      await tester.pumpAndSettle();
      expect(dialog, findsOneWidget);
    }

    testWidgets('tapping spines enlarges the shelf and close returns to it',
        (tester) async {
      await openZoom(tester, count: 3);

      expect(find.text('3 livros'), findsOneWidget);
      final tile = find.descendant(
        of: dialog,
        matching: find.byType(LinearProgressIndicator),
      );
      expect(tile, findsNWidgets(3));
      expect(tester.getSize(tile.first).width, greaterThan(118));

      await tester.tap(find.byKey(const ValueKey('shelf-zoom-close')));
      await tester.pumpAndSettle();
      expect(dialog, findsNothing);
      expect(find.text('Expandir'), findsOneWidget);
    });

    testWidgets('closes before opening the tapped book', (tester) async {
      BookWithProgress? tapped;
      await openZoom(tester, count: 2, onBookTap: (item) => tapped = item);

      await tester.tap(
        find.descendant(of: dialog, matching: find.text('Não lido')).last,
      );
      await tester.pumpAndSettle();
      expect(tapped?.book.id, equals('b1'));
      expect(dialog, findsNothing);
    });

    testWidgets('closes before opening the book actions', (tester) async {
      BookWithProgress? acted;
      await openZoom(tester, count: 1, onBookActions: (item) => acted = item);

      await tester.tap(find.byKey(const ValueKey('book-actions-b0')));
      await tester.pumpAndSettle();
      expect(acted?.book.id, equals('b0'));
      expect(dialog, findsNothing);
    });

    testWidgets('builds large shelves lazily and scrolls to the last book',
        (tester) async {
      await openZoom(tester, count: 100, onBookActions: (_) {});

      final lastBook = find.byKey(const ValueKey('book-actions-b99'));
      expect(lastBook, findsNothing);

      await tester.scrollUntilVisible(
        lastBook,
        600,
        scrollable: find
            .descendant(of: dialog, matching: find.byType(Scrollable))
            .first,
      );
      expect(lastBook, findsOneWidget);
    });
  });
}
