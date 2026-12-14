import 'dart:async';
import 'dart:io';

import 'package:drift/drift.dart' show InsertMode, Value;
import 'package:drift/native.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:projeto_leitor/app/di/core_providers.dart';
import 'package:projeto_leitor/core/database/app_database.dart';
import 'package:projeto_leitor/core/database/daos/books_dao.dart';
import 'package:projeto_leitor/core/storage/file_vault.dart';
import 'package:projeto_leitor/features/bookshelf/presentation/library_entrance_screen.dart';
import 'package:projeto_leitor/features/bookshelf/presentation/library_home_view.dart';
import 'package:projeto_leitor/features/bookshelf/presentation/widgets/book_block_card.dart';
import 'package:projeto_leitor/features/bookshelf/presentation/widgets/curator_desk_stage.dart';
import 'package:projeto_leitor/features/curator_search/application/curator_voice_router.dart';
import 'package:projeto_leitor/features/curator_search/domain/curator_avatar_config.dart';
import 'package:projeto_leitor/features/curator_search/domain/wake_word_engine.dart';
import 'package:projeto_leitor/features/reader/domain/page_turn_mode.dart';
import 'package:projeto_leitor/features/settings/domain/app_settings.dart';

class _FakeSpeechFrameSource implements OfflineSpeechFrameSource {
  final StreamController<String> _controller =
      StreamController<String>.broadcast();
  bool capturing = false;
  int startCalls = 0;
  int stopCalls = 0;

  @override
  Stream<String> get transcripts => _controller.stream;

  @override
  Future<bool> startCapture() async {
    startCalls++;
    capturing = true;
    return true;
  }

  @override
  Future<void> stopCapture() async {
    stopCalls++;
    capturing = false;
  }

  void emitTranscript(String text) {
    if (!_controller.isClosed) {
      _controller.add(text);
    }
  }

  Future<void> dispose() async {
    await _controller.close();
  }
}

Future<void> _seedLibrarySample(AppDatabase db) async {
  final now = DateTime.now().millisecondsSinceEpoch;

  await db.into(db.shelves).insert(
        ShelvesCompanion.insert(
          id: 'shelf_tech',
          name: 'Arquitetura & Sistemas',
          isAiGenerated: const Value(true),
          sortOrder: const Value(1),
          updatedAt: now,
        ),
        mode: InsertMode.insertOrReplace,
      );
  await db.into(db.shelves).insert(
        ShelvesCompanion.insert(
          id: 'shelf_fic',
          name: 'Ficção Fantástica',
          isAiGenerated: const Value(true),
          sortOrder: const Value(2),
          updatedAt: now,
        ),
        mode: InsertMode.insertOrReplace,
      );

  // 1. In-progress book (only this one should appear on Mesa de Leitura).
  await db.booksDao.insertImportedBook(
    book: BooksCompanion.insert(
      id: 'book-reading',
      title: 'Arquitetura Limpa',
      author: const Value('Robert Martin'),
      fileHash: 'hash-reading',
      spineColorHex: '#8C3B2B',
      pageCount: const Value(100),
      readingStatus: const Value('in_progress'),
      isFavorite: const Value(true),
      seriesName: const Value('Série Software'),
      seriesIndex: const Value(1),
      addedAt: now,
      updatedAt: now,
    ),
    shelfId: 'shelf_tech',
  );
  await db.booksDao.updateReadingProgress(
    bookId: 'book-reading',
    currentPage: 35,
  );
  await db.into(db.bookTags).insert(
        BookTagsCompanion.insert(
          bookId: 'book-reading',
          tag: 'software',
          source: 'ai',
        ),
      );

  // 2. Unread book marked as To-Read.
  await db.booksDao.insertImportedBook(
    book: BooksCompanion.insert(
      id: 'book-toread',
      title: 'O Temor do Sábio',
      author: const Value('Patrick Rothfuss'),
      fileHash: 'hash-toread',
      spineColorHex: '#2E5A44',
      pageCount: const Value(200),
      readingStatus: const Value('unread'),
      isToRead: const Value(true),
      seriesName: const Value('Crônica do Matador'),
      seriesIndex: const Value(2),
      addedAt: now - 1000,
      updatedAt: now - 1000,
    ),
    shelfId: 'shelf_fic',
  );
  await db.into(db.bookTags).insert(
        BookTagsCompanion.insert(
          bookId: 'book-toread',
          tag: 'fantasia',
          source: 'ai',
        ),
      );

  // 3. Completed favorite book.
  await db.booksDao.insertImportedBook(
    book: BooksCompanion.insert(
      id: 'book-done',
      title: 'Código Prático',
      author: const Value('Ana Silva'),
      fileHash: 'hash-done',
      spineColorHex: '#3B4D6B',
      pageCount: const Value(80),
      readingStatus: const Value('completed'),
      isFavorite: const Value(true),
      addedAt: now - 2000,
      updatedAt: now - 2000,
    ),
    shelfId: 'shelf_tech',
  );
}

