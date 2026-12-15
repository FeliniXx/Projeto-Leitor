import 'dart:convert';

import 'package:drift/drift.dart';

import '../app_database.dart';
import '../tables/tables.dart';
import 'books_dao.dart';

part 'curator_dao.g.dart';

/// Assignment of a book to an AI-curated thematic shelf.
class AiShelfAssignment {
  const AiShelfAssignment({
    required this.shelfId,
    required this.shelfName,
    required this.confidence,
  });

  final String shelfId;
  final String shelfName;
  final double confidence;
}

@DriftAccessor(
  tables: [
    Books,
    Shelves,
    BookShelves,
    BookTags,
    CuratorProfiles,
    SyncQueueEntries,
  ],
)
class CuratorDao extends DatabaseAccessor<AppDatabase> with _$CuratorDaoMixin {
  CuratorDao(super.db);

  Stream<CuratorProfile?> watchProfile() {
    return (select(curatorProfiles)..where((t) => t.id.equals('default')))
        .watchSingleOrNull();
  }

  Future<CuratorProfile?> getProfile() {
    return (select(curatorProfiles)..where((t) => t.id.equals('default')))
        .getSingleOrNull();
  }

  Future<void> updateProfile({
    required String name,
    required String avatarConfigJson,
    required String voiceTone,
  }) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    await into(curatorProfiles).insertOnConflictUpdate(
      CuratorProfilesCompanion(
        id: const Value('default'),
        name: Value(name.trim().isEmpty ? 'Curador' : name.trim()),
        avatarConfigJson: Value(avatarConfigJson),
        voiceTone: Value(voiceTone),
        updatedAt: Value(now),
      ),
    );
  }

  Stream<List<BookTag>> watchBookTags(String bookId) {
    return (select(bookTags)..where((t) => t.bookId.equals(bookId))).watch();
  }

  Future<List<BookTag>> getBookTags(String bookId) {
    return (select(bookTags)..where((t) => t.bookId.equals(bookId))).get();
  }

  /// Persists AI-generated tags, creates/updates thematic shelves, links the book,
  /// optionally updates `aiSummary` / `indexingStatus`, and moves the book out of
  /// `shelf_inbox` when at least one thematic shelf is assigned. A shelf chosen
  /// by the user is left alone.
  Future<void> applyAutoTagsAndShelves({
    required String bookId,
    required List<String> tags,
    required List<AiShelfAssignment> shelfAssignments,
    String? aiSummary,
    bool markAiDone = true,
  }) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    await transaction(() async {
      // Replace prior AI tags while preserving user-defined tags.
      await (delete(bookTags)
            ..where((t) => t.bookId.equals(bookId) & t.source.equals('ai')))
          .go();

      for (final rawTag in tags) {
        final clean = rawTag.trim();
        if (clean.isEmpty) continue;
        await into(bookTags).insert(
          BookTagsCompanion.insert(
            bookId: bookId,
            tag: clean,
            source: 'ai',
          ),
          mode: InsertMode.insertOrIgnore,
        );
      }

      final links = await (select(bookShelves)
            ..where((t) => t.bookId.equals(bookId)))
          .get();
      final chosenByUser = links
          .any((l) => l.confidence >= BooksDao.manualShelfConfidence);

      if (shelfAssignments.isNotEmpty && !chosenByUser) {
        // Remove inbox link once AI categorizes into thematic shelves.
        await (delete(bookShelves)
              ..where(
                (t) => t.bookId.equals(bookId) & t.shelfId.equals('shelf_inbox'),
              ))
            .go();

        for (final assignment in shelfAssignments) {
          await into(shelves).insert(
            ShelvesCompanion.insert(
              id: assignment.shelfId,
              name: assignment.shelfName,
              isAiGenerated: const Value(true),
              sortOrder: const Value(10),
              updatedAt: now,
            ),
            mode: InsertMode.insertOrIgnore,
          );

          await into(bookShelves).insertOnConflictUpdate(
            BookShelvesCompanion.insert(
              bookId: bookId,
              shelfId: assignment.shelfId,
              confidence: Value(assignment.confidence.clamp(0.0, 1.0)),
            ),
          );
        }
      }

      await (update(books)..where((t) => t.id.equals(bookId))).write(
        BooksCompanion(
          aiSummary: aiSummary != null ? Value(aiSummary) : const Value.absent(),
          indexingStatus: markAiDone
              ? Value(IndexingStatus.aiDone.storageValue)
              : const Value.absent(),
          updatedAt: Value(now),
        ),
      );
    });
  }

  /// Enqueues an offline AI enrichment job in `sync_queue` when remote LLM
  /// enrichment is deferred until connectivity returns.
  Future<void> enqueueAiEnrichment(String bookId) async {
    final existing = await (select(syncQueueEntries)
          ..where(
            (t) =>
                t.entityType.equals('ai_enrich') & t.entityId.equals(bookId),
          ))
        .get();
    if (existing.isNotEmpty) return;

    final now = DateTime.now().millisecondsSinceEpoch;
    await into(syncQueueEntries).insert(
      SyncQueueEntriesCompanion.insert(
        entityType: 'ai_enrich',
        entityId: bookId,
        operation: 'upsert',
        payloadJson: jsonEncode({'book_id': bookId, 'queued_at': now}),
        createdAt: now,
      ),
    );
  }

  Future<List<SyncQueueEntry>> getPendingAiEnrichments() {
    return (select(syncQueueEntries)
          ..where((t) => t.entityType.equals('ai_enrich'))
          ..orderBy([(t) => OrderingTerm.asc(t.createdAt)]))
        .get();
  }

  /// Watches the count of queued `ai_enrich` jobs waiting for cloud LLM refinement.
  Stream<int> watchPendingAiEnrichmentCount() {
    return (select(syncQueueEntries)
          ..where((t) => t.entityType.equals('ai_enrich')))
        .watch()
        .map((rows) => rows.length);
  }

  Future<void> completeAiEnrichmentJob(int queueEntryId) {
    return (delete(syncQueueEntries)
          ..where((t) => t.id.equals(queueEntryId)))
        .go();
  }

  Future<void> recordAiEnrichmentError(int queueEntryId, String error) async {
    final current = await (select(syncQueueEntries)
          ..where((t) => t.id.equals(queueEntryId)))
        .getSingleOrNull();
    if (current == null) return;
    await (update(syncQueueEntries)..where((t) => t.id.equals(queueEntryId)))
        .write(
      SyncQueueEntriesCompanion(
        retryCount: Value(current.retryCount + 1),
        lastError: Value(error),
      ),
    );
  }
}
