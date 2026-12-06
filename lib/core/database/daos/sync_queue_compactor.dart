import 'dart:convert';

import 'package:drift/drift.dart';

import '../app_database.dart';

/// Atomically replaces any pending `sync_queue_entries` row for the same
/// `(entityType, entityId)` pair so repeated edits while offline never cause
/// unbounded queue growth in SQLite.
///
/// Must be called inside an active database transaction.
Future<void> enqueueCompactedSyncEntry({
  required AppDatabase db,
  required String entityType,
  required String entityId,
  required String operation,
  required Map<String, Object?> payload,
  required int nowMs,
}) async {
  await (db.delete(db.syncQueueEntries)
        ..where(
          (t) => t.entityType.equals(entityType) & t.entityId.equals(entityId),
        ))
      .go();

  await db.into(db.syncQueueEntries).insert(
        SyncQueueEntriesCompanion.insert(
          entityType: entityType,
          entityId: entityId,
          operation: operation,
          payloadJson: jsonEncode(payload),
          createdAt: nowMs,
        ),
      );
}
