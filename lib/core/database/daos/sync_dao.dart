import 'package:drift/drift.dart';

import '../../../features/sync/domain/sync_delta_bundle.dart';
import '../app_database.dart';
import '../tables/tables.dart';
import 'books_dao.dart';

part 'sync_dao.g.dart';

@DriftAccessor(
  tables: [
    Books,
    ReadingProgresses,
    Annotations,
    StickyNotes,
    Bookmarks,
    SyncQueueEntries,
  ],
)
class SyncDao extends DatabaseAccessor<AppDatabase> with _$SyncDaoMixin {
  SyncDao(super.db);

  /// Pending cloud-sync queue entries (excludes local `ai_enrich` jobs).
  Future<List<SyncQueueEntry>> getPendingCloudEntries({int limit = 100}) {
    return (select(syncQueueEntries)
          ..where((t) => t.entityType.equals('ai_enrich').not())
          ..orderBy([(t) => OrderingTerm.asc(t.createdAt)])
          ..limit(limit))
        .get();
  }

  Stream<int> watchPendingCloudCount() {
    final count = syncQueueEntries.id.count();
    final query = selectOnly(syncQueueEntries)
      ..addColumns([count])
      ..where(syncQueueEntries.entityType.equals('ai_enrich').not());
    return query.watchSingle().map((row) => row.read(count) ?? 0);
  }

  Future<void> deleteQueueEntries(List<int> ids) async {
    if (ids.isEmpty) return;
    await (delete(syncQueueEntries)..where((t) => t.id.isIn(ids))).go();
  }

  /// Deduplicates pre-existing redundant rows in `sync_queue_entries`, keeping
  /// only the newest entry (`MAX(id)`) per `(entity_type, entity_id)` pair.
  /// Returns the number of pruned duplicate rows.
  Future<int> compactQueue() {
    return customUpdate(
      'DELETE FROM sync_queue_entries '
      'WHERE id NOT IN ('
      '  SELECT MAX(id) FROM sync_queue_entries GROUP BY entity_type, entity_id'
      ')',
      updates: {syncQueueEntries},
      updateKind: UpdateKind.delete,
    );
  }

  Future<void> recordQueueFailure(List<int> ids, String error) async {
    if (ids.isEmpty) return;
    await transaction(() async {
      for (final id in ids) {
        final existing = await (select(syncQueueEntries)
              ..where((t) => t.id.equals(id)))
            .getSingleOrNull();
        if (existing == null) continue;
        await (update(syncQueueEntries)..where((t) => t.id.equals(id))).write(
          SyncQueueEntriesCompanion(
            retryCount: Value(existing.retryCount + 1),
            lastError: Value(error),
          ),
        );
      }
    });
  }

