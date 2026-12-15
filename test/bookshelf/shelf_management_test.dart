import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:projeto_leitor/app/di/core_providers.dart';
import 'package:projeto_leitor/core/database/app_database.dart';
import 'package:projeto_leitor/core/database/daos/books_dao.dart';
import 'package:projeto_leitor/core/database/daos/curator_dao.dart';
import 'package:projeto_leitor/core/database/tables/tables.dart';
import 'package:projeto_leitor/features/bookshelf/domain/bookshelf_metrics.dart';
import 'package:projeto_leitor/features/bookshelf/presentation/reading_desk_view.dart';
import 'package:projeto_leitor/features/bookshelf/presentation/widgets/book_actions_sheet.dart';
import 'package:projeto_leitor/features/bookshelf/presentation/widgets/book_block_card.dart';
import 'package:projeto_leitor/features/bookshelf/presentation/widgets/shelf_dialogs.dart';

void main() {
  late AppDatabase db;

  Future<void> seed() async {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    for (final id in ['a', 'b']) {
      await db.booksDao.insertImportedBook(
        book: BooksCompanion.insert(
          id: id,
          title: 'Livro $id',
          fileHash: 'hash-$id',
          spineColorHex: '#7F3F2B',
          pageCount: const Value(100),
          addedAt: 1,
          updatedAt: 1,
        ),
      );
    }
  }

  Future<void> categorize(String bookId) {
    return db.curatorDao.applyAutoTagsAndShelves(
      bookId: bookId,
      tags: const ['tema'],
      shelfAssignments: const [
        AiShelfAssignment(
          shelfId: 'shelf_ai_x',
          shelfName: 'Tema',
          confidence: 1,
        ),
      ],
    );
  }

  Future<String> status(String id) async =>
      (await db.booksDao.findById(id))!.readingStatus;

  Future<String> shelfOf(String id) async {
    final shelves = await db.booksDao.watchShelves().first;
    final shelfId = BookshelfMetrics.primaryShelfId(
      bookId: id,
      shelves: shelves,
      links: await db.booksDao.watchBookShelfLinks().first,
    );
    return shelves.singleWhere((s) => s.id == shelfId).name;
  }

  Future<List<String>> shelfNames() async =>
      [for (final s in await db.booksDao.watchShelves().first) s.name];

  group('data', () {
    setUp(seed);
    tearDown(() => db.close());

    test('completed is kept when revisiting and can be undone', () async {
      await db.booksDao.updateReadingProgress(bookId: 'a', currentPage: 40);
      await db.booksDao.setBookCompleted('a', completed: true);
      await db.booksDao.updateReadingProgress(bookId: 'a', currentPage: 3);
      expect(await status('a'), ReadingStatus.completed.storageValue);

      await db.booksDao.setBookCompleted('a', completed: false);
      expect(await status('a'), ReadingStatus.inProgress.storageValue);

      await db.booksDao.setBookCompleted('b', completed: true);
      await db.booksDao.setBookCompleted('b', completed: false);
      expect(await status('b'), ReadingStatus.unread.storageValue);

      final queued = await (db.select(db.syncQueueEntries)
            ..where(
              (t) => t.entityType.equals('book') & t.entityId.equals('a'),
            ))
          .get();
      expect(queued.single.payloadJson, contains('in_progress'));
    });

    test('a shelf chosen by the user survives automatic categorization',
        () async {
      await db.booksDao.moveBookToNewShelf('a', ' Favoritos da casa ');
      await categorize('a');
      expect(await shelfOf('a'), 'Favoritos da casa');

      // Choosing the inbox on purpose counts as a choice too.
      await db.booksDao.moveBookToShelf('b', 'shelf_inbox');
      await categorize('b');
      expect(await shelfOf('b'), 'Recém-importados');
    });

    test('renaming survives categorization and emptied shelves disappear',
        () async {
      await categorize('a');
      await categorize('b');
      await db.booksDao.renameShelf('shelf_ai_x', 'Meu tema');
      await categorize('a');
      expect(await shelfOf('a'), 'Meu tema');

      await db.booksDao.moveBookToNewShelf('a', 'Nova');
      expect(await shelfNames(), contains('Meu tema'));
      await db.booksDao.moveBookToShelf('b', 'shelf_inbox');
      expect(await shelfNames(), ['Recém-importados', 'Nova']);
    });
  });

  testWidgets('book menu marks as completed and moves to a new shelf',
      (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 900);
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    late Book book;
    await tester.runAsync(() async {
      await seed();
      book = (await db.booksDao.findById('a'))!;
    });

    Future<void> settle() async {
      for (var i = 0; i < 6; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)),
        );
        await tester.pump(const Duration(milliseconds: 200));
      }
    }

    await tester.pumpWidget(
      ProviderScope(
        overrides: [appDatabaseProvider.overrideWithValue(db)],
        child: MaterialApp(
          home: Scaffold(
            body: BookActionsSheet(
              item: BookWithProgress(book: book, progress: null),
            ),
          ),
        ),
      ),
    );
    await settle();
    expect(find.text('Recém-importados'), findsOneWidget);

    await tester.tap(find.text('Concluído'));
    await settle();

    await tester.tap(find.text('Prateleira'));
    await settle();
    await tester.tap(find.text('Nova prateleira'));
    await settle();
    final field = find.byKey(const ValueKey('field-shelf-name'));
    await tester.enterText(field, 'recém-importados');
    await tester.tap(find.text('Salvar'));
    await settle();
    expect(
      find.text('Já existe uma prateleira com esse nome'),
      findsOneWidget,
    );
    await tester.enterText(field, 'Estudo');
    await tester.tap(find.text('Salvar'));
    await settle();
    expect(find.text('Estudo'), findsOneWidget);

    await tester.runAsync(() async {
      expect(await status('a'), ReadingStatus.completed.storageValue);
    });
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
    await tester.runAsync(db.close);
  });

  testWidgets('shelf name renames and desk cards open the book menu',
      (tester) async {
    const shelf = Shelf(
      id: 's',
      name: 'Antiga',
      isAiGenerated: false,
      sortOrder: 0,
      updatedAt: 0,
    );
    const item = BookWithProgress(
      book: Book(
        id: 'x',
        title: 'Livro',
        fileHash: 'h',
        spineColorHex: '#7F3F2B',
        pageCount: 10,
        readingStatus: 'in_progress',
        indexingStatus: 'pending',
        isFavorite: false,
        isToRead: false,
        isDownloaded: true,
        addedAt: 1,
        updatedAt: 1,
      ),
      progress: null,
    );
    String? renamed;
    BookWithProgress? actedOn;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ListView(
            children: [
              Builder(
                builder: (context) => BookBlockCard(
                  group: const BookshelfGroup(shelf: shelf, books: [item]),
                  onBookTap: (_) {},
                  onRenameShelf: () async {
                    renamed = await showShelfNameDialog(
                      context,
                      title: 'Renomear prateleira',
                      shelves: const [shelf],
                      initialName: shelf.name,
                    );
                  },
                ),
              ),
              ReadingDeskView(
                inProgressBooks: const [item],
                animatePresentation: false,
                onResumeBook: (_) {},
                onActivateCurator: () {},
                onBookActions: (book) => actedOn = book,
              ),
            ],
          ),
        ),
      ),
    );
    await tester.tap(find.text('Antiga'));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.enterText(
      find.byKey(const ValueKey('field-shelf-name')),
      'Renovada',
    );
    await tester.tap(find.text('Salvar'));
    await tester.pump(const Duration(milliseconds: 500));
    expect(renamed, 'Renovada');

    await tester.pump(const Duration(milliseconds: 500));
    final actions = find.byKey(const ValueKey('desk-actions-x'));
    await tester.ensureVisible(actions);
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(actions);
    expect(actedOn, item);
  });
}
