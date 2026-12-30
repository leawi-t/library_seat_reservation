import '../../reservations/domain/reservation.dart';
import 'notification_service.dart';

/// Keeps the one pending expiry reminder in step with the active reservation.
///
/// A student has at most one active reservation, so one fixed notification ID
/// is enough, and it can still be cancelled after an app restart.
class ReminderScheduler {
  ReminderScheduler(this._service);

  static const int notificationId = 1;

  final NotificationService _service;
  Future<void> _last = Future<void>.value();

  /// Schedules, replaces or cancels the reminder. Calls run one at a time, in
  /// order, so a slow schedule cannot undo a later cancel.
  ///
  /// A failed call does not block later ones; the returned future reports it.
  Future<void> sync({
    required Reservation? active,
    required int leadMinutes,
    required DateTime now,
  }) {
    final result = _last.then((_) => _apply(active, leadMinutes, now));
    _last = result.then<void>((_) {}, onError: (Object _) {});
    return result;
  }

  Future<void> _apply(
    Reservation? active,
    int leadMinutes,
    DateTime now,
  ) async {
    if (active == null || !active.reminderEnabled) {
      await _service.cancel(notificationId);
      return;
    }

    final at = active.reminderTimeFor(leadMinutes);
    // Too late to schedule. Leave things as they are: cancelling would dismiss
    // a reminder already on screen. The in-app banner covers this window.
    if (!at.isAfter(now)) return;

    final end = active.endTime;
    final endLabel =
        '${end.hour.toString().padLeft(2, '0')}:'
        '${end.minute.toString().padLeft(2, '0')}';
    await _service.schedule(
      id: notificationId,
      title: 'Seat ${active.seatCode} ends in $leadMinutes minutes',
      body: 'Your reservation ends at $endLabel. Time to wrap up.',
      at: at,
    );
  }
}
