import 'reminder_permission_status.dart';

/// Encodes [scanId] into a notification payload (`FR-30`).
String formatReminderPayload(int scanId) => 'scan:$scanId';

/// Parses a reminder notification [payload] back into a positive `scanId`.
int? parseReminderPayload(String? payload) {
  if (payload == null) return null;
  final String trimmed = payload.trim();
  if (trimmed.isEmpty) return null;
  final String rawId = trimmed.startsWith('scan:')
      ? trimmed.substring('scan:'.length)
      : trimmed;
  final int? parsed = int.tryParse(rawId);
  if (parsed == null || parsed <= 0) return null;
  return parsed;
}

/// Platform abstraction over OS notification scheduling (`FR-30`).
abstract interface class ReminderScheduler {
  /// Initializes the underlying notification plugin and binds [onTapScanId]
  /// for warm notification taps.
  Future<void> initialize({required void Function(int scanId) onTapScanId});

  /// Returns and clears any scan ID from a notification that cold-started the app.
  Future<int?> consumeLaunchScanId();

  /// Requests notification permission on demand (`NFR-02`).
  Future<ReminderPermissionStatus> requestPermission();

  /// Opens OS app settings when notification permission is blocked.
  Future<bool> openSettings();

  /// Schedules a local notification at [fireAt] for [scanId].
  Future<void> schedule({
    required int reminderId,
    required int scanId,
    required DateTime fireAt,
    required String title,
    required String body,
  });

  /// Cancels one scheduled/displayed notification by [reminderId].
  Future<void> cancel(int reminderId);

  /// Cancels all scheduled/displayed reminders.
  Future<void> cancelAll();
}

/// Safe fallback [ReminderScheduler] used when tests do not override reminders.
class NoopReminderScheduler implements ReminderScheduler {
  /// Creates a [NoopReminderScheduler].
  const NoopReminderScheduler();

  @override
  Future<void> initialize({
    required void Function(int scanId) onTapScanId,
  }) async {}

  @override
  Future<int?> consumeLaunchScanId() async => null;

  @override
  Future<ReminderPermissionStatus> requestPermission() async =>
      ReminderPermissionStatus.granted;

  @override
  Future<bool> openSettings() async => false;

  @override
  Future<void> schedule({
    required int reminderId,
    required int scanId,
    required DateTime fireAt,
    required String title,
    required String body,
  }) async {}

  @override
  Future<void> cancel(int reminderId) async {}

  @override
  Future<void> cancelAll() async {}
}
