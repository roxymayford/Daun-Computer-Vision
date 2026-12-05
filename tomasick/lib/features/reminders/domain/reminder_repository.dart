import '../../../core/errors/failure.dart';
import '../../../core/errors/result.dart';
import 'reminder_entry.dart';

/// Persistence + OS scheduling facade for local follow-up reminders (`FR-30`).
abstract interface class ReminderRepository {
  /// Schedules (or replaces) a reminder for [scanId] firing after [delay].
  Future<Result<ReminderEntry, Failure>> scheduleReminder({
    required int scanId,
    required Duration delay,
    required String title,
    required String body,
  });

  /// Cancels OS notifications and deletes DB reminder rows for [scanId].
  Future<Result<void, Failure>> cancelForScan(int scanId);

  /// Cancels all scheduled notifications and deletes/closes pending reminders.
  Future<Result<void, Failure>> cancelAll();

  /// Marks any past-due pending reminders as `done` at startup.
  Future<Result<int, Failure>> reconcileExpired();

  /// Returns active/stored reminders for [scanId].
  Future<Result<List<ReminderEntry>, Failure>> getForScan(int scanId);
}

/// Safe no-op [ReminderRepository] used in isolated widget tests.
class NoopReminderRepository implements ReminderRepository {
  /// Creates a [NoopReminderRepository].
  const NoopReminderRepository();

  @override
  Future<Result<ReminderEntry, Failure>> scheduleReminder({
    required int scanId,
    required Duration delay,
    required String title,
    required String body,
  }) async => Success<ReminderEntry, Failure>(
    ReminderEntry(
      id: 1,
      scanId: scanId,
      fireAt: DateTime.now().toUtc().add(delay),
      done: false,
    ),
  );

  @override
  Future<Result<void, Failure>> cancelForScan(int scanId) async =>
      const Success<void, Failure>(null);

  @override
  Future<Result<void, Failure>> cancelAll() async =>
      const Success<void, Failure>(null);

  @override
  Future<Result<int, Failure>> reconcileExpired() async =>
      const Success<int, Failure>(0);

  @override
  Future<Result<List<ReminderEntry>, Failure>> getForScan(int scanId) async =>
      const Success<List<ReminderEntry>, Failure>(<ReminderEntry>[]);
}
