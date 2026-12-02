import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/database/app_database.dart';
import '../../core/database/daos/annotations_dao.dart';
import '../../core/database/daos/books_dao.dart';
import '../../core/storage/file_vault.dart';
import '../../features/bookshelf/domain/bookshelf_metrics.dart';
import '../../features/bookshelf/presentation/widgets/library_filter_bar.dart';
import '../../features/library_import/application/import_book_service.dart';
import '../../features/library_import/data/pdfium_metadata_extractor.dart';
import '../../features/library_import/domain/pdf_metadata_extractor.dart';

final appDatabaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(db.close);
  return db;
});

final booksDaoProvider = Provider<BooksDao>((ref) {
  return ref.watch(appDatabaseProvider).booksDao;
});

final annotationsDaoProvider = Provider<AnnotationsDao>((ref) {
  return ref.watch(appDatabaseProvider).annotationsDao;
});

final fileVaultProvider = Provider<FileVault>((ref) {
  return FileVault();
});

final pdfMetadataExtractorProvider = Provider<PdfMetadataExtractor>((ref) {
  return const PdfiumMetadataExtractor();
});

final importBookServiceProvider = Provider<ImportBookService>((ref) {
  return ImportBookService(
    booksDao: ref.watch(booksDaoProvider),
    fileVault: ref.watch(fileVaultProvider),
    metadataExtractor: ref.watch(pdfMetadataExtractorProvider),
  );
});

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

  return AsyncValue.data(
    BookshelfMetrics.groupBooksByShelf(
      shelves: shelvesAsync.requireValue,
      links: linksAsync.requireValue,
      books: booksAsync.requireValue,
    ),
  );
});

final distinctAuthorsProvider = StreamProvider<List<String>>((ref) {
  return ref.watch(booksDaoProvider).watchDistinctAuthors();
});