  /// Exports authoritative records referenced by [entries] into a compact delta bundle.
  Future<SyncDeltaBundle> exportDeltaBundle({
    required String deviceId,
    required List<SyncQueueEntry> entries,
    int? createdAtMs,
  }) async {
    final bookIds = <String>{};
    final progressIds = <String>{};
    final annotationIds = <String>{};
    final stickyNoteIds = <String>{};
    final bookmarkIds = <String>{};
    final shelfIds = <String>{};

    for (final entry in entries) {
      switch (entry.entityType) {
        case 'book':
          bookIds.add(entry.entityId);
        case 'progress':
          progressIds.add(entry.entityId);
        case 'annotation':
          annotationIds.add(entry.entityId);
        case 'sticky_note':
          stickyNoteIds.add(entry.entityId);
        case 'bookmark':
          bookmarkIds.add(entry.entityId);
        case 'shelf':
          shelfIds.add(entry.entityId);
      }
    }

    final bookRows = bookIds.isEmpty
        ? const <Book>[]
        : await (select(books)..where((t) => t.id.isIn(bookIds))).get();
    final progressRows = progressIds.isEmpty
        ? const <ReadingProgress>[]
        : await (select(readingProgresses)
              ..where((t) => t.bookId.isIn(progressIds)))
            .get();
    final annotationRows = annotationIds.isEmpty
        ? const <Annotation>[]
        : await (select(annotations)..where((t) => t.id.isIn(annotationIds)))
            .get();
    final noteRows = stickyNoteIds.isEmpty
        ? const <StickyNote>[]
        : await (select(stickyNotes)..where((t) => t.id.isIn(stickyNoteIds)))
            .get();
    final bookmarkRows = bookmarkIds.isEmpty
        ? const <Bookmark>[]
        : await (select(bookmarks)..where((t) => t.id.isIn(bookmarkIds)))
            .get();

    final shelfLinks = bookIds.isEmpty
        ? const <BookShelf>[]
        : await (select(attachedDatabase.bookShelves)
              ..where((t) => t.bookId.isIn(bookIds)))
            .get();
    // Shelves a book sits on travel with it, so the receiver can place it.
    shelfIds.addAll(shelfLinks.map((link) => link.shelfId));
    final shelfRows = shelfIds.isEmpty
        ? const <Shelf>[]
        : await (select(attachedDatabase.shelves)
              ..where((t) => t.id.isIn(shelfIds)))
            .get();

    return SyncDeltaBundle(
      deviceId: deviceId,
      createdAtMs: createdAtMs ?? DateTime.now().millisecondsSinceEpoch,
      books: bookRows
          .map(
            (b) => SyncBookDto(
              id: b.id,
              title: b.title,
              author: b.author,
              fileHash: b.fileHash,
              spineColorHex: b.spineColorHex,
              pageCount: b.pageCount,
              readingStatus: b.readingStatus,
              aiSummary: b.aiSummary,
              cloudProvider: b.cloudProvider,
              cloudFileId: b.cloudFileId,
              seriesName: b.seriesName,
              seriesIndex: b.seriesIndex,
              isFavorite: b.isFavorite,
              isToRead: b.isToRead,
              preferredTtsLanguage: b.preferredTtsLanguage,
              addedAt: b.addedAt,
              updatedAt: b.updatedAt,
              deletedAt: b.deletedAt,
              shelves: [
                for (final link in shelfLinks)
                  if (link.bookId == b.id)
                    SyncShelfLinkDto(
                      shelfId: link.shelfId,
                      confidence: link.confidence,
                    ),
              ],
            ),
          )
          .toList(growable: false),
      progresses: progressRows
          .map(
            (p) => SyncProgressDto(
              bookId: p.bookId,
              currentPage: p.currentPage,
              furthestPage: p.furthestPage,
              totalReadingSeconds: p.totalReadingSeconds,
              lastTtsPage: p.lastTtsPage,
              lastTtsSegmentIndex: p.lastTtsSegmentIndex,
              lastReadAt: p.lastReadAt,
              updatedAt: p.updatedAt,
            ),
          )
          .toList(growable: false),
      annotations: annotationRows
          .map(
            (a) => SyncAnnotationDto(
              id: a.id,
              bookId: a.bookId,
              pageNumber: a.pageNumber,
              kind: a.kind,
              colorHex: a.colorHex,
              strokeWidth: a.strokeWidth,
              opacity: a.opacity,
              geometryJson: a.geometryJson,
              boundsMinX: a.boundsMinX,
              boundsMinY: a.boundsMinY,
              boundsMaxX: a.boundsMaxX,
              boundsMaxY: a.boundsMaxY,
              extractedText: a.extractedText,
              createdAt: a.createdAt,
              updatedAt: a.updatedAt,
              deletedAt: a.deletedAt,
            ),
          )
          .toList(growable: false),
      stickyNotes: noteRows
          .map(
            (n) => SyncStickyNoteDto(
              id: n.id,
              bookId: n.bookId,
              pageNumber: n.pageNumber,
              anchorAnnotationId: n.anchorAnnotationId,
              relX: n.relX,
              relY: n.relY,
              colorHex: n.colorHex,
              content: n.content,
              createdAt: n.createdAt,
              updatedAt: n.updatedAt,
              deletedAt: n.deletedAt,
            ),
          )
          .toList(growable: false),
      bookmarks: bookmarkRows
          .map(
            (bm) => SyncBookmarkDto(
              id: bm.id,
              bookId: bm.bookId,
              pageNumber: bm.pageNumber,
              label: bm.label,
              note: bm.note,
              createdAt: bm.createdAt,
              updatedAt: bm.updatedAt,
              deletedAt: bm.deletedAt,
            ),
          )
          .toList(growable: false),
      shelves: [
        for (final s in shelfRows)
          SyncShelfDto(
            id: s.id,
            name: s.name,
            isAiGenerated: s.isAiGenerated,
            sortOrder: s.sortOrder,
            updatedAt: s.updatedAt,
          ),
      ],
    );
  }

