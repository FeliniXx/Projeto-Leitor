import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/database/app_database.dart';
import '../../core/database/daos/books_dao.dart';
import '../../core/database/tables/tables.dart';
import '../../features/bookshelf/domain/bookshelf_metrics.dart';
import '../../features/bookshelf/domain/library_filter_state.dart';
import 'database_providers.dart';

class BookFilterNotifier extends Notifier<BookFilter> {
  @override
  BookFilter build() => const BookFilter();

  void update(BookFilter next) => state = next;

  void reset() => state = const BookFilter();
}

final bookFilterProvider = NotifierProvider<BookFilterNotifier, BookFilter>(
  BookFilterNotifier.new,
);

class DateFilterPresetNotifier extends Notifier<DateFilterPreset> {
  @override
  DateFilterPreset build() => DateFilterPreset.all;

  void setPreset(DateFilterPreset preset) => state = preset;
}

final dateFilterPresetProvider =
    NotifierProvider<DateFilterPresetNotifier, DateFilterPreset>(
  DateFilterPresetNotifier.new,
);

final filteredBooksProvider = StreamProvider<List<BookWithProgress>>((ref) {
  final dao = ref.watch(booksDaoProvider);
  final filter = ref.watch(bookFilterProvider);
  return dao.watchFilteredBooks(filter);
});

final shelvesProvider = StreamProvider<List<Shelf>>((ref) {
  return ref.watch(booksDaoProvider).watchShelves();
});

final bookShelfLinksProvider = StreamProvider<List<BookShelf>>((ref) {
  return ref.watch(booksDaoProvider).watchBookShelfLinks();
});

final bookshelfGroupsProvider = Provider<AsyncValue<List<BookshelfGroup>>>((ref) {
  final shelvesAsync = ref.watch(shelvesProvider);
  final linksAsync = ref.watch(bookShelfLinksProvider);
  final booksAsync = ref.watch(filteredBooksProvider);
  final filter = ref.watch(bookFilterProvider);

  if (shelvesAsync.hasError) {
    return AsyncValue.error(shelvesAsync.error!, shelvesAsync.stackTrace!);
  }
  if (linksAsync.hasError) {
    return AsyncValue.error(linksAsync.error!, linksAsync.stackTrace!);
  }
  if (booksAsync.hasError) {
    return AsyncValue.error(booksAsync.error!, booksAsync.stackTrace!);
  }
  if (!shelvesAsync.hasValue || !linksAsync.hasValue || !booksAsync.hasValue) {
    return const AsyncValue.loading();
  }

  final excludeInProgress = filter.status != ReadingStatus.inProgress &&
      filter.shelfId == null &&
      (filter.keyword == null || filter.keyword!.trim().isEmpty);

  return AsyncValue.data(
    BookshelfMetrics.groupBooksByShelf(
      shelves: shelvesAsync.requireValue,
      links: linksAsync.requireValue,
      books: booksAsync.requireValue,
      excludeInProgress: excludeInProgress,
      focusedShelfId: filter.shelfId,
    ),
  );
});

final distinctAuthorsProvider = StreamProvider<List<String>>((ref) {
  return ref.watch(booksDaoProvider).watchDistinctAuthors();
});

final distinctSeriesProvider = StreamProvider<List<String>>((ref) {
  return ref.watch(booksDaoProvider).watchDistinctSeries();
});

final distinctTagsProvider = StreamProvider<List<String>>((ref) {
  return ref.watch(booksDaoProvider).watchDistinctTags();
});

final inProgressBooksProvider = StreamProvider<List<BookWithProgress>>((ref) {
  return ref.watch(booksDaoProvider).watchInProgressBooks();
});
