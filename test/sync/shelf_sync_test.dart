import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:projeto_leitor/core/database/app_database.dart';
import 'package:projeto_leitor/core/database/daos/curator_dao.dart';
import 'package:projeto_leitor/features/bookshelf/domain/bookshelf_metrics.dart';
import 'package:projeto_leitor/features/sync/domain/sync_delta_bundle.dart';

void main() {
  late AppDatabase a;
  late AppDatabase b;

  Future<void> addBook(AppDatabase db) {
    return db.booksDao.insertImportedBook(
      book: BooksCompanion.insert(
        id: 'book',
        title: 'Livro',
        fileHash: 'hash',
        spineColorHex: '#7F3F2B',
        pageCount: const Value(100),
        addedAt: 1,
        updatedAt: 1,
      ),
    );
  }

  /// Sends everything [from] has queued to [to] through JSON, like the cloud.
  Future<void> sync(AppDatabase from, AppDatabase to) async {
    final entries = await from.syncDao.getPendingCloudEntries();
    final bundle = await from.syncDao
        .exportDeltaBundle(deviceId: 'x', entries: entries);
    await from.syncDao.deleteQueueEntries([for (final e in entries) e.id]);
    await to.syncDao.applyRemoteDeltaBundle(
      SyncDeltaBundle.fromJsonString(bundle.toJsonString()),
    );
  }

  Future<String?> shelfOf(AppDatabase db) async {
    final shelves = await db.booksDao.watchShelves().first;
    final id = BookshelfMetrics.primaryShelfId(
      bookId: 'book',
      shelves: shelves,
      links: await db.booksDao.watchBookShelfLinks().first,
    );
    return shelves.where((s) => s.id == id).firstOrNull?.name;
  }

  Future<void> tick() => Future<void>.delayed(const Duration(milliseconds: 5));

  setUp(() async {
    a = AppDatabase.forTesting(NativeDatabase.memory());
    b = AppDatabase.forTesting(NativeDatabase.memory());
    await addBook(a);
    await sync(a, b);
  });

  tearDown(() async {
    await a.close();
    await b.close();
  });

  test('a shelf created, renamed and chosen on one device reaches the other',
      () async {
    await tick();
    await a.booksDao.moveBookToNewShelf('book', 'Estudo');
    await sync(a, b);
    expect(await shelfOf(b), 'Estudo');

    await tick();
    final shelfId = (await a.booksDao.watchShelves().first)
        .singleWhere((s) => s.name == 'Estudo')
        .id;
    await a.booksDao.renameShelf(shelfId, 'Estudos');
    await sync(a, b);
    expect(await shelfOf(b), 'Estudos');

    // Moving back empties the shelf, which disappears on both devices.
    await tick();
    await a.booksDao.moveBookToShelf('book', 'shelf_inbox');
    await sync(a, b);
    expect(await shelfOf(b), 'Recém-importados');
    expect(
      [for (final s in await b.booksDao.watchShelves().first) s.name],
      ['Recém-importados'],
    );
  });

  test('a choice made on another device beats a newer automatic shelf',
      () async {
    await tick();
    await a.booksDao.moveBookToNewShelf('book', 'Escolhida');
    await tick();
    // B categorizes later, which touches the book without queueing it.
    await b.curatorDao.applyAutoTagsAndShelves(
      bookId: 'book',
      tags: const ['tema'],
      shelfAssignments: const [
        AiShelfAssignment(shelfId: 'shelf_ai_x', shelfName: 'Tema', confidence: 1),
      ],
    );
    await sync(a, b);
    expect(await shelfOf(b), 'Escolhida');
  });

  test('bundles from older versions leave shelves untouched', () async {
    await a.booksDao.moveBookToNewShelf('book', 'Local');
    final book = (await b.booksDao.findById('book'))!;
    await b.syncDao.applyRemoteDeltaBundle(
      SyncDeltaBundle(
        deviceId: 'old',
        createdAtMs: 1,
        books: [
          SyncBookDto(
            id: book.id,
            title: 'Título novo',
            fileHash: book.fileHash,
            spineColorHex: book.spineColorHex,
            pageCount: book.pageCount,
            readingStatus: book.readingStatus,
            addedAt: book.addedAt,
            updatedAt: book.updatedAt + 1000,
          ),
        ],
      ),
    );
    expect((await b.booksDao.findById('book'))!.title, 'Título novo');
    expect(await shelfOf(b), 'Recém-importados');
  });
}