Future<void> _teardownDriftWidget(
  WidgetTester tester,
  AppDatabase db,
) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pump(const Duration(milliseconds: 20));
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 25)),
  );
  await db.close();
}

void main() {
  group('AppSettings & FileAppSettingsStore', () {
    test('persists and reloads all settings atomically on disk', () async {
      final tempDir = await Directory.systemTemp.createTemp('app_settings_');
      addTearDown(() async {
        if (await tempDir.exists()) await tempDir.delete(recursive: true);
      });

      final store = FileAppSettingsStore(directoryProvider: () async => tempDir);
      const custom = AppSettings(
        enableEntranceAnimation: false,
        enableWakeWord: true,
        curatorSpokenGreeting: false,
        stylusOnlyAnnotation: false,
        maxTtsCacheMb: 450,
        maxPdfVaultMb: 4096,
        autoSyncEnabled: false,
        autoSyncOnWifiOnly: false,
      );

      await store.save(custom);
      final reloaded = await store.load();
      expect(reloaded, custom);
      expect(reloaded.toCacheQuotaPolicy().maxTtsCacheBytes, 450 * 1024 * 1024);
    });
  });

  group('BooksDao Nível 9 queries', () {
    late AppDatabase db;

    setUp(() async {
      db = AppDatabase.forTesting(NativeDatabase.memory());
      await _seedLibrarySample(db);
    });

    tearDown(() async {
      await db.close();
    });

    test('watchInProgressBooks returns strictly in_progress items', () async {
      final inProgress = await db.booksDao.watchInProgressBooks().first;
      expect(inProgress.map((b) => b.book.id).toList(), ['book-reading']);
    });

    test('watchFilteredBooks filters by favorites, toRead, series, tag, author & keyword',
        () async {
      final favs = await db.booksDao
          .watchFilteredBooks(const BookFilter(onlyFavorites: true))
          .first;
      expect(
        favs.map((e) => e.book.id).toSet(),
        {'book-reading', 'book-done'},
      );

      final toRead = await db.booksDao
          .watchFilteredBooks(const BookFilter(onlyToRead: true))
          .first;
      expect(toRead.map((e) => e.book.id).toList(), ['book-toread']);

      final bySeries = await db.booksDao
          .watchFilteredBooks(const BookFilter(seriesName: 'Crônica do Matador'))
          .first;
      expect(bySeries.map((e) => e.book.id).toList(), ['book-toread']);

      final byTag = await db.booksDao
          .watchFilteredBooks(const BookFilter(tag: 'software'))
          .first;
      expect(byTag.map((e) => e.book.id).toList(), ['book-reading']);

      final byKeyword = await db.booksDao
          .watchFilteredBooks(const BookFilter(keyword: 'prático'))
          .first;
      expect(byKeyword.map((e) => e.book.id).toList(), ['book-done']);
    });
  });

  group('WakeWordEngine & CuratorVoiceRouter', () {
    test('detects Hey Curador offline with greeting and stops microphone immediately',
        () async {
      final source = _FakeSpeechFrameSource();
      addTearDown(source.dispose);
      final engine = OfflineKeywordWakeWordEngine(source: source);
      addTearDown(engine.dispose);

      final detections = <WakeWordDetection>[];
      final sub = engine.detections.listen(detections.add);
      addTearDown(sub.cancel);

      await engine.startListening();
      expect(engine.isMicrophoneActive, isTrue);
      expect(engine.state, WakeWordState.listening);
      expect(source.capturing, isTrue);

      source.emitTranscript('Hey, Curador! mostrar favoritos');
      await Future<void>.delayed(const Duration(milliseconds: 10));

      expect(detections, hasLength(1));
      expect(detections.single.greeting, kCuratorGreeting);
      expect(detections.single.trailingCommand, 'mostrar favoritos');

      // Disabling stops capture immediately with zero active listener.
      await engine.stopListening();
      expect(engine.isMicrophoneActive, isFalse);
      expect(engine.state, WakeWordState.stopped);
      expect(source.capturing, isFalse);
      expect(source.stopCalls, greaterThanOrEqualTo(1));

      // Ignored once stopped.
      source.emitTranscript('Hey, Curador! mostrar para ler');
      await Future<void>.delayed(const Duration(milliseconds: 10));
      expect(detections, hasLength(1));
    });

    test('CuratorVoiceRouter maps spoken commands to BookFilter & semantic fallback',
        () {
      const shelves = [
        Shelf(
          id: 'shelf_tech',
          name: 'Arquitetura & Sistemas',
          isAiGenerated: true,
          sortOrder: 1,
          updatedAt: 0,
        ),
      ];

      final favAction = CuratorVoiceRouter.route(
        'Mostre os meus favoritos',
        currentFilter: const BookFilter(),
        shelves: shelves,
      );
      expect(favAction.kind, CuratorIntentKind.filterShelves);
      expect(favAction.filter?.onlyFavorites, isTrue);

      final authorAction = CuratorVoiceRouter.route(
        'Livros de Patrick Rothfuss',
        currentFilter: const BookFilter(),
        authors: const ['Patrick Rothfuss'],
      );
      expect(authorAction.kind, CuratorIntentKind.filterShelves);
      expect(authorAction.filter?.author, 'Patrick Rothfuss');

      final clearAction = CuratorVoiceRouter.route(
        'Limpar filtros das prateleiras',
        currentFilter: const BookFilter(onlyFavorites: true),
      );
      expect(clearAction.kind, CuratorIntentKind.clearFilters);

      final searchAction = CuratorVoiceRouter.route(
        'Explicar sincronização CRDT no capítulo 4',
        currentFilter: const BookFilter(),
      );
      expect(searchAction.kind, CuratorIntentKind.semanticSearch);
      expect(
        searchAction.searchQuery,
        'Explicar sincronização CRDT no capítulo 4',
      );
    });
  });

  group('LibraryHomeView, Entrance Skip, Curator & Settings Flows', () {
    testWidgets(
        'LibraryEntranceOverlay completes under 1.5s and skips immediately on tap',
        (tester) async {
      var completed = false;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: LibraryEntranceOverlay(
              duration: const Duration(milliseconds: 1100),
              onCompleted: () => completed = true,
            ),
          ),
        ),
      );

      await tester.pump(const Duration(milliseconds: 250));
      expect(completed, isFalse);

      // Tap anywhere skips immediately.
      await tester.tap(find.byKey(const ValueKey('library-entrance-overlay')));
      await tester.pump();
      expect(completed, isTrue);
    });

    testWidgets(
        'LibraryEntranceOverlay falls back cleanly in VM without MissingPluginException and completes automatically',
        (tester) async {
      var completed = false;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: LibraryEntranceOverlay(
              enableVideo: true,
              duration: const Duration(milliseconds: 900),
              onCompleted: () => completed = true,
            ),
          ),
        ),
      );

      expect(tester.takeException(), isNull);
      expect(find.text('BIBLIOTECA'), findsNothing); // painted via CustomPaint
      await tester.pump(const Duration(milliseconds: 950));
      expect(completed, isTrue);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
        'CuratorDeskStage shows import, shelf-selection, and resume prompts based on collection and active readings',
        (tester) async {
      BookWithProgress makeItem({
        required String id,
        required String title,
        required String status,
      }) {
        final now = DateTime.now().millisecondsSinceEpoch;
        return BookWithProgress(
          book: Book(
            id: id,
            title: title,
            fileHash: 'hash-$id',
            pageCount: 120,
            readingStatus: status,
            indexingStatus: 'completed',
            isFavorite: false,
            isToRead: false,
            isDownloaded: true,
            spineColorHex: '#7C3238',
            addedAt: now,
            updatedAt: now,
          ),
          progress: null,
        );
      }

      // 1. Empty collection + no started books -> suggest importing a PDF.
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CuratorDeskStage(
              collectionBooks: const [],
              inProgressBooks: const [],
              avatarConfig: const CuratorAvatarConfig(),
              wakeWordEnabled: false,
              wakeWordState: WakeWordState.stopped,
              triggerPresentation: true,
              onActivateCurator: () {},
            ),
          ),
        ),
      );
      expect(
        find.text('Importe um PDF para a prateleira e comece sua leitura!'),
        findsOneWidget,
      );

      // 2. Imported books exist, none started -> prompt choosing from background shelves.
      final imported = makeItem(
        id: 'b-shelf',
        title: 'O Temor do Sábio',
        status: 'unread',
      );
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CuratorDeskStage(
              collectionBooks: [imported],
              inProgressBooks: const [],
              avatarConfig: const CuratorAvatarConfig(),
              wakeWordEnabled: false,
              wakeWordState: WakeWordState.stopped,
              triggerPresentation: true,
              onActivateCurator: () {},
            ),
          ),
        ),
      );
      expect(
        find.text('Escolha um livro na prateleira ao fundo para trazer à mesa!'),
        findsOneWidget,
      );

      // 3. Active started reading -> prompt resuming that book on the desk.
      final started = makeItem(
        id: 'b-reading',
        title: 'A Divina Comédia',
        status: 'in_progress',
      );
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CuratorDeskStage(
              collectionBooks: [imported, started],
              inProgressBooks: [started],
              avatarConfig: const CuratorAvatarConfig(),
              wakeWordEnabled: false,
              wakeWordState: WakeWordState.stopped,
              triggerPresentation: true,
              onActivateCurator: () {},
            ),
          ),
        ),
      );
      expect(
        find.text('Retome "A Divina Comédia" aqui na mesa!'),
        findsOneWidget,
      );
    });

    testWidgets('LibraryHomeView skips entrance completely when disabled in Settings',
        (tester) async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      final store = InMemoryAppSettingsStore(
        const AppSettings(enableEntranceAnimation: false),
      );
      final speechSource = _FakeSpeechFrameSource();
      addTearDown(speechSource.dispose);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appDatabaseProvider.overrideWithValue(db),
            appSettingsStoreProvider.overrideWithValue(store),
            speechFrameSourceProvider.overrideWithValue(speechSource),
          ],
          child: MaterialApp(
            home: LibraryHomeView(onOpenBook: (_) {}),
          ),
        ),
      );
      await tester.pump();
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)),
      );
      await tester.pump();

      expect(
        find.byKey(const ValueKey('library-entrance-overlay')),
        findsNothing,
      );
      expect(find.byKey(const ValueKey('reading-desk-view')), findsOneWidget);

      await _teardownDriftWidget(tester, db);
    });

    testWidgets(
        'Home renders Mesa de Leitura (in_progress only), filters via top-right button, summons Curator via button and Hey Curador, and shuts down mic in Settings',
        (tester) async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      await _seedLibrarySample(db);

      final tempVaultDir = Directory.systemTemp.createTempSync('lvl9_vault_');
      addTearDown(() {
        if (tempVaultDir.existsSync()) {
          tempVaultDir.deleteSync(recursive: true);
        }
      });

      final store = InMemoryAppSettingsStore(
        const AppSettings(
          enableEntranceAnimation: true,
          enableWakeWord: true,
          curatorSpokenGreeting: false,
        ),
      );
      final speechSource = _FakeSpeechFrameSource();
      addTearDown(speechSource.dispose);
      final wakeEngine = OfflineKeywordWakeWordEngine(source: speechSource);
      addTearDown(wakeEngine.dispose);
      BookWithProgress? openedBook;

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appDatabaseProvider.overrideWithValue(db),
            appSettingsStoreProvider.overrideWithValue(store),
            speechFrameSourceProvider.overrideWithValue(speechSource),
            wakeWordEngineProvider.overrideWithValue(wakeEngine),
            fileVaultProvider.overrideWithValue(
              FileVault(rootDirectoryProvider: () async => tempVaultDir),
            ),
          ],
          child: MaterialApp(
            home: LibraryHomeView(
              onOpenBook: (item) => openedBook = item,
            ),
          ),
        ),
      );

      // Entrance runs over live Drift loading; tap anywhere skips instantaneously.
      await tester.pump();
      expect(
        find.byKey(const ValueKey('library-entrance-overlay')),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const ValueKey('library-entrance-overlay')));
      await tester.pump();
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pump();

      expect(
        find.byKey(const ValueKey('library-entrance-overlay')),
        findsNothing,
      );

      // Mesa de Leitura shows strictly in_progress book ("Arquitetura Limpa") and NOT "O Temor do Sábio".
      final deskFinder = find.byKey(const ValueKey('reading-desk-view'));
      expect(deskFinder, findsOneWidget);
      expect(
        find.descendant(of: deskFinder, matching: find.text('Arquitetura Limpa')),
        findsWidgets,
      );
      expect(
        find.descendant(of: deskFinder, matching: find.text('O Temor do Sábio')),
        findsNothing,
      );

      // In_progress book leaves the shelves below and appears strictly on the desk.
      expect(
        find.descendant(
          of: find.byType(BookBlockCard),
          matching: find.text('Arquitetura Limpa'),
        ),
        findsNothing,
      );

      // 1-tap resume from Mesa de Leitura opens the book.
      await tester.tap(find.byKey(const ValueKey('desk-book-book-reading')));
      await tester.pump();
      expect(openedBook?.book.id, 'book-reading');

      // Top-right Filter button filters shelves by Para Ler.
      await tester.tap(find.byKey(const ValueKey('shelf-filter-button')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byKey(const ValueKey('library-filter-sheet')), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('filter-chip-toread')));
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('filter-apply-button')));
      await tester.pump();
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 40)),
      );
      await tester.pump();

      // Active filter chip visible; "Ficção Fantástica" shelf remains, "Arquitetura & Sistemas" hidden.
      expect(find.text('Ficção Fantástica'), findsOneWidget);
      expect(find.text('Arquitetura & Sistemas'), findsNothing);

      // Curator button opens sheet with standardized greeting "Olá, como posso ajudar?".
      await tester.tap(find.byKey(const ValueKey('curator-activate-button')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text(kCuratorGreeting), findsOneWidget);

      // Voice/text command in Curator cleans filter back.
      await tester.enterText(
        find.byKey(const ValueKey('curator-command-input')),
        'Limpar filtros',
      );
      await tester.tap(find.byKey(const ValueKey('curator-command-send')));
      await tester.pump();
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 40)),
      );
      await tester.pump();
      expect(find.text('Arquitetura & Sistemas'), findsOneWidget);

      // Close sheet before testing wake-word trigger.
      await tester.tap(find.byTooltip('Fechar'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      // WakeWord trigger: "Hey, Curador! mostrar favoritos".
      expect(wakeEngine.isMicrophoneActive, isTrue);
      speechSource.emitTranscript('Hey, Curador! mostrar favoritos');
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text(kCuratorGreeting), findsOneWidget);
      await tester.tap(find.byTooltip('Fechar'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      // Open Settings screen, verify all toggles, trigger LRU clear, and disable Wake Word.
      await tester.tap(find.byKey(const ValueKey('settings-button')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byKey(const ValueKey('settings-screen')), findsOneWidget);

      // Turn OFF "Hey, Curador!" -> microphone stops immediately.
      await tester.tap(find.byKey(const ValueKey('toggle-wake-word')));
      await tester.pump();
      expect(wakeEngine.isMicrophoneActive, isFalse);
      expect(wakeEngine.state, WakeWordState.stopped);
      expect(speechSource.capturing, isFalse);

      // Toggle entrance animation OFF & verify persisted store.
      await tester.tap(find.byKey(const ValueKey('toggle-entrance-animation')));
      await tester.pump();
      expect(store.current.enableEntranceAnimation, isFalse);
      expect(store.current.enableWakeWord, isFalse);

      // Select PageTurnMode chip in SettingsScreen & verify persisted store.
      final settingsScrollable = find.descendant(
        of: find.byKey(const ValueKey('settings-screen')),
        matching: find.byType(Scrollable),
      );
      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('chip-page-turn-slide_vertical')),
        140,
        scrollable: settingsScrollable,
      );
      await tester.ensureVisible(
        find.byKey(const ValueKey('chip-page-turn-slide_vertical')),
      );
      await tester.pump();
      await tester.tap(
        find.byKey(const ValueKey('chip-page-turn-slide_vertical')),
      );
      await tester.pump();
      expect(store.current.pageTurnMode, PageTurnMode.slideVertical);

      // Scroll down to manual cache cleanup and tap clear TTS cache.
      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('toggle-auto-sync')),
        160,
        scrollable: settingsScrollable,
      );
      await tester.ensureVisible(
        find.byKey(const ValueKey('btn-clear-tts-cache')),
      );
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('btn-clear-tts-cache')));
      await tester.pump();
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pump();
      expect(find.textContaining('Cache TTS limpo:'), findsOneWidget);

      await _teardownDriftWidget(tester, db);
    });
  });
}
