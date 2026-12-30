import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:library_seat_reservation/features/notifications/data/fake_notification_service.dart';
import 'package:library_seat_reservation/features/notifications/domain/notification_permission_status.dart';
import 'package:library_seat_reservation/features/notifications/presentation/notification_providers.dart';
import 'package:library_seat_reservation/features/notifications/presentation/widgets/notification_permission_notice.dart';
import 'package:library_seat_reservation/features/notifications/presentation/widgets/reminder_banner.dart';
import 'package:library_seat_reservation/features/reservations/domain/reservation_countdown.dart';
import 'package:library_seat_reservation/features/reservations/presentation/reservations_provider.dart';

import 'support.dart';

void main() {
  Future<void> pumpNotice(
    WidgetTester tester,
    FakeNotificationService service,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [notificationServiceProvider.overrideWithValue(service)],
        child: const MaterialApp(
          home: Scaffold(body: NotificationPermissionNotice()),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('denied, then permanently denied, leads to settings', (
    tester,
  ) async {
    final service = FakeNotificationService(
      permission: NotificationPermissionStatus.denied,
      permissionAfterRequest: NotificationPermissionStatus.permanentlyDenied,
    );
    await pumpNotice(tester, service);

    await tester.tap(find.text('Allow notifications'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Open settings'));
    await tester.pumpAndSettle();

    expect(service.requestCount, 1);
    expect(service.openSettingsCount, 1);
  });

  testWidgets('shows nothing when notifications are allowed', (tester) async {
    await pumpNotice(tester, FakeNotificationService());

    expect(find.byType(Text), findsNothing);
  });

  Future<void> pumpBanner(WidgetTester tester, Duration remaining) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          activeReservationProvider.overrideWithValue(booking()),
          reservationCountdownProvider.overrideWith(
            (ref) => Stream.value(
              ReservationCountdown(
                remaining: remaining,
                total: const Duration(hours: 2),
              ),
            ),
          ),
        ],
        child: const MaterialApp(home: Scaffold(body: ReminderBanner())),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('banner appears inside the reminder window', (tester) async {
    await pumpBanner(tester, const Duration(minutes: 8));

    expect(find.textContaining('Seat B-01 ends at'), findsOneWidget);
  });

  testWidgets('banner stays hidden before the window', (tester) async {
    await pumpBanner(tester, const Duration(minutes: 40));

    expect(find.textContaining('Seat B-01 ends at'), findsNothing);
  });
}
