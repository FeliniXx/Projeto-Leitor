import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/database/app_database.dart';
import '../../core/database/daos/annotations_dao.dart';
import '../../core/database/daos/books_dao.dart';
import '../../features/reader/application/reader_controller.dart';
import '../../features/reader/domain/reader_pane_state.dart';
import '../../features/reader/domain/toc_cache_store.dart';
import 'database_providers.dart';
import 'settings_providers.dart';

final tocCacheStoreProvider = Provider<TocCacheStore>((ref) {
  return FileTocCacheStore();
});

/// Isolated per-pane & per-book [ReaderController] so two PDFs opened side by
/// side (or the same PDF opened across two scenes/panes) maintain independent
/// page index, zoom, color profile, and S Pen tools.
final readerControllerProvider = Provider.autoDispose
    .family<ReaderController, ReaderPaneKey>((ref, key) {
  final settings = ref.read(appSettingsProvider);
  final controller = ReaderController(
    bookId: key.bookId,
    initialPage: key.initialPage,
    initialTotalPages: key.initialTotalPages,
    initialTtsLanguage: key.initialTtsLanguage,
    initialTtsPage: key.initialTtsPage,
    initialTtsSegmentIndex: key.initialTtsSegmentIndex,
    initialStylusOnlyMode: settings.stylusOnlyAnnotation,
    initialPageTurnMode: settings.pageTurnMode,
    booksDao: ref.watch(booksDaoProvider),
    annotationsDao: ref.watch(annotationsDaoProvider),
    bookmarksDao: ref.watch(bookmarksDaoProvider),
  );
  final lifecycle = AppLifecycleListener(
    onStateChange: (state) => controller.setAppVisible(
      state == AppLifecycleState.resumed ||
          state == AppLifecycleState.inactive,
    ),
  );
  ref.onDispose(lifecycle.dispose);
  ref.onDispose(controller.dispose);
  return controller;
});

/// Live bookmarks of one book, ordered by page.
final bookBookmarksProvider =
    StreamProvider.autoDispose.family<List<Bookmark>, String>((ref, bookId) {
  return ref.watch(bookmarksDaoProvider).watchBookBookmarks(bookId);
});

/// Live text highlights of one book, ordered by page.
final bookHighlightsProvider =
    StreamProvider.autoDispose.family<List<Annotation>, String>((ref, bookId) {
  return ref.watch(annotationsDaoProvider).watchBookHighlights(bookId);
});

/// Live sticky notes of one book, ordered by page.
final bookStickyNotesProvider =
    StreamProvider.autoDispose.family<List<StickyNote>, String>((ref, bookId) {
  return ref.watch(annotationsDaoProvider).watchBookStickyNotes(bookId);
});

/// Pages of one book that have handwriting.
final bookInkPagesProvider = StreamProvider.autoDispose
    .family<List<InkPageSummary>, String>((ref, bookId) {
  return ref.watch(annotationsDaoProvider).watchBookInkPages(bookId);
});

/// Tracks active book IDs currently open in single or multi-document reader
/// panes using reference counts so LRU cache eviction never touches an open book.
class OpenReaderBooksNotifier extends Notifier<Set<String>> {
  final Map<String, int> _refCounts = {};

  @override
  Set<String> build() => const <String>{};

  void register(String bookId) {
    _refCounts[bookId] = (_refCounts[bookId] ?? 0) + 1;
    state = Set<String>.unmodifiable(_refCounts.keys);
  }

  void unregister(String bookId) {
    final current = _refCounts[bookId];
    if (current == null) return;
    if (current <= 1) {
      _refCounts.remove(bookId);
    } else {
      _refCounts[bookId] = current - 1;
    }
    state = Set<String>.unmodifiable(_refCounts.keys);
  }

  void setAll(Set<String> bookIds) {
    _refCounts
      ..clear()
      ..addEntries(bookIds.map((id) => MapEntry(id, 1)));
    state = Set<String>.unmodifiable(bookIds);
  }
}

final openReaderBooksProvider =
    NotifierProvider<OpenReaderBooksNotifier, Set<String>>(
  OpenReaderBooksNotifier.new,
);

/// Manages side-by-side split-screen reading sessions on tablets and iPadOS.
class SplitReaderSessionNotifier extends Notifier<SplitReaderSessionState?> {
  @override
  SplitReaderSessionState? build() => null;

  void openPrimary(BookWithProgress book) {
    final current = state;
    if (current == null) {
      state = SplitReaderSessionState(primaryBook: book);
    } else {
      state = current.copyWith(primaryBook: book, activePaneId: 'primary');
    }
  }

  void openSecondary(BookWithProgress book) {
    final current = state;
    if (current == null) {
      state = SplitReaderSessionState(
        primaryBook: book,
        activePaneId: 'primary',
      );
      return;
    }
    state = current.copyWith(
      secondaryBook: book,
      activePaneId: 'secondary',
    );
  }

  void closeSecondary() {
    final current = state;
    if (current == null) return;
    state = current.copyWith(
      clearSecondaryBook: true,
      activePaneId: 'primary',
    );
  }

  void swapPanes() {
    final current = state;
    if (current == null || current.secondaryBook == null) return;
    state = SplitReaderSessionState(
      primaryBook: current.secondaryBook!,
      secondaryBook: current.primaryBook,
      splitRatio: 1.0 - current.splitRatio,
      activePaneId: current.activePaneId == 'primary' ? 'secondary' : 'primary',
    );
  }

  void setSplitRatio(double ratio) {
    final current = state;
    if (current == null) return;
    state = current.copyWith(splitRatio: ratio);
  }

  void setActivePane(String paneId) {
    final current = state;
    if (current == null) return;
    state = current.copyWith(activePaneId: paneId);
  }

  void closeAll() {
    state = null;
  }
}

final splitReaderSessionProvider =
    NotifierProvider<SplitReaderSessionNotifier, SplitReaderSessionState?>(
  SplitReaderSessionNotifier.new,
);
