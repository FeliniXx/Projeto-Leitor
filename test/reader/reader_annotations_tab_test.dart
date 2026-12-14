import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:projeto_leitor/app/di/core_providers.dart';
import 'package:projeto_leitor/core/database/app_database.dart';
import 'package:projeto_leitor/core/database/tables/tables.dart';
import 'package:projeto_leitor/features/reader/presentation/widgets/reader_navigation_sheet.dart';

void main() {
  late AppDatabase db;

  Future<void> addAnnotation(
    String id,
    int page,
    AnnotationKind kind, {
    String bookId = 'a',
    String? text,
  }) {
    return db.annotationsDao.insertAnnotation(
      AnnotationsCompanion.insert(
        id: id,
        bookId: bookId,
        pageNumber: page,
        kind: kind.storageValue,
        colorHex: '#FFE066',
        strokeWidth: 2,
        geometryJson: '{}',
        boundsMinX: 0,
        boundsMinY: 0,
        boundsMaxX: 1,
        boundsMaxY: 1,
        extractedText: Value(text),
        createdAt: 1,
        updatedAt: 1,
      ),
    );
  }

  Future<void> seed() async {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    for (final id in ['a', 'b']) {
      await db.booksDao.insertImportedBook(
        book: BooksCompanion.insert(
          id: id,
          title: 'Livro $id',
          fileHash: 'hash-$id',
          spineColorHex: '#7F3F2B',
          pageCount: const Value(40),
          addedAt: 1,
          updatedAt: 1,
        ),
      );
    }
    await addAnnotation('h1', 9, AnnotationKind.magneticHighlight,
        text: 'Trecho importante');
    await addAnnotation('i1', 4, AnnotationKind.freehandInk);
    await addAnnotation('i2', 4, AnnotationKind.freehandInk);
    await addAnnotation('h2', 4, AnnotationKind.magneticHighlight);
    await addAnnotation('other', 1, AnnotationKind.freehandInk, bookId: 'b');
    await db.annotationsDao.insertStickyNote(
      StickyNotesCompanion.insert(
        id: 'n1',
        bookId: 'a',
        pageNumber: 20,
        relX: 0.5,
        relY: 0.5,
        colorHex: '#FFF3A8',
        content: 'Comparar depois',
        createdAt: 1,
        updatedAt: 1,
      ),
    );
  }

  test('book queries group ink by page and ignore other books', () async {
    await seed();
    addTearDown(() => db.close());
    final dao = db.annotationsDao;

    expect(
      (await dao.watchBookHighlights('a').first).map((h) => h.id),
      ['h2', 'h1'],
    );
    expect((await dao.watchBookStickyNotes('a').first).single.id, 'n1');
    expect(
      await dao.watchBookInkPages('a').first,
      [(pageNumber: 4, strokeCount: 2, createdAt: 1)],
    );

    await dao.softDeleteInkOnPage('a', 4);
    expect(await dao.watchBookInkPages('a').first, isEmpty);
    expect(await dao.watchBookHighlights('a').first, hasLength(2));
    expect(await dao.watchBookInkPages('b').first, hasLength(1));

    final queued = await (db.select(db.syncQueueEntries)
          ..where((t) => t.operation.equals('delete')))
        .get();
    expect(queued.map((e) => e.entityId), unorderedEquals(['i1', 'i2']));
  });

  testWidgets('tab lists, edits, removes and jumps to annotations',
      (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 740);
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    await tester.runAsync(seed);

    Future<void> settle() async {
      for (var i = 0; i < 6; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)),
        );
        await tester.pump(const Duration(milliseconds: 200));
      }
    }

    Future<void> openMenu(String id) async {
      await tester.tap(
        find.descendant(
          of: find.byKey(ValueKey('annotation-$id')),
          matching: find.byTooltip('Opções da anotação'),
        ),
      );
      await settle();
    }

    int? selected;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [appDatabaseProvider.overrideWithValue(db)],
        child: MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => showModalBottomSheet<void>(
                  context: context,
                  isScrollControlled: true,
                  builder: (_) => ReaderNavigationSheet(
                    bookId: 'a',
                    toc: const SizedBox(),
                    onSelectBookmarkPage: (_) {},
                    onSelectAnnotationPage: (page) => selected = page,
                  ),
                ),
                child: const Text('abrir'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('abrir'));
    await settle();
    await tester.tap(find.text('Anotações'));
    await settle();

    expect(find.text('Destaque sem texto'), findsOneWidget);
    expect(find.text('p. 4 · 2 traços'), findsOneWidget);
    expect(find.text('Trecho importante'), findsOneWidget);

    await openMenu('n1');
    await tester.tap(find.text('Editar texto'));
    await settle();
    await tester.enterText(
      find.byKey(const ValueKey('sticky-note-field')),
      'Texto novo',
    );
    await tester.tap(find.text('Salvar'));
    await settle();
    expect(find.text('Texto novo'), findsOneWidget);

    await openMenu('ink-4');
    expect(find.text('Editar texto'), findsNothing);
    await tester.tap(find.text('Remover'));
    await settle();
    await tester.tap(find.text('Remover'));
    await settle();
    expect(find.text('Escrita à mão'), findsNothing);

    await tester.tap(find.text('Trecho importante'));
    await settle();
    expect(selected, 9);
    expect(find.byType(ReaderNavigationSheet), findsNothing);

    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
    await tester.runAsync(db.close);
  });
}
