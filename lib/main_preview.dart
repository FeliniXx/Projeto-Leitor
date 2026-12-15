/// Browser-only entrypoint that renders the real library UI with sample data.
///
/// Never used by release builds (`lib/main.dart` does not import it). Start it
/// with `dart tool/preview/servidor.dart`.
library;

import 'dart:async';

import 'package:drift/drift.dart' show LazyDatabase, Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'app/di/core_providers.dart';
import 'app/theme/reading_themes.dart';
import 'core/database/app_database.dart';
import 'core/database/daos/annotations_dao.dart';
import 'core/database/daos/bookmarks_dao.dart';
import 'core/database/daos/books_dao.dart';
import 'features/bookshelf/presentation/library_home_view.dart';
import 'features/curator_search/domain/hybrid_search_engine.dart';
import 'features/curator_search/domain/wake_word_engine.dart';
import 'features/reader/application/reader_controller.dart';
import 'features/reader/domain/chapter_progress_calculator.dart';
import 'features/reader/domain/reader_pane_state.dart';
import 'features/reader/presentation/widgets/reader_chrome.dart';
import 'features/reader/presentation/widgets/reader_navigation_sheet.dart';
import 'features/reader/presentation/widgets/toc_bottom_sheet.dart';
import 'features/settings/domain/app_settings.dart';

void main() {
  final params = Uri.base.queryParameters;
  final textScale = double.tryParse(params['texto'] ?? '') ?? 1.0;

  runApp(
    ProviderScope(
      overrides: [
        // Writes fail on purpose: the preview has no database.
        appDatabaseProvider.overrideWith((ref) {
          final db = AppDatabase.forTesting(
            LazyDatabase(
              () => throw UnsupportedError('Sem banco de dados na visualização'),
            ),
          );
          ref.onDispose(db.close);
          return db;
        }),
        booksDaoProvider.overrideWith(
          (ref) => _PreviewBooksDao(ref.watch(appDatabaseProvider)),
        ),
        annotationsDaoProvider.overrideWith(
          (ref) => _PreviewAnnotationsDao(ref.watch(appDatabaseProvider)),
        ),
        bookmarksDaoProvider.overrideWith(
          (ref) => _PreviewBookmarksDao(ref.watch(appDatabaseProvider)),
        ),
        focusSessionStateProvider.overrideWith((ref) => const Stream.empty()),
        appSettingsStoreProvider.overrideWithValue(
          InMemoryAppSettingsStore(
            AppSettings(enableEntranceAnimation: params['entrada'] == '1'),
          ),
        ),
        speechFrameSourceProvider.overrideWithValue(_SilentSpeechSource()),
        curatorProfileProvider.overrideWith((ref) => Stream.value(null)),
        shelvesProvider.overrideWith((ref) => _live(() => [..._shelves])),
        bookShelfLinksProvider.overrideWith((ref) => _live(() => [..._links])),
        filteredBooksProvider.overrideWith((ref) {
          final filter = ref.watch(bookFilterProvider);
          return _live(
            () => _books.where((item) => _matches(item, filter)).toList(),
          );
        }),
        inProgressBooksProvider.overrideWith(
          (ref) => _live(
            () => _books
                .where((item) => item.book.readingStatus == 'in_progress')
                .toList(),
          ),
        ),
        distinctAuthorsProvider.overrideWith(
          (ref) => Stream.value(
            {for (final item in _books) item.book.author!}.toList()..sort(),
          ),
        ),
        distinctSeriesProvider.overrideWith(
          (ref) => Stream.value(const <String>[]),
        ),
        distinctTagsProvider.overrideWith(
          (ref) => Stream.value(const <String>[]),
        ),
      ],
      child: _PreviewApp(textScale: textScale),
    ),
  );
}

class _PreviewApp extends StatelessWidget {
  const _PreviewApp({required this.textScale});

  /// Space taken by the status and gesture bars drawn by `celular.html`.
  static const _systemBars = EdgeInsets.only(top: 32, bottom: 20);

