import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:projeto_leitor/core/database/app_database.dart';
import 'package:projeto_leitor/core/database/daos/books_dao.dart';
import 'package:projeto_leitor/features/bookshelf/domain/bookshelf_metrics.dart';

void main() {
  test('computes bounded spine thickness and contrasting text color', () {
    expect(BookshelfMetrics.spineThicknessForPages(0), equals(30.0));
    expect(BookshelfMetrics.spineThicknessForPages(100), greaterThan(18.0));
    expect(
      BookshelfMetrics.spineThicknessForPages(800),
      greaterThan(BookshelfMetrics.spineThicknessForPages(100) * 2.4),
    );
    expect(BookshelfMetrics.spineThicknessForPages(2000), equals(64.0));

    final darkInk = BookshelfMetrics.contrastingInkFor(const Color(0xFFF5E6C8));
    final lightInk =
        BookshelfMetrics.contrastingInkFor(const Color(0xFF2B1E1A));
    expect(darkInk, equals(const Color(0xFF231B15)));
    expect(lightInk, equals(const Color(0xFFF7F1E6)));
  });

  test('groups books by shelf, skips empty shelves, and preserves unassigned',
      () {
    final shelves = [
      const Shelf(
        id: 's1',
        name: 'Ficção',
        isAiGenerated: true,
        sortOrder: 0,
        updatedAt: 0,
      ),
      const Shelf(
        id: 's2',
        name: 'Vazia',
        isAiGenerated: true,
        sortOrder: 1,
        updatedAt: 0,
      ),
    ];

    const book1 = Book(
      id: 'b1',
      title: 'Duna',
      fileHash: 'h1',
      spineColorHex: '#8C6239',
      pageCount: 680,
      readingStatus: 'in_progress',
      indexingStatus: 'pending',
      isFavorite: false,
      isToRead: false,
      isDownloaded: true,
      addedAt: 1,
      updatedAt: 1,
    );
    const book2 = Book(
      id: 'b2',
      title: 'Sem Prateleira',
      fileHash: 'h2',
      spineColorHex: '#324A6D',
      pageCount: 200,
      readingStatus: 'unread',
      indexingStatus: 'pending',
      isFavorite: false,
      isToRead: false,
      isDownloaded: true,
      addedAt: 2,
      updatedAt: 2,
    );

    final groups = BookshelfMetrics.groupBooksByShelf(
      shelves: shelves,
      links: const [BookShelf(bookId: 'b1', shelfId: 's1', confidence: 0.9)],
      books: const [
        BookWithProgress(book: book1, progress: null),
        BookWithProgress(book: book2, progress: null),
      ],
    );

    expect(groups, hasLength(2));
    expect(groups[0].shelf.name, equals('Ficção'));
    expect(groups[0].books.single.book.id, equals('b1'));
    expect(groups[1].books.single.book.id, equals('b2'));
  });

  test(
      'deduplicates multi-shelf books by confidence, excludes in_progress when requested, and honors focusedShelfId',
      () {
    final shelves = [
      const Shelf(
        id: 's_tech',
        name: 'Tecnologia',
        isAiGenerated: true,
        sortOrder: 0,
        updatedAt: 0,
      ),
      const Shelf(
        id: 's_hist',
        name: 'História',
        isAiGenerated: true,
        sortOrder: 1,
        updatedAt: 0,
      ),
    ];

    const readingBook = Book(
      id: 'b_reading',
      title: 'Livro Ativo',
      fileHash: 'h_r',
      spineColorHex: '#8C3B2B',
      pageCount: 150,
      readingStatus: 'in_progress',
      indexingStatus: 'completed',
      isFavorite: false,
      isToRead: false,
      isDownloaded: true,
      addedAt: 1,
      updatedAt: 1,
    );
    const shelfBook = Book(
      id: 'b_multi',
      title: 'Chapéu do Mago',
      fileHash: 'h_m',
      spineColorHex: '#2C4364',
      pageCount: 280,
      readingStatus: 'unread',
      indexingStatus: 'completed',
      isFavorite: false,
      isToRead: false,
      isDownloaded: true,
      addedAt: 2,
      updatedAt: 2,
    );

    const links = [
      BookShelf(bookId: 'b_reading', shelfId: 's_tech', confidence: 0.9),
      BookShelf(bookId: 'b_reading', shelfId: 's_hist', confidence: 0.7),
      BookShelf(bookId: 'b_multi', shelfId: 's_tech', confidence: 0.65),
      BookShelf(bookId: 'b_multi', shelfId: 's_hist', confidence: 0.92),
    ];
    const allBooks = [
      BookWithProgress(book: readingBook, progress: null),
      BookWithProgress(book: shelfBook, progress: null),
    ];

    // Default home view: excludes in_progress books, shows shelfBook once on primary shelf (História).
    final homeGroups = BookshelfMetrics.groupBooksByShelf(
      shelves: shelves,
      links: links,
      books: allBooks,
      excludeInProgress: true,
    );
    expect(homeGroups, hasLength(1));
    expect(homeGroups.single.shelf.id, equals('s_hist'));
    expect(homeGroups.single.books.single.book.id, equals('b_multi'));

    // Filtered by secondary theme (s_tech): surfaces books linked to that theme.
    final filteredGroups = BookshelfMetrics.groupBooksByShelf(
      shelves: shelves,
      links: links,
      books: const [BookWithProgress(book: shelfBook, progress: null)],
      focusedShelfId: 's_tech',
    );
    expect(filteredGroups, hasLength(1));
    expect(filteredGroups.single.shelf.id, equals('s_tech'));
    expect(filteredGroups.single.books.single.book.id, equals('b_multi'));
  });

  test('formats reading time compactly', () {
    expect(BookshelfMetrics.formatReadingTime(59), isNull);
    expect(BookshelfMetrics.formatReadingTime(25 * 60 + 30), '25 min');
    expect(BookshelfMetrics.formatReadingTime(4 * 3600), '4 h');
    expect(
        BookshelfMetrics.formatReadingTime(4 * 3600 + 20 * 60), '4 h 20 min');
  });
}
