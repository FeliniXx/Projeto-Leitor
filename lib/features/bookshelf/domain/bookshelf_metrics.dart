import 'package:material_ui/material_ui.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/daos/books_dao.dart';

/// Represents a visual shelf block containing one or more books.
class BookshelfGroup {
  const BookshelfGroup({
    required this.shelf,
    required this.books,
  });

  final Shelf shelf;
  final List<BookWithProgress> books;
}

/// Pure calculations for physical spine proportions, contrast, and grouping.
class BookshelfMetrics {
  const BookshelfMetrics._();

  /// Maps page count to a realistic spine thickness in logical pixels.
  static double spineThicknessForPages(int pageCount) {
    if (pageCount <= 0) return 30.0;
    final scaled = 26.0 + (pageCount / 600.0) * 22.0;
    return scaled.clamp(26.0, 48.0);
  }

  /// Gives adjacent spines slight organic height variation like real volumes.
  static double spineHeightForBook(int index, int pageCount) {
    final base = 166.0 + ((pageCount % 5) * 3.0);
    final jitter = ((index * 7) % 3) * 3.0;
    return (base + jitter).clamp(164.0, 188.0);
  }

  static Color parseHexColor(String hex, {Color fallback = const Color(0xFF7F3F2B)}) {
    final sanitized = hex.replaceFirst('#', '').trim();
    if (sanitized.length != 6) return fallback;
    final parsed = int.tryParse('FF$sanitized', radix: 16);
    return parsed != null ? Color(parsed) : fallback;
  }

  /// Picks light cream or dark espresso ink depending on spine luminance.
  static Color contrastingInkFor(Color background) {
    return background.computeLuminance() > 0.42
        ? const Color(0xFF231B15)
        : const Color(0xFFF7F1E6);
  }

  /// Groups filtered [books] into their corresponding [shelves] while omitting empty blocks.
  static List<BookshelfGroup> groupBooksByShelf({
    required List<Shelf> shelves,
    required List<BookShelf> links,
    required List<BookWithProgress> books,
  }) {
    if (books.isEmpty) return const [];

    final bookMap = <String, BookWithProgress>{
      for (final item in books) item.book.id: item,
    };
    final shelfToBooks = <String, List<BookWithProgress>>{};
    final assignedBookIds = <String>{};

    for (final link in links) {
      final item = bookMap[link.bookId];
      if (item == null) continue;
      shelfToBooks.putIfAbsent(link.shelfId, () => []).add(item);
      assignedBookIds.add(link.bookId);
    }

    final groups = <BookshelfGroup>[];
    for (final shelf in shelves) {
      final items = shelfToBooks[shelf.id];
      if (items != null && items.isNotEmpty) {
        groups.add(BookshelfGroup(shelf: shelf, books: items));
      }
    }

    // Ensure books without a shelf link still appear in a fallback block.
    final unassigned = books
        .where((item) => !assignedBookIds.contains(item.book.id))
        .toList();
    if (unassigned.isNotEmpty) {
      final fallbackShelf = shelves.isNotEmpty
          ? shelves.first
          : const Shelf(
              id: 'shelf_inbox',
              name: 'Biblioteca',
              isAiGenerated: false,
              sortOrder: 0,
              updatedAt: 0,
            );
      groups.add(BookshelfGroup(shelf: fallbackShelf, books: unassigned));
    }

    return groups;
  }
}
