import 'package:material_ui/material_ui.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/daos/books_dao.dart';
import '../../../core/database/tables/tables.dart';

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
    // Thick books must read as thick: about 2.5× from 100 to 800 pages.
    final scaled = 16.0 + pageCount * 0.055;
    return scaled.clamp(18.0, 64.0);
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

  /// Reading time such as "25 min" or "4 h 20 min"; `null` under a minute.
  static String? formatReadingTime(int seconds) {
    final minutes = seconds ~/ 60;
    if (minutes < 1) return null;
    if (minutes < 60) return '$minutes min';
    final hours = minutes ~/ 60;
    final rest = minutes % 60;
    return rest == 0 ? '$hours h' : '$hours h $rest min';
  }

  /// Shelf where [bookId] is displayed, or `null` when it has none.
  static String? primaryShelfId({
    required String bookId,
    required List<Shelf> shelves,
    required List<BookShelf> links,
  }) {
    final shelfOrder = <String, int>{
      for (var i = 0; i < shelves.length; i++) shelves[i].id: i,
    };
    final bookLinks = links
        .where((l) => l.bookId == bookId && shelfOrder.containsKey(l.shelfId))
        .toList();
    return bookLinks.isEmpty ? null : _bestLink(bookLinks, shelfOrder).shelfId;
  }

  static BookShelf _bestLink(
    List<BookShelf> links,
    Map<String, int> shelfOrder,
  ) {
    return links.reduce((best, candidate) {
      final isBetter = candidate.confidence > best.confidence ||
          (candidate.confidence == best.confidence &&
              shelfOrder[candidate.shelfId]! < shelfOrder[best.shelfId]!);
      return isBetter ? candidate : best;
    });
  }

  /// Groups filtered [books] into their single primary shelf while omitting
  /// empty blocks. When [excludeInProgress] is `true`, books actively being
  /// read (`in_progress`) are left strictly for the foreground Mesa de Leitura.
  /// When [focusedShelfId] is set (theme filter), books linked to that shelf
  /// are grouped under it even if another shelf has higher confidence.
  static List<BookshelfGroup> groupBooksByShelf({
    required List<Shelf> shelves,
    required List<BookShelf> links,
    required List<BookWithProgress> books,
    bool excludeInProgress = false,
    String? focusedShelfId,
  }) {
    final eligible = excludeInProgress
        ? books
            .where((item) => item.status != ReadingStatus.inProgress)
            .toList()
        : books;
    if (eligible.isEmpty) return const [];

    final shelfOrder = <String, int>{
      for (var i = 0; i < shelves.length; i++) shelves[i].id: i,
    };
    final linksByBook = <String, List<BookShelf>>{};
    for (final link in links) {
      if (shelfOrder.containsKey(link.shelfId)) {
        linksByBook.putIfAbsent(link.bookId, () => []).add(link);
      }
    }

    final shelfToBooks = <String, List<BookWithProgress>>{};
    final assignedBookIds = <String>{};

    for (final item in eligible) {
      final bookLinks = linksByBook[item.book.id];
      if (bookLinks == null || bookLinks.isEmpty) continue;

      String chosenShelfId;
      if (focusedShelfId != null &&
          bookLinks.any((l) => l.shelfId == focusedShelfId)) {
        chosenShelfId = focusedShelfId;
      } else {
        chosenShelfId = _bestLink(bookLinks, shelfOrder).shelfId;
      }

      shelfToBooks.putIfAbsent(chosenShelfId, () => []).add(item);
      assignedBookIds.add(item.book.id);
    }

    final groups = <BookshelfGroup>[];
    for (final shelf in shelves) {
      final items = shelfToBooks[shelf.id];
      if (items != null && items.isNotEmpty) {
        groups.add(BookshelfGroup(shelf: shelf, books: items));
      }
    }

    // Ensure books without a shelf link still appear in a fallback block.
    final unassigned = eligible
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
