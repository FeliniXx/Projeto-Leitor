/// Browser-only entrypoint that renders the real library UI with sample data.
///
/// Never used by release builds (`lib/main.dart` does not import it). Start it
/// with `dart tool/preview/servidor.dart`.
library;

import 'dart:async';

import 'package:drift/drift.dart' show LazyDatabase;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'app/di/core_providers.dart';
import 'app/theme/reading_themes.dart';
import 'core/database/app_database.dart';
import 'core/database/daos/books_dao.dart';
import 'features/bookshelf/presentation/library_home_view.dart';
import 'features/curator_search/domain/wake_word_engine.dart';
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
        appSettingsStoreProvider.overrideWithValue(
          InMemoryAppSettingsStore(
            AppSettings(enableEntranceAnimation: params['entrada'] == '1'),
          ),
        ),
        speechFrameSourceProvider.overrideWithValue(_SilentSpeechSource()),
        curatorProfileProvider.overrideWith((ref) => Stream.value(null)),
        shelvesProvider.overrideWith((ref) => Stream.value(_shelves)),
        bookShelfLinksProvider.overrideWith((ref) => Stream.value(_links)),
        filteredBooksProvider.overrideWith((ref) {
          final filter = ref.watch(bookFilterProvider);
          return Stream.value(
            _books.where((item) => _matches(item, filter)).toList(),
          );
        }),
        inProgressBooksProvider.overrideWith(
          (ref) => Stream.value(
            _books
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
      theme: AppPalettes.buildShelfTheme()
          .copyWith(platform: TargetPlatform.android),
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
            onOpenBook: (item) => notify('Abriria "${item.book.title}"'),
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

class _SilentSpeechSource implements OfflineSpeechFrameSource {
  @override
  Stream<String> get transcripts => const Stream.empty();

  @override
  Future<bool> startCapture() async => false;

  @override
  Future<void> stopCapture() async {}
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