  final double textScale;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Leitor Inteligente (visualização)',
      debugShowCheckedModeBanner: false,
      // Desktop browsers default to denser controls than a phone.
      theme: AppPalettes.buildShelfTheme().copyWith(
        platform: TargetPlatform.android,
        visualDensity: VisualDensity.standard,
        materialTapTargetSize: MaterialTapTargetSize.padded,
      ),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          padding: _systemBars,
          viewPadding: _systemBars,
          textScaler: TextScaler.linear(textScale),
        ),
        child: child!,
      ),
      home: Builder(
        builder: (context) {
          void notify(String message) {
            ScaffoldMessenger.of(context)
              ..hideCurrentSnackBar()
              ..showSnackBar(SnackBar(content: Text(message)));
          }

          return LibraryHomeView(
            onOpenBook: (item) => unawaited(
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => _PreviewReader(item: item),
                ),
              ),
            ),
            onOpenSemanticSearch: (_) => notify('Abriria a busca semântica'),
            onOpenFocusMode: () => notify('Abriria o Modo Foco'),
            onOpenCloudSync: () => notify('Abriria a sincronização'),
            onOpenCuratorCustomization: () =>
                notify('Abriria a personalização do Curador'),
            onOpenSplitWorkspace: () => notify('Abriria a tela dividida'),
            onImportPdf: () => notify('Abriria o seletor de PDF'),
          );
        },
      ),
    );
  }
}

/// Real reader controls over a drawn page, since PDFium is not available here.
class _PreviewReader extends ConsumerStatefulWidget {
  const _PreviewReader({required this.item});

  final BookWithProgress item;

  @override
  ConsumerState<_PreviewReader> createState() => _PreviewReaderState();
}

class _PreviewReaderState extends ConsumerState<_PreviewReader> {
  late final _key = ReaderPaneKey(
    paneId: 'preview',
    bookId: widget.item.book.id,
    initialPage: widget.item.progress?.currentPage ?? 1,
    initialTotalPages: widget.item.book.pageCount,
  );
  late final List<ChapterOutlineEntry> _outline = [
    for (var i = 0; i * 24 < widget.item.book.pageCount; i++)
      ChapterOutlineEntry(title: 'Capítulo ${i + 1}', startPage: i * 24 + 1),
  ];

  void _jump(ReaderController controller, int page, [String? source]) {
    if (source != null) {
      controller.recordJump(
        fromPage: controller.currentPage,
        toPage: page,
        source: source,
      );
    }
    controller.setCurrentPage(page);
  }

