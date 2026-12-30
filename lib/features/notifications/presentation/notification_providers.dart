import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/clock_provider.dart';
import '../../auth/presentation/auth_provider.dart';
import '../../reservations/presentation/preferences_provider.dart';
import '../../reservations/presentation/reservations_provider.dart';
import '../data/fake_notification_service.dart';
import '../domain/notification_permission_status.dart';
import '../domain/notification_service.dart';
import '../domain/reminder_scheduler.dart';

/// Fake by default (tests); `main.dart` swaps in the real plugin.
final notificationServiceProvider = Provider<NotificationService>((ref) {
  return FakeNotificationService();
});

final reminderSchedulerProvider = Provider<ReminderScheduler>((ref) {
  return ReminderScheduler(ref.watch(notificationServiceProvider));
});

/// Re-syncs the reminder whenever the active reservation, the lead time or the
/// signed-in user changes, and once on every app start. The root widget
/// watches this, so booking and cancelling need no notification code.
final reminderSyncProvider = Provider<void>((ref) {
  final auth = ref.watch(authStateProvider);
  final reservations = ref.watch(myReservationsProvider);
  final leadMinutes = ref.watch(
    userPreferencesProvider.select((prefs) => prefs.reminderLeadMinutes),
  );
  final scheduler = ref.watch(reminderSchedulerProvider);

  // Until both are known, "no reservation" could be wrong and would cancel a
  // valid reminder.
  if (auth.isLoading || reservations.isLoading || reservations.hasError) return;
  final list = reservations.value;
  if (list == null) return;

  final now = ref.watch(clockProvider)();
  final active = list.where((r) => r.isActiveAt(now)).firstOrNull;
  unawaited(
    scheduler
        .sync(active: active, leadMinutes: leadMinutes, now: now)
        .catchError((Object error) {
          // A broken plugin must not break booking; the banner still works.
          debugPrint('Could not update the reminder: $error');
        }),
  );
});

final notificationPermissionProvider =
    AsyncNotifierProvider<
      NotificationPermissionNotifier,
      NotificationPermissionStatus
    >(NotificationPermissionNotifier.new);

class NotificationPermissionNotifier
    extends AsyncNotifier<NotificationPermissionStatus> {
  NotificationService get _service => ref.read(notificationServiceProvider);

  @override
  Future<NotificationPermissionStatus> build() => _check();

  /// Shows the system dialog if Android still allows it.
  Future<void> request() async {
    await future;
    try {
      state = AsyncData(await _service.requestPermission());
    } catch (error) {
      debugPrint('Could not request notification permission: $error');
    }
  }

  /// Re-reads the permission, for when the student returns from settings.
  Future<void> refresh() async {
    final before = await future;
    final now = await _check();
    // A plain check cannot tell "permanently denied" from "denied".
    final stillBlocked =
        before == NotificationPermissionStatus.permanentlyDenied &&
        now == NotificationPermissionStatus.denied;
    state = AsyncData(stillBlocked ? before : now);
  }

  Future<void> openSettings() async {
    try {
      await _service.openSettings();
    } catch (error) {
      debugPrint('Could not open app settings: $error');
    }
  }

  Future<NotificationPermissionStatus> _check() async {
    try {
      return await _service.checkPermission();
    } catch (error) {
      debugPrint('Could not check notification permission: $error');
      return NotificationPermissionStatus.unavailable;
    }
  }
}
