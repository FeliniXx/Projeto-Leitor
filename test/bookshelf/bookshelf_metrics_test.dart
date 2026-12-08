import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:projeto_leitor/core/database/app_database.dart';
import 'package:projeto_leitor/core/database/daos/books_dao.dart';
import 'package:projeto_leitor/features/bookshelf/domain/bookshelf_metrics.dart';

void main() {
  test('computes bounded spine thickness and contrasting text color', () {
    expect(BookshelfMetrics.spineThicknessForPages(0), equals(30.0));
    expect(BookshelfMetrics.spineThicknessForPages(100), greaterThan(26.0));
    expect(BookshelfMetrics.spineThicknessForPages(2000), equals(48.0));

    final darkInk = BookshelfMetrics.contrastingInkFor(const Color(0xFFF5E6C8));
    final lightInk = BookshelfMetrics.contrastingInkFor(const Color(0xFF2B1E1A));
    expect(darkInk, equals(const Color(0xFF231B15)));
    expect(lightInk, equals(const Color(0xFFF7F1E6)));
  });

  test('groups books by shelf, skips empty shelves, and preserves unassigned', () {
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
}