  @override
  Widget build(BuildContext context) {
    final controller = ref.watch(readerControllerProvider(_key));
    if (controller.outlineEntries.value.isEmpty) {
      controller.outlineEntries.value = _outline;
    }

    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) => Scaffold(
        backgroundColor: AppPalettes.backgroundFor(controller.colorProfile),
        body: Stack(
          fit: StackFit.expand,
          children: [
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: controller.toggleOverlay,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(32, 90, 32, 100),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    for (var i = 0; i < 24; i++)
                      FractionallySizedBox(
                        alignment: Alignment.centerLeft,
                        widthFactor: i % 6 == 5 ? 0.55 : 1,
                        child: const SizedBox(
                          height: 5,
                          child: ColoredBox(color: Color(0x66806F5C)),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            ReaderChrome(
              bookTitle: widget.item.book.title,
              controller: controller,
              isDoublePage: false,
              ttsLoader: (_) async => null,
              onJumpToPage: (page) => _jump(controller, page),
              onStepSpread: (delta) =>
                  _jump(controller, controller.currentPage + delta),
              onPopJumpBack: () {
                final page = controller.popJumpBack();
                if (page != null) _jump(controller, page);
              },
              onOpenWordLookup: () {},
              onResetZoom: () {},
              onOpenToc: () => unawaited(
                showModalBottomSheet<void>(
                  context: context,
                  isScrollControlled: true,
                  builder: (_) => ReaderNavigationSheet(
                    bookId: widget.item.book.id,
                    toc: TocBottomSheet(
                      entries: _outline,
                      onSelectPage: (page) => _jump(controller, page, 'toc'),
                    ),
                    onSelectBookmarkPage: (page) =>
                        _jump(controller, page, 'bookmark'),
                    onSelectAnnotationPage: (page) =>
                        _jump(controller, page, 'annotation'),
                    onSearch: (query) async => [
                      for (final (i, page) in [12, 47, 130].indexed)
                        SearchHit(
                          chunkId: i,
                          bookId: widget.item.book.id,
                          bookTitle: widget.item.book.title,
                          bookAuthor: null,
                          coverImagePath: null,
                          pageNumber: page,
                          chapterTitle: 'Capítulo ${page ~/ 24 + 1}',
                          snippet:
                              'Trecho de exemplo da página $page com a palavra "$query" no meio do texto encontrado.',
                          rrfScore: 1,
                        ),
                    ],
                    onSelectSearchPage: (page) =>
                        _jump(controller, page, 'search'),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PreviewBooksDao extends BooksDao {
  _PreviewBooksDao(super.db);

  @override
  Future<void> updateReadingProgress({
    required String bookId,
    required int currentPage,
    int additionalSeconds = 0,
  }) async {}

  void _updateBook(String bookId, Book Function(Book book) change) {
    final index = _books.indexWhere((item) => item.book.id == bookId);
    final item = _books[index];
    _books[index] = BookWithProgress(
      book: change(item.book),
      progress: item.progress,
    );
    _libraryChanges.add(null);
  }

  @override
  Future<void> setBookCompleted(
    String bookId, {
    required bool completed,
  }) async =>
      _updateBook(
        bookId,
        (book) => book.copyWith(
          readingStatus: completed ? 'completed' : 'in_progress',
        ),
      );

  @override
  Future<void> updateBookOrganization({
    required String bookId,
    String? seriesName,
    bool clearSeries = false,
    int? seriesIndex,
    bool? isFavorite,
    bool? isToRead,
    String? preferredTtsLanguage,
    bool clearPreferredTtsLanguage = false,
  }) async =>
      _updateBook(
        bookId,
        (book) => book.copyWith(isFavorite: isFavorite, isToRead: isToRead),
      );

  @override
  Future<void> renameShelf(String shelfId, String name) async {
    final index = _shelves.indexWhere((shelf) => shelf.id == shelfId);
    _shelves[index] = _shelves[index].copyWith(name: name);
    _libraryChanges.add(null);
  }

  @override
  Future<void> moveBookToShelf(String bookId, String shelfId) async {
    _links
      ..removeWhere((link) => link.bookId == bookId)
      ..add(BookShelf(bookId: bookId, shelfId: shelfId, confidence: 2));
    _shelves.removeWhere(
      (shelf) => !_links.any((link) => link.shelfId == shelf.id),
    );
    _libraryChanges.add(null);
  }

  @override
  Future<void> moveBookToNewShelf(String bookId, String name) async {
    final shelf = Shelf(
      id: 'novo-${_shelves.length}-$name',
      name: name,
      isAiGenerated: false,
      sortOrder: 0,
      updatedAt: 0,
    );
    _shelves.add(shelf);
    await moveBookToShelf(bookId, shelf.id);
  }
}

/// Sample annotations for every book, kept until the page is reloaded.
class _PreviewAnnotationsDao extends AnnotationsDao {
  _PreviewAnnotationsDao(super.db);

  final _changes = StreamController<void>.broadcast();
  final _highlights = [
    for (final (id, page, color, text) in [
      (
        'h1',
        3,
        '#FFE066',
        'Trecho destacado de exemplo, com texto longo o bastante para ocupar mais de uma linha na lista.',
      ),
      ('h2', 41, '#A7F3D0', 'Outro trecho destacado.'),
    ])
      Annotation(
        id: id,
        bookId: '',
        pageNumber: page,
        kind: 'magnetic_highlight',
        colorHex: color,
        strokeWidth: 12,
        opacity: 1,
        geometryJson: '{}',
        boundsMinX: 0,
        boundsMinY: 0,
        boundsMaxX: 0,
        boundsMaxY: 0,
        extractedText: text,
        createdAt: 1,
        updatedAt: 1,
      ),
  ];
  final _notes = [
    for (final (id, page, text) in [
      ('n1', 3, 'Comparar com o capítulo final'),
      ('n2', 58, ''),
    ])
      StickyNote(
        id: id,
        bookId: '',
        pageNumber: page,
        relX: 0.5,
        relY: 0.5,
        colorHex: '#FFF3A8',
        content: text,
        createdAt: 2,
        updatedAt: 2,
      ),
  ];
  final List<InkPageSummary> _ink = [
    (pageNumber: 41, strokeCount: 12, createdAt: 3),
  ];

  Stream<List<T>> _watch<T>(List<T> items) async* {
    yield [...items];
    yield* _changes.stream.map((_) => [...items]);
  }

  @override
  Stream<List<Annotation>> watchBookHighlights(String bookId) =>
      _watch(_highlights);

  @override
  Stream<List<StickyNote>> watchBookStickyNotes(String bookId) =>
      _watch(_notes);

  @override
  Stream<List<InkPageSummary>> watchBookInkPages(String bookId) => _watch(_ink);

  @override
  Future<void> softDeleteAnnotation(String id) async {
    _highlights.removeWhere((h) => h.id == id);
    _changes.add(null);
  }

  @override
  Future<void> softDeleteInkOnPage(String bookId, int pageNumber) async {
    _ink.removeWhere((ink) => ink.pageNumber == pageNumber);
    _changes.add(null);
  }

  @override
  Future<void> softDeleteStickyNote(String id) async {
    _notes.removeWhere((n) => n.id == id);
    _changes.add(null);
  }

  @override
  Future<void> updateStickyNoteContent(String id, String content) async {
    final index = _notes.indexWhere((n) => n.id == id);
    _notes[index] = _notes[index].copyWith(content: content);
    _changes.add(null);
  }
}

/// Keeps bookmarks in memory until the page is reloaded.
class _PreviewBookmarksDao extends BookmarksDao {
  _PreviewBookmarksDao(super.db);

  final _byId = <String, Bookmark>{};
  final _changes = StreamController<void>.broadcast();

  void _put(Bookmark bookmark) {
    _byId[bookmark.id] = bookmark;
    _changes.add(null);
  }

  @override
  Stream<List<Bookmark>> watchBookBookmarks(String bookId) async* {
    yield await getBookBookmarks(bookId);
    yield* _changes.stream.asyncMap((_) => getBookBookmarks(bookId));
  }

  @override
  Future<List<Bookmark>> getBookBookmarks(String bookId) async => [
        for (final b in _byId.values)
          if (b.bookId == bookId && b.deletedAt == null) b,
      ]..sort((a, b) => a.pageNumber.compareTo(b.pageNumber));

  @override
  Future<void> upsertBookmark(BookmarksCompanion companion) async => _put(
        Bookmark(
          id: companion.id.value,
          bookId: companion.bookId.value,
          pageNumber: companion.pageNumber.value,
          label: companion.label.value,
          createdAt: companion.createdAt.value,
          updatedAt: companion.updatedAt.value,
        ),
      );

  @override
  Future<void> renameBookmark(
    String id, {
    required String label,
    String? note,
  }) async =>
      _put(_byId[id]!.copyWith(label: label, note: Value(note)));

  @override
  Future<void> softDeleteBookmark(String id) async =>
      _put(_byId[id]!.copyWith(deletedAt: const Value(1)));

  @override
  Future<void> restoreBookmark(String id) async =>
      _put(_byId[id]!.copyWith(deletedAt: const Value(null)));
}

class _SilentSpeechSource implements OfflineSpeechFrameSource {
  @override
  Stream<String> get transcripts => const Stream.empty();

  @override
  Future<bool> startCapture() async => false;

  @override
  Future<void> stopCapture() async {}
}

final _libraryChanges = StreamController<void>.broadcast();

/// Emits the sample library now and after every change made in the preview.
Stream<T> _live<T>(T Function() read) async* {
  yield read();
  yield* _libraryChanges.stream.map((_) => read());
}

bool _matches(BookWithProgress item, BookFilter filter) {
  final book = item.book;
  final keyword = filter.keyword?.trim().toLowerCase() ?? '';
  final added = DateTime.fromMillisecondsSinceEpoch(book.addedAt);
  return (filter.author == null || book.author == filter.author) &&
      (filter.status == null || item.status == filter.status) &&
      (filter.shelfId == null ||
          _links.any(
            (l) => l.bookId == book.id && l.shelfId == filter.shelfId,
          )) &&
      (filter.onlyFavorites != true || book.isFavorite) &&
      (filter.onlyToRead != true || book.isToRead) &&
      (filter.addedAfter == null || added.isAfter(filter.addedAfter!)) &&
      (filter.addedBefore == null || added.isBefore(filter.addedBefore!)) &&
      (keyword.isEmpty ||
          '${book.title} ${book.author}'.toLowerCase().contains(keyword));
}

/// Shelf name -> (title, author, pages, spine color, read fraction).
/// Includes a one-book shelf, a long shelf name, and a long book title.
const _catalog = <String, List<(String, String, int, String, double)>>{
  'Romance Brasileiro': [
    ('Dom Casmurro', 'Machado de Assis', 256, '#7C3238', 0.42),
    ('Memórias Póstumas de Brás Cubas', 'Machado de Assis', 240, '#2F5D50', 1),
    ('Quincas Borba', 'Machado de Assis', 320, '#2C4364', 0),
    ('O Cortiço', 'Aluísio Azevedo', 288, '#B07D3B', 0),
    ('Iracema', 'José de Alencar', 128, '#5A6B3F', 1),
    ('Triste Fim de Policarpo Quaresma', 'Lima Barreto', 272, '#5D3B5E', 0),
    ('O Guarani', 'José de Alencar', 480, '#8E4A2D', 0),
    ('A Moreninha', 'Joaquim Manuel de Macedo', 176, '#E3C9A8', 0),
    ('Senhora', 'José de Alencar', 304, '#3E615B', 0),
  ],
  'Clássicos Universais e Filosofia Antiga': [
    ('A Divina Comédia', 'Dante Alighieri', 720, '#5D3B5E', 0.18),
    ('Odisseia', 'Homero', 544, '#2C4364', 0),
    ('A República', 'Platão', 416, '#7F3F2B', 1),
    (
      'O Engenhoso Fidalgo Dom Quixote de La Mancha',
      'Miguel de Cervantes',
      992,
      '#B07D3B',
      0,
    ),
    ('Meditações', 'Marco Aurélio', 192, '#3E615B', 0),
  ],
  'Ciência': [
    ('A Origem das Espécies', 'Charles Darwin', 576, '#5A6B3F', 0),
  ],
};

final _shelves = <Shelf>[
  for (final (index, name) in _catalog.keys.indexed)
    Shelf(
      id: 'shelf$index',
      name: name,
      isAiGenerated: false,
      sortOrder: index,
      updatedAt: 0,
    ),
];

final _links = <BookShelf>[
  for (final (shelf, entries) in _catalog.values.indexed)
    for (var i = 0; i < entries.length; i++)
      BookShelf(bookId: 'b$shelf-$i', shelfId: 'shelf$shelf', confidence: 1),
];

final _books = <BookWithProgress>[
  for (final (shelf, entries) in _catalog.values.indexed)
    for (final (i, (title, author, pages, color, read)) in entries.indexed)
      BookWithProgress(
        book: Book(
          id: 'b$shelf-$i',
          title: title,
          author: author,
          fileHash: 'preview-$shelf-$i',
          spineColorHex: color,
          pageCount: pages,
          readingStatus: read == 0
              ? 'unread'
              : read == 1
                  ? 'completed'
                  : 'in_progress',
          indexingStatus: 'pending',
          isFavorite: i % 4 == 1,
          isToRead: read == 0 && i.isEven,
          isDownloaded: i % 5 != 3,
          addedAt: _daysAgo(i * 9),
          updatedAt: _daysAgo(i),
        ),
        progress: read == 0
            ? null
            : ReadingProgress(
                bookId: 'b$shelf-$i',
                currentPage: (pages * read).round(),
                furthestPage: (pages * read).round(),
                zoomScale: 1,
                viewportOffsetX: 0,
                viewportOffsetY: 0,
                totalReadingSeconds: 3600,
                lastReadAt: _daysAgo(i),
                updatedAt: _daysAgo(i),
              ),
      ),
];

int _daysAgo(int days) =>
    DateTime.now().subtract(Duration(days: days)).millisecondsSinceEpoch;
