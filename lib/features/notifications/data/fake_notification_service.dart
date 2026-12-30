import '../domain/notification_permission_status.dart';
import '../domain/notification_service.dart';

typedef ScheduledReminder = ({String title, String body, DateTime at});

/// In-memory notifications for tests, and the provider default.
class FakeNotificationService implements NotificationService {
  FakeNotificationService({
    this.permission = NotificationPermissionStatus.granted,
    this.permissionAfterRequest,
  });

  NotificationPermissionStatus permission;

  /// What the student "answers" to the dialog; `null` leaves it unchanged.
  final NotificationPermissionStatus? permissionAfterRequest;

  final Map<int, ScheduledReminder> scheduled = {};
  int requestCount = 0;
  int openSettingsCount = 0;

  @override
  Future<NotificationPermissionStatus> checkPermission() async => permission;

  @override
  Future<NotificationPermissionStatus> requestPermission() async {
    requestCount++;
    return permission = permissionAfterRequest ?? permission;
  }

  @override
  Future<void> openSettings() async => openSettingsCount++;

  @override
  Future<void> schedule({
    required int id,
    required String title,
    required String body,
    required DateTime at,
  }) async {
    scheduled[id] = (title: title, body: body, at: at);
  }

  @override
  Future<void> cancel(int id) async => scheduled.remove(id);
}
