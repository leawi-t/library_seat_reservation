import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../domain/notification_permission_status.dart';
import '../domain/notification_service.dart';

/// Real notifications on Android. Other platforms report `unavailable`, so the
/// app falls back to the in-app banner.
class LocalNotificationService implements NotificationService {
  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  Future<void>? _ready;

  bool get _supported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  Future<void> _ensureReady() {
    return _ready ??= _initialize().onError((Object error, StackTrace stack) {
      _ready = null; // Try again next time.
      Error.throwWithStackTrace(error, stack);
    });
  }

  Future<void> _initialize() async {
    tz_data.initializeTimeZones();
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('ic_stat_reminder'),
      ),
    );
  }

  @override
  Future<NotificationPermissionStatus> checkPermission() async {
    if (!_supported) return NotificationPermissionStatus.unavailable;
    return _map(await Permission.notification.status);
  }

  @override
  Future<NotificationPermissionStatus> requestPermission() async {
    if (!_supported) return NotificationPermissionStatus.unavailable;
    // On Android only the request result can report a permanent denial.
    return _map(await Permission.notification.request());
  }

  @override
  Future<void> openSettings() async {
    await openAppSettings();
  }

  @override
  Future<void> schedule({
    required int id,
    required String title,
    required String body,
    required DateTime at,
  }) async {
    if (!_supported) return;
    await _ensureReady();
    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    // Android 14+ withholds exact alarms unless the student allows them. An
    // inexact reminder may arrive late, but it still arrives.
    final exact = await android?.canScheduleExactNotifications() ?? false;
    await _plugin.zonedSchedule(
      id: id,
      title: title,
      body: body,
      // An absolute instant, so the device's time zone does not matter.
      scheduledDate: tz.TZDateTime.from(at, tz.local),
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          'reservation_reminders',
          'Reservation reminders',
          channelDescription: 'Alerts before your seat reservation ends',
          importance: Importance.high,
          priority: Priority.high,
        ),
      ),
      androidScheduleMode: exact
          ? AndroidScheduleMode.exactAllowWhileIdle
          : AndroidScheduleMode.inexactAllowWhileIdle,
    );
  }

  @override
  Future<void> cancel(int id) async {
    if (!_supported) return;
    await _ensureReady();
    await _plugin.cancel(id: id);
  }

  NotificationPermissionStatus _map(PermissionStatus status) {
    if (status.isGranted) return NotificationPermissionStatus.granted;
    if (status.isPermanentlyDenied) {
      return NotificationPermissionStatus.permanentlyDenied;
    }
    return NotificationPermissionStatus.denied;
  }
}
