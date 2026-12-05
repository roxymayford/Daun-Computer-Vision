import 'package:drift/drift.dart';

import 'app_database.dart';
import 'tables.dart';

part 'reminder_dao.g.dart';

/// Data access object for local follow-up reminders (`DATA-MODEL.md` §1.5, `FR-30`).
@DriftAccessor(tables: <Type>[Reminders])
class ReminderDao extends DatabaseAccessor<AppDatabase>
    with _$ReminderDaoMixin {
  /// Creates a [ReminderDao].
  ReminderDao(super.attachedDatabase);

  SimpleSelectStatement<$RemindersTable, ReminderRow> _pendingQuery() {
    return (select(reminders)
      ..where(($RemindersTable t) => t.done.equals(false))
      ..orderBy(<OrderingTerm Function($RemindersTable)>[
        ($RemindersTable t) => OrderingTerm(expression: t.fireAt),
        ($RemindersTable t) => OrderingTerm(expression: t.id),
      ]));
  }

  /// Watches all active (not-done) reminders ordered by earliest [fireAt].
  Stream<List<ReminderRow>> watchPending() => _pendingQuery().watch();

  /// Fetches all active (not-done) reminders ordered by earliest [fireAt].
  Future<List<ReminderRow>> getPending() => _pendingQuery().get();

  /// Fetches all reminder rows associated with [scanId].
  Future<List<ReminderRow>> getForScan(int scanId) {
    return (select(reminders)
          ..where(($RemindersTable t) => t.scanId.equals(scanId))
          ..orderBy(<OrderingTerm Function($RemindersTable)>[
            ($RemindersTable t) => OrderingTerm(expression: t.fireAt),
          ]))
        .get();
  }

  /// Inserts a new active reminder and returns its primary key.
  Future<int> insertReminder({required int scanId, required int fireAt}) {
    return into(reminders)
        .insert(RemindersCompanion.insert(scanId: scanId, fireAt: fireAt));
  }

  /// Marks reminder [id] as done.
  Future<int> markDone(int id) {
    return (update(reminders)..where(($RemindersTable t) => t.id.equals(id)))
        .write(const RemindersCompanion(done: Value<bool>(true)));
  }

  /// Marks all active reminders with `fireAt <= nowEpochMs` as done.
  Future<int> markExpiredDone(int nowEpochMs) {
    return (update(reminders)..where(
          ($RemindersTable t) =>
              t.done.equals(false) & t.fireAt.isSmallerOrEqualValue(nowEpochMs),
        ))
        .write(const RemindersCompanion(done: Value<bool>(true)));
  }

  /// Deletes all reminders belonging to [scanId].
  Future<int> deleteForScan(int scanId) {
    return (delete(
      reminders,
    )..where(($RemindersTable t) => t.scanId.equals(scanId))).go();
  }

  /// Deletes reminder [id].
  Future<int> deleteById(int id) {
    return (delete(
      reminders,
    )..where(($RemindersTable t) => t.id.equals(id))).go();
  }
}
