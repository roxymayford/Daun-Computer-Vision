import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/reminder_repository.dart';
import '../domain/reminder_scheduler.dart';

/// Platform notification scheduler provider (`FR-30`).
/// Overridden in `main.dart` with [LocalNotificationReminderScheduler].
final reminderSchedulerProvider = Provider<ReminderScheduler>(
  (Ref ref) => const NoopReminderScheduler(),
);

/// Follow-up reminder persistence provider (`FR-30`).
/// Overridden in `main.dart` with [DriftReminderRepository].
final reminderRepositoryProvider = Provider<ReminderRepository>(
  (Ref ref) => const NoopReminderRepository(),
);

/// Broadcast stream of warm notification tap `scanId` values (`FR-30`).
/// Overridden in `main.dart`; `null` in isolated widget tests.
final reminderTapStreamProvider = Provider<Stream<int>?>((Ref ref) => null);
