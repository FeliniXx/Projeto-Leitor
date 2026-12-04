import 'package:drift/drift.dart';

import '../app_database.dart';
import '../tables/tables.dart';

part 'focus_dao.g.dart';

@DriftAccessor(tables: [FocusSessions])
class FocusDao extends DatabaseAccessor<AppDatabase> with _$FocusDaoMixin {
  FocusDao(super.db);

  Future<void> insertSession({
    required String id,
    required String? bookId,
    required int plannedMinutes,
    required int startedAt,
  }) {
    return into(focusSessions).insert(
      FocusSessionsCompanion.insert(
        id: id,
        bookId: Value(bookId),
        plannedMinutes: plannedMinutes,
        completedSeconds: 0,
        startedAt: startedAt,
      ),
    );
  }

  Future<void> finishSession({
    required String id,
    required int completedSeconds,
    required int endedAt,
  }) {
    return (update(focusSessions)..where((t) => t.id.equals(id))).write(
      FocusSessionsCompanion(
        completedSeconds: Value(completedSeconds),
        endedAt: Value(endedAt),
      ),
    );
  }

  Future<FocusSession?> findById(String id) {
    return (select(focusSessions)..where((t) => t.id.equals(id)))
        .getSingleOrNull();
  }

  Stream<List<FocusSession>> watchRecentSessions({int limit = 20}) {
    return (select(focusSessions)
          ..orderBy([(t) => OrderingTerm.desc(t.startedAt)])
          ..limit(limit))
        .watch();
  }

  Future<int> totalCompletedSeconds({String? bookId}) async {
    final sum = focusSessions.completedSeconds.sum();
    final query = selectOnly(focusSessions)..addColumns([sum]);
    if (bookId != null) {
      query.where(focusSessions.bookId.equals(bookId));
    }
    final row = await query.getSingle();
    return row.read(sum) ?? 0;
  }
}