  /// Places a synced book on its remote shelves. A shelf the user picked wins
  /// over automatic categorization; otherwise the newer side wins.
  Future<void> _mergeShelfLinks(SyncBookDto remote, Book? localBefore) async {
    final remoteLinks = remote.shelves;
    if (remoteLinks == null) return;
    final linksTable = attachedDatabase.bookShelves;
    final local = await (select(books)..where((t) => t.id.equals(remote.id)))
        .getSingleOrNull();
    if (local == null) return;

    final current = await (select(linksTable)
          ..where((t) => t.bookId.equals(remote.id)))
        .get();
    bool isManual(double c) => c >= BooksDao.manualShelfConfidence;
    final remoteManual = remoteLinks.any((l) => isManual(l.confidence));
    final localManual = current.any((l) => isManual(l.confidence));
    final remoteIsNewer =
        localBefore == null || remote.updatedAt > localBefore.updatedAt;
    final takeRemote = remoteManual == localManual ? remoteIsNewer : remoteManual;
    if (!takeRemote || remoteLinks.isEmpty) return;

    final known = {
      for (final s in await select(attachedDatabase.shelves).get()) s.id,
    };
    final usable = remoteLinks.where((l) => known.contains(l.shelfId));
    if (usable.isEmpty) return;

    await (delete(linksTable)..where((t) => t.bookId.equals(remote.id))).go();
    for (final link in usable) {
      await into(linksTable).insert(
        BookShelvesCompanion.insert(
          bookId: remote.id,
          shelfId: link.shelfId,
          confidence: Value(link.confidence),
        ),
        mode: InsertMode.insertOrReplace,
      );
    }
    await attachedDatabase.booksDao
        .dropShelvesIfEmpty(current.map((l) => l.shelfId));
  }

