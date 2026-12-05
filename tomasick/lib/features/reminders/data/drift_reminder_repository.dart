import '../../../core/db/app_database.dart';
import '../../../core/errors/failure.dart';
import '../../../core/errors/result.dart';
import '../../../core/logging/app_logger.dart';
import '../domain/reminder_entry.dart';
import '../domain/reminder_repository.dart';
import '../domain/reminder_scheduler.dart';

/// [ReminderRepository] backed by drift (`AppDatabase.reminderDao`) and a
/// [ReminderScheduler].
class DriftReminderRepository implements ReminderRepository {
  /// Creates a [DriftReminderRepository].
  DriftReminderRepository({
    required this._db,
    required this._scheduler,
    DateTime Function()? nowProvider,
  }) : _nowProvider = nowProvider ?? (() => DateTime.now().toUtc());

  final AppDatabase _db;
  final ReminderScheduler _scheduler;
  final DateTime Function() _nowProvider;

  @override
  Future<Result<ReminderEntry, Failure>> scheduleReminder({
    required int scanId,
    required Duration delay,
    required String title,
    required String body,
  }) async {
    if (delay <= Duration.zero) {
      return const Err<ReminderEntry, Failure>(
        StorageFailure('Durasi pengingat harus lebih dari 0.'),
      );
    }

    try {
      final List<ReminderRow> existing = await _db.reminderDao.getForScan(
        scanId,
      );
      for (final ReminderRow row in existing) {
        if (!row.done) {
          await _scheduler.cancel(row.id);
        }
      }
      if (existing.isNotEmpty) {
        await _db.reminderDao.deleteForScan(scanId);
      }

      final DateTime fireAt = _nowProvider().toUtc().add(delay);
      final int id = await _db.reminderDao.insertReminder(
        scanId: scanId,
        fireAt: fireAt.millisecondsSinceEpoch,
      );

      await _scheduler.schedule(
        reminderId: id,
        scanId: scanId,
        fireAt: fireAt,
        title: title,
        body: body,
      );

      return Success<ReminderEntry, Failure>(
        ReminderEntry(id: id, scanId: scanId, fireAt: fireAt, done: false),
      );
    } catch (error, stackTrace) {
      AppLogger.root.warning(
        'Failed to schedule reminder for scan $scanId',
        error,
        stackTrace,
      );
      return const Err<ReminderEntry, Failure>(
        StorageFailure('Gagal menjadwalkan pengingat lokal.'),
      );
    }
  }

  @override
  Future<Result<void, Failure>> cancelForScan(int scanId) async {
    try {
      final List<ReminderRow> existing = await _db.reminderDao.getForScan(
        scanId,
      );
      for (final ReminderRow row in existing) {
        await _scheduler.cancel(row.id);
      }
      await _db.reminderDao.deleteForScan(scanId);
      return const Success<void, Failure>(null);
    } catch (error, stackTrace) {
      AppLogger.root.warning(
        'Failed to cancel reminders for scan $scanId',
        error,
        stackTrace,
      );
      return const Err<void, Failure>(
        StorageFailure('Gagal membatalkan pengingat.'),
      );
    }
  }

  @override
  Future<Result<void, Failure>> cancelAll() async {
    try {
      final List<ReminderRow> pending = await _db.reminderDao.getPending();
      await _scheduler.cancelAll();
      for (final ReminderRow row in pending) {
        await _db.reminderDao.markDone(row.id);
      }
      return const Success<void, Failure>(null);
    } catch (error, stackTrace) {
      AppLogger.root.warning(
        'Failed to cancel all reminders',
        error,
        stackTrace,
      );
      return const Err<void, Failure>(
        StorageFailure('Gagal membatalkan semua pengingat.'),
      );
    }
  }

  @override
  Future<Result<int, Failure>> reconcileExpired() async {
    try {
      final int updated = await _db.reminderDao.markExpiredDone(
        _nowProvider().toUtc().millisecondsSinceEpoch,
      );
      return Success<int, Failure>(updated);
    } catch (error, stackTrace) {
      AppLogger.root.warning(
        'Failed to reconcile expired reminders',
        error,
        stackTrace,
      );
      return const Err<int, Failure>(
        StorageFailure('Gagal memperbarui status pengingat.'),
      );
    }
  }

  @override
  Future<Result<List<ReminderEntry>, Failure>> getForScan(int scanId) async {
    try {
      final List<ReminderRow> rows = await _db.reminderDao.getForScan(scanId);
      return Success<List<ReminderEntry>, Failure>(
        rows.map(_mapRow).toList(growable: false),
      );
    } catch (error, stackTrace) {
      AppLogger.root.warning(
        'Failed to load reminders for scan $scanId',
        error,
        stackTrace,
      );
      return const Err<List<ReminderEntry>, Failure>(
        StorageFailure('Gagal membaca pengingat lokal.'),
      );
    }
  }

  static ReminderEntry _mapRow(ReminderRow row) {
    return ReminderEntry(
      id: row.id,
      scanId: row.scanId,
      fireAt: DateTime.fromMillisecondsSinceEpoch(row.fireAt, isUtc: true),
      done: row.done,
    );
  }
}
