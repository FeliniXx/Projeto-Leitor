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
}
