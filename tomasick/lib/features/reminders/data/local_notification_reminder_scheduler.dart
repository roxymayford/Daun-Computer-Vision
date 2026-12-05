import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../../../core/logging/app_logger.dart';
import '../domain/reminder_permission_status.dart';
import '../domain/reminder_scheduler.dart';

/// [ReminderScheduler] implemented with `flutter_local_notifications` using
/// `AndroidScheduleMode.inexactAllowWhileIdle` (no `SCHEDULE_EXACT_ALARM`).
class LocalNotificationReminderScheduler implements ReminderScheduler {
  /// Creates a [LocalNotificationReminderScheduler].
  LocalNotificationReminderScheduler({FlutterLocalNotificationsPlugin? plugin})
    : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  static const String _channelId = 'tomasick_followup_reminders';
  static const String _channelName = 'Pengingat cek ulang';
  static const String _channelDescription =
      'Pengingat lokal untuk memeriksa kembali kondisi daun tomat.';

  final FlutterLocalNotificationsPlugin _plugin;
  bool _initialized = false;
  int? _launchScanId;
  bool _launchConsumed = false;

  @override
  Future<void> initialize({
    required void Function(int scanId) onTapScanId,
  }) async {
    if (_initialized) return;

    await _initTimezones();

    const InitializationSettings initSettings = InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
    );

    await _plugin.initialize(
      settings: initSettings,
      onDidReceiveNotificationResponse: (NotificationResponse response) {
        final int? scanId = parseReminderPayload(response.payload);
        if (scanId != null) {
          onTapScanId(scanId);
        }
      },
    );

    try {
      final NotificationAppLaunchDetails? details = await _plugin
          .getNotificationAppLaunchDetails();
      if (details != null && details.didNotificationLaunchApp) {
        _launchScanId = parseReminderPayload(
          details.notificationResponse?.payload,
        );
      }
    } catch (error, stackTrace) {
      AppLogger.root.warning(
        'Failed to read notification launch details',
        error,
        stackTrace,
      );
    }

    _initialized = true;
  }

  Future<void> _initTimezones() async {
    tz_data.initializeTimeZones();
    try {
      final TimezoneInfo tzInfo = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(tzInfo.identifier));
    } catch (error, stackTrace) {
      AppLogger.root.warning(
        'Falling back to UTC timezone for reminders',
        error,
        stackTrace,
      );
      tz.setLocalLocation(tz.UTC);
    }
  }

  @override
  Future<int?> consumeLaunchScanId() async {
    if (_launchConsumed) return null;
    _launchConsumed = true;
    final int? pending = _launchScanId;
    _launchScanId = null;
    return pending;
  }

  @override
  Future<ReminderPermissionStatus> requestPermission() async {
    final PermissionStatus current = await Permission.notification.status;
    if (current.isGranted || current.isProvisional || current.isLimited) {
      return ReminderPermissionStatus.granted;
    }
    final PermissionStatus requested = await Permission.notification.request();
    if (requested.isGranted || requested.isProvisional || requested.isLimited) {
      return ReminderPermissionStatus.granted;
    }
    if (requested.isPermanentlyDenied || requested.isRestricted) {
      return ReminderPermissionStatus.permanentlyDenied;
    }
    return ReminderPermissionStatus.denied;
  }

  @override
  Future<bool> openSettings() => openAppSettings();

  @override
  Future<void> schedule({
    required int reminderId,
    required int scanId,
    required DateTime fireAt,
    required String title,
    required String body,
  }) async {
    final tz.TZDateTime scheduledAt = tz.TZDateTime.from(
      fireAt.toUtc(),
      tz.local,
    );
    const NotificationDetails details = NotificationDetails(
      android: AndroidNotificationDetails(
        _channelId,
        _channelName,
        channelDescription: _channelDescription,
        icon: '@mipmap/ic_launcher',
        importance: Importance.high,
        priority: Priority.high,
      ),
    );

    await _plugin.zonedSchedule(
      id: reminderId,
      title: title,
      body: body,
      scheduledDate: scheduledAt,
      notificationDetails: details,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      payload: formatReminderPayload(scanId),
    );
  }

  @override
  Future<void> cancel(int reminderId) => _plugin.cancel(id: reminderId);

  @override
  Future<void> cancelAll() => _plugin.cancelAll();
}