  /// Merges a remote [SyncDeltaBundle] using lossless offline-first conflict rules:
  /// - Books, Annotations & StickyNotes: per-UUID Last-Write-Wins (`updatedAt`)
  ///   with tombstone (`deletedAt`) preservation so simultaneous annotations on
  ///   different pages/UUIDs never overwrite each other.
  /// - ReadingProgress: `max(furthestPage)`, `max(totalReadingSeconds)`, and
  ///   `currentPage` from the record with the newest `lastReadAt`.
  Future<SyncMergeReport> applyRemoteDeltaBundle(SyncDeltaBundle bundle) async {
    var booksMerged = 0;
    var progressesMerged = 0;
    var annotationsMerged = 0;
    var stickyNotesMerged = 0;
    var bookmarksMerged = 0;
    var shelvesMerged = 0;
    final shelvesTable = attachedDatabase.shelves;

    await transaction(() async {
      // 0. Shelves (LWW on name), before books are placed on them.
      for (final remote in bundle.shelves) {
        final local = await (select(shelvesTable)
              ..where((t) => t.id.equals(remote.id)))
            .getSingleOrNull();
        if (local == null) {
          await into(shelvesTable).insert(
            ShelvesCompanion.insert(
              id: remote.id,
              name: remote.name,
              isAiGenerated: Value(remote.isAiGenerated),
              sortOrder: Value(remote.sortOrder),
              updatedAt: remote.updatedAt,
            ),
          );
          shelvesMerged++;
        } else if (remote.updatedAt > local.updatedAt) {
          await (update(shelvesTable)..where((t) => t.id.equals(remote.id)))
              .write(
            ShelvesCompanion(
              name: Value(remote.name),
              sortOrder: Value(remote.sortOrder),
              updatedAt: Value(remote.updatedAt),
            ),
          );
          shelvesMerged++;
        }
      }

      // 1. Books (LWW + active fileHash deduplication)
      for (final remote in bundle.books) {
        final localById = await (select(books)
              ..where((t) => t.id.equals(remote.id)))
            .getSingleOrNull();

        if (localById == null) {
          // If another device imported the exact same fileHash under a different UUID,
          // avoid violating idx_books_active_file_hash.
          final localByHash = remote.deletedAt == null
              ? await (select(books)
                    ..where(
                      (t) =>
                          t.fileHash.equals(remote.fileHash) &
                          t.deletedAt.isNull(),
                    ))
                  .getSingleOrNull()
              : null;
          if (localByHash != null) continue;

          await into(books).insert(
            BooksCompanion.insert(
              id: remote.id,
              title: remote.title,
              author: Value(remote.author),
              fileHash: remote.fileHash,
              spineColorHex: remote.spineColorHex,
              pageCount: Value(remote.pageCount),
              readingStatus: Value(remote.readingStatus),
              aiSummary: Value(remote.aiSummary),
              cloudProvider: Value(remote.cloudProvider),
              cloudFileId: Value(remote.cloudFileId),
              seriesName: Value(remote.seriesName),
              seriesIndex: Value(remote.seriesIndex),
              isFavorite: Value(remote.isFavorite),
              isToRead: Value(remote.isToRead),
              preferredTtsLanguage: Value(remote.preferredTtsLanguage),
              isDownloaded: const Value(false),
              addedAt: remote.addedAt,
              updatedAt: remote.updatedAt,
              deletedAt: Value(remote.deletedAt),
            ),
          );
          booksMerged++;
        } else if (remote.updatedAt > localById.updatedAt) {
          await (update(books)..where((t) => t.id.equals(remote.id))).write(
            BooksCompanion(
              title: Value(remote.title),
              author: Value(remote.author),
              spineColorHex: Value(remote.spineColorHex),
              pageCount: Value(remote.pageCount),
              readingStatus: Value(remote.readingStatus),
              aiSummary: Value(remote.aiSummary),
              cloudProvider: Value(remote.cloudProvider),
              cloudFileId: Value(remote.cloudFileId),
              seriesName: Value(remote.seriesName),
              seriesIndex: Value(remote.seriesIndex),
              isFavorite: Value(remote.isFavorite),
              isToRead: Value(remote.isToRead),
              preferredTtsLanguage: Value(remote.preferredTtsLanguage),
              updatedAt: Value(remote.updatedAt),
              deletedAt: Value(remote.deletedAt),
            ),
          );
          booksMerged++;
        }
        await _mergeShelfLinks(remote, localById);
      }

      // 2. Reading progress (max furthestPage & totalReadingSeconds + newest lastReadAt currentPage + TTS sync)
      for (final remote in bundle.progresses) {
        final bookExists = await (select(books)
              ..where((t) => t.id.equals(remote.bookId)))
            .getSingleOrNull();
        if (bookExists == null) continue;

        final local = await (select(readingProgresses)
              ..where((t) => t.bookId.equals(remote.bookId)))
            .getSingleOrNull();

        if (local == null) {
          await into(readingProgresses).insert(
            ReadingProgressesCompanion.insert(
              bookId: remote.bookId,
              currentPage: Value(remote.currentPage),
              furthestPage: Value(remote.furthestPage),
              totalReadingSeconds: Value(remote.totalReadingSeconds),
              lastTtsPage: Value(remote.lastTtsPage),
              lastTtsSegmentIndex: Value(remote.lastTtsSegmentIndex),
              lastReadAt: remote.lastReadAt,
              updatedAt: remote.updatedAt,
            ),
          );
          progressesMerged++;
        } else {
          final mergedFurthest = remote.furthestPage > local.furthestPage
              ? remote.furthestPage
              : local.furthestPage;
          final mergedSeconds =
              remote.totalReadingSeconds > local.totalReadingSeconds
                  ? remote.totalReadingSeconds
                  : local.totalReadingSeconds;
          final remoteIsMoreRecent = remote.lastReadAt > local.lastReadAt;
          final mergedCurrent =
              remoteIsMoreRecent ? remote.currentPage : local.currentPage;
          final mergedLastRead =
              remoteIsMoreRecent ? remote.lastReadAt : local.lastReadAt;
          final remoteHasNewerUpdate = remote.updatedAt >= local.updatedAt;
          final mergedTtsPage = (remote.lastTtsPage != null &&
                  (local.lastTtsPage == null || remoteHasNewerUpdate))
              ? remote.lastTtsPage
              : local.lastTtsPage;
          final mergedTtsSegment = (remote.lastTtsSegmentIndex != null &&
                  (local.lastTtsSegmentIndex == null || remoteHasNewerUpdate))
              ? remote.lastTtsSegmentIndex
              : local.lastTtsSegmentIndex;
          final mergedUpdated = remote.updatedAt > local.updatedAt
              ? remote.updatedAt
              : local.updatedAt;

          if (mergedFurthest != local.furthestPage ||
              mergedSeconds != local.totalReadingSeconds ||
              mergedCurrent != local.currentPage ||
              mergedLastRead != local.lastReadAt ||
              mergedTtsPage != local.lastTtsPage ||
              mergedTtsSegment != local.lastTtsSegmentIndex) {
            await (update(readingProgresses)
                  ..where((t) => t.bookId.equals(remote.bookId)))
                .write(
              ReadingProgressesCompanion(
                currentPage: Value(mergedCurrent),
                furthestPage: Value(mergedFurthest),
                totalReadingSeconds: Value(mergedSeconds),
                lastTtsPage: Value(mergedTtsPage),
                lastTtsSegmentIndex: Value(mergedTtsSegment),
                lastReadAt: Value(mergedLastRead),
                updatedAt: Value(mergedUpdated),
              ),
            );
            progressesMerged++;
          }
        }
      }

      // 3. Annotations (per-UUID LWW + tombstone)
      for (final remote in bundle.annotations) {
        final bookExists = await (select(books)
              ..where((t) => t.id.equals(remote.bookId)))
            .getSingleOrNull();
        if (bookExists == null) continue;

        final local = await (select(annotations)
              ..where((t) => t.id.equals(remote.id)))
            .getSingleOrNull();

        if (local == null) {
          await into(annotations).insert(
            AnnotationsCompanion.insert(
              id: remote.id,
              bookId: remote.bookId,
              pageNumber: remote.pageNumber,
              kind: remote.kind,
              colorHex: remote.colorHex,
              strokeWidth: remote.strokeWidth,
              opacity: Value(remote.opacity),
              geometryJson: remote.geometryJson,
              boundsMinX: remote.boundsMinX,
              boundsMinY: remote.boundsMinY,
              boundsMaxX: remote.boundsMaxX,
              boundsMaxY: remote.boundsMaxY,
              extractedText: Value(remote.extractedText),
              createdAt: remote.createdAt,
              updatedAt: remote.updatedAt,
              deletedAt: Value(remote.deletedAt),
            ),
          );
          annotationsMerged++;
        } else if (remote.updatedAt > local.updatedAt ||
            (remote.updatedAt == local.updatedAt &&
                remote.deletedAt != null &&
                local.deletedAt == null)) {
          await (update(annotations)..where((t) => t.id.equals(remote.id)))
              .write(
            AnnotationsCompanion(
              colorHex: Value(remote.colorHex),
              strokeWidth: Value(remote.strokeWidth),
              opacity: Value(remote.opacity),
              geometryJson: Value(remote.geometryJson),
              boundsMinX: Value(remote.boundsMinX),
              boundsMinY: Value(remote.boundsMinY),
              boundsMaxX: Value(remote.boundsMaxX),
              boundsMaxY: Value(remote.boundsMaxY),
              extractedText: Value(remote.extractedText),
              updatedAt: Value(remote.updatedAt),
              deletedAt: Value(remote.deletedAt),
            ),
          );
          annotationsMerged++;
        }
      }

      // 4. Sticky notes (per-UUID LWW + tombstone)
      for (final remote in bundle.stickyNotes) {
        final bookExists = await (select(books)
              ..where((t) => t.id.equals(remote.bookId)))
            .getSingleOrNull();
        if (bookExists == null) continue;

        final local = await (select(stickyNotes)
              ..where((t) => t.id.equals(remote.id)))
            .getSingleOrNull();

        if (local == null) {
          await into(stickyNotes).insert(
            StickyNotesCompanion.insert(
              id: remote.id,
              bookId: remote.bookId,
              pageNumber: remote.pageNumber,
              anchorAnnotationId: Value(remote.anchorAnnotationId),
              relX: remote.relX,
              relY: remote.relY,
              colorHex: remote.colorHex,
              content: remote.content,
              createdAt: remote.createdAt,
              updatedAt: remote.updatedAt,
              deletedAt: Value(remote.deletedAt),
            ),
          );
          stickyNotesMerged++;
        } else if (remote.updatedAt > local.updatedAt ||
            (remote.updatedAt == local.updatedAt &&
                remote.deletedAt != null &&
                local.deletedAt == null)) {
          await (update(stickyNotes)..where((t) => t.id.equals(remote.id)))
              .write(
            StickyNotesCompanion(
              relX: Value(remote.relX),
              relY: Value(remote.relY),
              colorHex: Value(remote.colorHex),
              content: Value(remote.content),
              updatedAt: Value(remote.updatedAt),
              deletedAt: Value(remote.deletedAt),
            ),
          );
          stickyNotesMerged++;
        }
      }

      // 5. Bookmarks (per-UUID LWW + tombstone)
      for (final remote in bundle.bookmarks) {
        final bookExists = await (select(books)
              ..where((t) => t.id.equals(remote.bookId)))
            .getSingleOrNull();
        if (bookExists == null) continue;

        final local = await (select(bookmarks)
              ..where((t) => t.id.equals(remote.id)))
            .getSingleOrNull();

        if (local == null) {
          await into(bookmarks).insert(
            BookmarksCompanion.insert(
              id: remote.id,
              bookId: remote.bookId,
              pageNumber: remote.pageNumber,
              label: remote.label,
              note: Value(remote.note),
              createdAt: remote.createdAt,
              updatedAt: remote.updatedAt,
              deletedAt: Value(remote.deletedAt),
            ),
          );
          bookmarksMerged++;
        } else if (remote.updatedAt > local.updatedAt ||
            (remote.updatedAt == local.updatedAt &&
                remote.deletedAt != null &&
                local.deletedAt == null)) {
          await (update(bookmarks)..where((t) => t.id.equals(remote.id))).write(
            BookmarksCompanion(
              pageNumber: Value(remote.pageNumber),
              label: Value(remote.label),
              note: Value(remote.note),
              updatedAt: Value(remote.updatedAt),
              deletedAt: Value(remote.deletedAt),
            ),
          );
          bookmarksMerged++;
        }
      }
    });

    return SyncMergeReport(
      booksMerged: booksMerged,
      progressesMerged: progressesMerged,
      annotationsMerged: annotationsMerged,
      stickyNotesMerged: stickyNotesMerged,
      bookmarksMerged: bookmarksMerged,
      shelvesMerged: shelvesMerged,
    );
  }
}
