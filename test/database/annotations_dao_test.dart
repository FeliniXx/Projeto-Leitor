import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:projeto_leitor/core/database/app_database.dart';
import 'package:projeto_leitor/core/database/tables/tables.dart';

void main() {
  late AppDatabase db;

  setUp(() async {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    final now = DateTime.now().millisecondsSinceEpoch;
    await db.booksDao.insertImportedBook(
      book: BooksCompanion.insert(
        id: 'book-ann',
        title: 'Livro Teste Anotações',
        fileHash: 'hash-ann-1',
        spineColorHex: '#7F3F2B',
        pageCount: const Value(50),
        addedAt: now,
        updatedAt: now,
      ),
    );
  });

  tearDown(() async {
    await db.close();
  });

  test('inserts, streams, intersects-deletes, and soft-deletes annotations', () async {
    final now = DateTime.now().millisecondsSinceEpoch;

    await db.annotationsDao.insertAnnotation(
      AnnotationsCompanion.insert(
        id: 'ann-1',
        bookId: 'book-ann',
        pageNumber: 3,
        kind: AnnotationKind.magneticHighlight.storageValue,
        colorHex: '#FFE066',
        strokeWidth: 12.0,
        opacity: const Value(0.36),
        geometryJson: '{"v":1,"type":"magnetic_highlight","rects":[]}',
        boundsMinX: 0.1,
        boundsMinY: 0.2,
        boundsMaxX: 0.5,
        boundsMaxY: 0.25,
        extractedText: const Value('Trecho importante'),
        createdAt: now,
        updatedAt: now,
      ),
    );

    await db.annotationsDao.insertAnnotation(
      AnnotationsCompanion.insert(
        id: 'ann-2',
        bookId: 'book-ann',
        pageNumber: 3,
        kind: AnnotationKind.freehandInk.storageValue,
        colorHex: '#1E293B',
        strokeWidth: 2.5,
        geometryJson: '{"v":1,"type":"freehand_ink","pts":[]}',
        boundsMinX: 0.7,
        boundsMinY: 0.7,
        boundsMaxX: 0.9,
        boundsMaxY: 0.85,
        createdAt: now + 1,
        updatedAt: now + 1,
      ),
    );

    final initialPage3 =
        await db.annotationsDao.watchPageAnnotations('book-ann', 3).first;
    expect(initialPage3, hasLength(2));
    expect(initialPage3.first.extractedText, 'Trecho importante');

    // Erase only around ann-2 (bottom right)
    final erased = await db.annotationsDao.softDeleteAnnotationsIntersecting(
      bookId: 'book-ann',
      pageNumber: 3,
      minX: 0.72,
      minY: 0.72,
      maxX: 0.76,
      maxY: 0.76,
    );
    expect(erased, equals(1));

    final afterErase =
        await db.annotationsDao.watchPageAnnotations('book-ann', 3).first;
    expect(afterErase.map((a) => a.id), equals(['ann-1']));

    await db.annotationsDao.softDeleteAnnotation('ann-1');
    final afterDeleteAll =
        await db.annotationsDao.watchPageAnnotations('book-ann', 3).first;
    expect(afterDeleteAll, isEmpty);
  });

  test('inserts, updates content/clamped position, and soft-deletes sticky notes',
      () async {
    final now = DateTime.now().millisecondsSinceEpoch;

    await db.annotationsDao.insertStickyNote(
      StickyNotesCompanion.insert(
        id: 'note-1',
        bookId: 'book-ann',
        pageNumber: 5,
        relX: 0.35,
        relY: 0.42,
        colorHex: '#FFF3A8',
        content: 'Revisar argumento do autor',
        createdAt: now,
        updatedAt: now,
      ),
    );

    var notes = await db.annotationsDao.watchPageStickyNotes('book-ann', 5).first;
    expect(notes, hasLength(1));
    expect(notes.first.relX, closeTo(0.35, 1e-6));

    await db.annotationsDao.updateStickyNoteContent('note-1', 'Texto atualizado');
    await db.annotationsDao.updateStickyNotePosition('note-1', 1.4, -0.2);

    notes = await db.annotationsDao.watchPageStickyNotes('book-ann', 5).first;
    expect(notes.first.content, 'Texto atualizado');
    expect(notes.first.relX, 1.0);
    expect(notes.first.relY, 0.0);

    await db.annotationsDao.softDeleteStickyNote('note-1');
    notes = await db.annotationsDao.watchPageStickyNotes('book-ann', 5).first;
    expect(notes, isEmpty);
  });

  test('compacts sticky note mutations and prunes legacy queue duplicates',
      () async {
    final now = DateTime.now().millisecondsSinceEpoch;

    await db.annotationsDao.insertStickyNote(
      StickyNotesCompanion.insert(
        id: 'note-compact',
        bookId: 'book-ann',
        pageNumber: 2,
        relX: 0.2,
        relY: 0.2,
        colorHex: '#FFF3A8',
        content: 'Inicial',
        createdAt: now,
        updatedAt: now,
      ),
    );
    await db.annotationsDao.updateStickyNoteContent('note-compact', 'Editado');
    await db.annotationsDao.updateStickyNotePosition('note-compact', 0.6, 0.7);
    await db.annotationsDao.softDeleteStickyNote('note-compact');

    final compacted = await (db.select(db.syncQueueEntries)
          ..where(
            (t) =>
                t.entityType.equals('sticky_note') &
                t.entityId.equals('note-compact'),
          ))
        .get();
    expect(compacted, hasLength(1));
    expect(compacted.single.operation, equals('delete'));

    // Simulate legacy pre-compaction duplicates and run SyncDao.compactQueue().
    await db.into(db.syncQueueEntries).insert(
          SyncQueueEntriesCompanion.insert(
            entityType: 'annotation',
            entityId: 'ann-dup',
            operation: 'create',
            payloadJson: '{"id":"ann-dup"}',
            createdAt: now,
          ),
        );
    await db.into(db.syncQueueEntries).insert(
          SyncQueueEntriesCompanion.insert(
            entityType: 'annotation',
            entityId: 'ann-dup',
            operation: 'delete',
            payloadJson: '{"id":"ann-dup","deleted_at":$now}',
            createdAt: now + 1,
          ),
        );

    final pruned = await db.syncDao.compactQueue();
    expect(pruned, equals(1));

    final remainingDup = await (db.select(db.syncQueueEntries)
          ..where(
            (t) =>
                t.entityType.equals('annotation') &
                t.entityId.equals('ann-dup'),
          ))
        .get();
    expect(remainingDup, hasLength(1));
    expect(remainingDup.single.operation, equals('delete'));
  });
}
