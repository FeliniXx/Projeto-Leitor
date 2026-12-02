import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/database/app_database.dart';
import '../../core/database/daos/annotations_dao.dart';
import '../../core/database/daos/books_dao.dart';
import '../../core/database/daos/curator_dao.dart';
import '../../core/database/daos/search_dao.dart';
import '../../core/storage/file_vault.dart';
import '../../features/ai_indexing/application/auto_shelf_service.dart';
import '../../features/ai_indexing/domain/embedding_provider.dart';
import '../../features/ai_indexing/domain/llm_client.dart';
import '../../features/bookshelf/domain/bookshelf_metrics.dart';
import '../../features/bookshelf/presentation/widgets/library_filter_bar.dart';
import '../../features/curator_search/domain/hybrid_search_engine.dart';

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

final searchDaoProvider = Provider<SearchDao>((ref) {
  return ref.watch(appDatabaseProvider).searchDao;
});

final curatorDaoProvider = Provider<CuratorDao>((ref) {
  return ref.watch(appDatabaseProvider).curatorDao;
});

final fileVaultProvider = Provider<FileVault>((ref) {
  return FileVault();
});

final embeddingProvider = Provider<EmbeddingProvider>((ref) {
  return const LocalSemanticEmbeddingProvider();
});

final llmClientProvider = Provider<LlmClient>((ref) {
  return const OfflineCuratorLlmClient();
});

final autoShelfServiceProvider = Provider<AutoShelfService>((ref) {
  return AutoShelfService(
    curatorDao: ref.watch(curatorDaoProvider),
    searchDao: ref.watch(searchDaoProvider),
    booksDao: ref.watch(booksDaoProvider),
    llmClient: ref.watch(llmClientProvider),
  );
});

final hybridSearchEngineProvider = Provider<HybridSearchEngine>((ref) {
  return HybridSearchEngine(
    searchDao: ref.watch(searchDaoProvider),
    embeddingProvider: ref.watch(embeddingProvider),
  );
});

final curatorProfileProvider = StreamProvider<CuratorProfile?>((ref) {
  return ref.watch(curatorDaoProvider).watchProfile();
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
