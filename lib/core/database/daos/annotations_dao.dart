import 'package:drift/drift.dart';

import '../app_database.dart';
import '../tables/tables.dart';
import 'sync_queue_compactor.dart';

part 'annotations_dao.g.dart';

/// Handwriting on one page, without loading the stroke geometry.
typedef InkPageSummary = ({int pageNumber, int strokeCount, int createdAt});

@DriftAccessor(tables: [Annotations, StickyNotes, SyncQueueEntries])
class AnnotationsDao extends DatabaseAccessor<AppDatabase>
    with _$AnnotationsDaoMixin {
  AnnotationsDao(super.db);

  /// Watch active annotations for a specific book and page.
  Stream<List<Annotation>> watchPageAnnotations(String bookId, int pageNumber) {
    return (select(annotations)
          ..where((tbl) =>
              tbl.bookId.equals(bookId) &
              tbl.pageNumber.equals(pageNumber) &
              tbl.deletedAt.isNull())
          ..orderBy([(tbl) => OrderingTerm.asc(tbl.createdAt)]))
        .watch();
  }

  /// Watch active sticky notes for a specific book and page.
  Stream<List<StickyNote>> watchPageStickyNotes(String bookId, int pageNumber) {
    return (select(stickyNotes)
          ..where((tbl) =>
              tbl.bookId.equals(bookId) &
              tbl.pageNumber.equals(pageNumber) &
              tbl.deletedAt.isNull())
          ..orderBy([(tbl) => OrderingTerm.asc(tbl.createdAt)]))
        .watch();
  }

  /// Watch every active text highlight of a book, ordered by page.
  Stream<List<Annotation>> watchBookHighlights(String bookId) {
    return (select(annotations)
          ..where((tbl) =>
              tbl.bookId.equals(bookId) &
              tbl.kind.equals(AnnotationKind.magneticHighlight.storageValue) &
              tbl.deletedAt.isNull())
          ..orderBy([
            (tbl) => OrderingTerm.asc(tbl.pageNumber),
            (tbl) => OrderingTerm.asc(tbl.createdAt),
          ]))
        .watch();
  }

  /// Watch every active sticky note of a book, ordered by page.
  Stream<List<StickyNote>> watchBookStickyNotes(String bookId) {
    return (select(stickyNotes)
          ..where((tbl) => tbl.bookId.equals(bookId) & tbl.deletedAt.isNull())
          ..orderBy([
            (tbl) => OrderingTerm.asc(tbl.pageNumber),
            (tbl) => OrderingTerm.asc(tbl.createdAt),
          ]))
        .watch();
  }

  /// Watch which pages of a book have handwriting and how many strokes each.
  Stream<List<InkPageSummary>> watchBookInkPages(String bookId) {
    final strokes = annotations.id.count();
    final firstCreated = annotations.createdAt.min();
    final query = selectOnly(annotations)
      ..addColumns([annotations.pageNumber, strokes, firstCreated])
      ..where(annotations.bookId.equals(bookId) &
          annotations.kind.equals(AnnotationKind.freehandInk.storageValue) &
          annotations.deletedAt.isNull())
      ..groupBy([annotations.pageNumber])
      ..orderBy([OrderingTerm.asc(annotations.pageNumber)]);
    return query
        .map(
          (row) => (
            pageNumber: row.read(annotations.pageNumber)!,
            strokeCount: row.read(strokes)!,
            createdAt: row.read(firstCreated)!,
          ),
        )
        .watch();
  }

  /// Soft deletes all handwriting on a page, keeping highlights and notes.
  Future<void> softDeleteInkOnPage(String bookId, int pageNumber) {
    return transaction(() async {
      final strokes = await (select(annotations)
            ..where((tbl) =>
                tbl.bookId.equals(bookId) &
                tbl.pageNumber.equals(pageNumber) &
                tbl.kind.equals(AnnotationKind.freehandInk.storageValue) &
                tbl.deletedAt.isNull()))
          .get();
      for (final stroke in strokes) {
        await softDeleteAnnotation(stroke.id);
      }
    });
  }

  /// Inserts a new annotation and enqueues sync.
  Future<void> insertAnnotation(AnnotationsCompanion companion) {
    return transaction(() async {
      await into(annotations).insert(companion);
      await _enqueueSync(
        entityType: 'annotation',
        entityId: companion.id.value,
        operation: 'create',
        payload: {
          'id': companion.id.value,
          'book_id': companion.bookId.value,
          'page_number': companion.pageNumber.value,
          'kind': companion.kind.value,
          'color_hex': companion.colorHex.value,
          'stroke_width': companion.strokeWidth.value,
          'opacity': companion.opacity.present ? companion.opacity.value : 1.0,
          'geometry_json': companion.geometryJson.value,
          'extracted_text': companion.extractedText.present
              ? companion.extractedText.value
              : null,
        },
      );
    });
  }

  /// Soft deletes an annotation by ID.
  Future<void> softDeleteAnnotation(String id) {
    final now = DateTime.now().millisecondsSinceEpoch;
    return transaction(() async {
      await (update(annotations)..where((tbl) => tbl.id.equals(id))).write(
        AnnotationsCompanion(
          deletedAt: Value(now),
          updatedAt: Value(now),
        ),
      );
      await _enqueueSync(
        entityType: 'annotation',
        entityId: id,
        operation: 'delete',
        payload: {'id': id, 'deleted_at': now},
      );
    });
  }

  /// Soft deletes all annotations on a page whose bounding box intersects
  /// the normalized [eraserBounds] `[0,1]×[0,1]`. Returns count removed.
  Future<int> softDeleteAnnotationsIntersecting({
    required String bookId,
    required int pageNumber,
    required double minX,
    required double minY,
    required double maxX,
    required double maxY,
  }) {
    final now = DateTime.now().millisecondsSinceEpoch;
    return transaction(() async {
      final hits = await (select(annotations)
            ..where((tbl) =>
                tbl.bookId.equals(bookId) &
                tbl.pageNumber.equals(pageNumber) &
                tbl.deletedAt.isNull() &
                tbl.boundsMaxX.isBiggerOrEqualValue(minX) &
                tbl.boundsMinX.isSmallerOrEqualValue(maxX) &
                tbl.boundsMaxY.isBiggerOrEqualValue(minY) &
                tbl.boundsMinY.isSmallerOrEqualValue(maxY)))
          .get();

      for (final item in hits) {
        await (update(annotations)..where((tbl) => tbl.id.equals(item.id))).write(
          AnnotationsCompanion(
            deletedAt: Value(now),
            updatedAt: Value(now),
          ),
        );
        await _enqueueSync(
          entityType: 'annotation',
          entityId: item.id,
          operation: 'delete',
          payload: {'id': item.id, 'deleted_at': now},
        );
      }
      return hits.length;
    });
  }

  /// Inserts a sticky note and enqueues sync.
  Future<void> insertStickyNote(StickyNotesCompanion companion) {
    return transaction(() async {
      await into(stickyNotes).insert(companion);
      await _enqueueSync(
        entityType: 'sticky_note',
        entityId: companion.id.value,
        operation: 'create',
        payload: {
          'id': companion.id.value,
          'book_id': companion.bookId.value,
          'page_number': companion.pageNumber.value,
          'anchor_annotation_id': companion.anchorAnnotationId.present
              ? companion.anchorAnnotationId.value
              : null,
          'rel_x': companion.relX.value,
          'rel_y': companion.relY.value,
          'color_hex': companion.colorHex.value,
          'content': companion.content.value,
        },
      );
    });
  }

  /// Updates sticky note text content.
  Future<void> updateStickyNoteContent(String id, String content) {
    final now = DateTime.now().millisecondsSinceEpoch;
    return transaction(() async {
      await (update(stickyNotes)..where((tbl) => tbl.id.equals(id))).write(
        StickyNotesCompanion(
          content: Value(content),
          updatedAt: Value(now),
        ),
      );
      await _enqueueSync(
        entityType: 'sticky_note',
        entityId: id,
        operation: 'update',
        payload: {'id': id, 'content': content, 'updated_at': now},
      );
    });
  }

  /// Updates sticky note normalized coordinates on the page.
  Future<void> updateStickyNotePosition(String id, double relX, double relY) {
    final now = DateTime.now().millisecondsSinceEpoch;
    return transaction(() async {
      await (update(stickyNotes)..where((tbl) => tbl.id.equals(id))).write(
        StickyNotesCompanion(
          relX: Value(relX.clamp(0.0, 1.0)),
          relY: Value(relY.clamp(0.0, 1.0)),
          updatedAt: Value(now),
        ),
      );
      await _enqueueSync(
        entityType: 'sticky_note',
        entityId: id,
        operation: 'update',
        payload: {
          'id': id,
          'rel_x': relX.clamp(0.0, 1.0),
          'rel_y': relY.clamp(0.0, 1.0),
          'updated_at': now,
        },
      );
    });
  }

  /// Soft deletes a sticky note by ID.
  Future<void> softDeleteStickyNote(String id) {
    final now = DateTime.now().millisecondsSinceEpoch;
    return transaction(() async {
      await (update(stickyNotes)..where((tbl) => tbl.id.equals(id))).write(
        StickyNotesCompanion(
          deletedAt: Value(now),
          updatedAt: Value(now),
        ),
      );
      await _enqueueSync(
        entityType: 'sticky_note',
        entityId: id,
        operation: 'delete',
        payload: {'id': id, 'deleted_at': now},
      );
    });
  }

  Future<void> _enqueueSync({
    required String entityType,
    required String entityId,
    required String operation,
    required Map<String, Object?> payload,
  }) {
    return enqueueCompactedSyncEntry(
      db: attachedDatabase,
      entityType: entityType,
      entityId: entityId,
      operation: operation,
      payload: payload,
      nowMs: DateTime.now().millisecondsSinceEpoch,
    );
  }
}
