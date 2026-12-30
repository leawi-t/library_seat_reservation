import 'notification_permission_status.dart';

/// Abstraction over the device's local notifications.
abstract interface class NotificationService {
  Future<NotificationPermissionStatus> checkPermission();

  Future<NotificationPermissionStatus> requestPermission();

  /// Opens the OS app-settings page (for permanently denied permission).
  Future<void> openSettings();

  /// Schedules a notification for [at]. A notification already pending under
  /// the same [id] is replaced. [at] must be in the future.
  Future<void> schedule({
    required int id,
    required String title,
    required String body,
    required DateTime at,
  });

  /// Removes the pending or shown notification with [id], if there is one.
  Future<void> cancel(int id);
}
