import 'package:flutter_test/flutter_test.dart';
import 'package:library_seat_reservation/features/notifications/data/fake_notification_service.dart';
import 'package:library_seat_reservation/features/notifications/domain/reminder_scheduler.dart';

import 'support.dart';

void main() {
  const id = ReminderScheduler.notificationId;
  late FakeNotificationService service;
  late ReminderScheduler scheduler;

  setUp(() {
    service = FakeNotificationService();
    scheduler = ReminderScheduler(service);
  });

  test('schedules the reminder the lead time before the end', () async {
    await scheduler.sync(active: booking(), leadMinutes: 10, now: now);

    expect(service.scheduled[id]?.at, DateTime(2026, 11, 26, 15, 50));
    expect(service.scheduled[id]?.title, 'Seat B-01 ends in 10 minutes');
    expect(service.scheduled[id]?.body, contains('16:00'));
  });

  test('a new lead time replaces the pending reminder', () async {
    await scheduler.sync(active: booking(), leadMinutes: 10, now: now);
    await scheduler.sync(active: booking(), leadMinutes: 30, now: now);

    expect(service.scheduled, hasLength(1));
    expect(service.scheduled[id]?.at, DateTime(2026, 11, 26, 15, 30));
  });

  test('cancels when there is no active reservation', () async {
    await scheduler.sync(active: booking(), leadMinutes: 10, now: now);
    await scheduler.sync(active: null, leadMinutes: 10, now: now);

    expect(service.scheduled, isEmpty);
  });

  test('schedules nothing when the reminder is off', () async {
    await scheduler.sync(
      active: booking(reminderEnabled: false),
      leadMinutes: 10,
      now: now,
    );

    expect(service.scheduled, isEmpty);
  });

  test('schedules nothing once the reminder time has passed', () async {
    await scheduler.sync(
      active: booking(),
      leadMinutes: 10,
      now: DateTime(2026, 11, 26, 15, 55),
    );

    expect(service.scheduled, isEmpty);
  });
}
