import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:library_seat_reservation/core/providers/clock_provider.dart';
import 'package:library_seat_reservation/features/auth/data/in_memory_auth_repository.dart';
import 'package:library_seat_reservation/features/auth/presentation/auth_provider.dart';
import 'package:library_seat_reservation/features/notifications/data/fake_notification_service.dart';
import 'package:library_seat_reservation/features/notifications/domain/notification_permission_status.dart';
import 'package:library_seat_reservation/features/notifications/presentation/notification_providers.dart';
import 'package:library_seat_reservation/features/reservations/data/in_memory_reservation_repository.dart';
import 'package:library_seat_reservation/features/reservations/presentation/preferences_provider.dart';
import 'package:library_seat_reservation/features/reservations/presentation/reservations_provider.dart';
import 'package:library_seat_reservation/features/seats/data/in_memory_seat_repository.dart';
import 'package:library_seat_reservation/features/seats/domain/seat.dart';
import 'package:library_seat_reservation/features/seats/presentation/seats_provider.dart';

import 'support.dart';

void main() {
  const bookedSeat = Seat(
    id: 'seat-b01',
    code: 'B-01',
    floorArea: 'Floor 2 North',
    hasPowerOutlet: true,
    isQuietZone: true,
    isAvailable: false,
  );

  ProviderContainer makeContainer(FakeNotificationService service) {
    final container = ProviderContainer(
      overrides: [
        clockProvider.overrideWithValue(() => now),
        authRepositoryProvider.overrideWithValue(InMemoryAuthRepository()),
        seatRepositoryProvider.overrideWithValue(
          InMemorySeatRepository(initialSeats: const [bookedSeat]),
        ),
        reservationRepositoryProvider.overrideWithValue(
          InMemoryReservationRepository(reservations: [booking()]),
        ),
        notificationServiceProvider.overrideWithValue(service),
      ],
    );
    addTearDown(container.dispose);
    return container;
  }

  test('restores the reminder on start, follows the lead time, and '
      'cancels it with the reservation', () async {
    final service = FakeNotificationService();
    final container = makeContainer(service);
    container.listen(reminderSyncProvider, (_, _) {});
    await pumpEventQueue();

    expect(service.scheduled.values.single.at, DateTime(2026, 11, 26, 15, 50));

    container.read(userPreferencesProvider.notifier).setReminderLeadMinutes(15);
    await pumpEventQueue();
    expect(service.scheduled.values.single.at, DateTime(2026, 11, 26, 15, 45));

    await container.read(myReservationsProvider.notifier).cancel('res-1');
    await pumpEventQueue();
    expect(service.scheduled, isEmpty);
  });

  test('a permanent denial survives a plain re-check', () async {
    final service = FakeNotificationService(
      permission: NotificationPermissionStatus.denied,
      permissionAfterRequest: NotificationPermissionStatus.permanentlyDenied,
    );
    final container = makeContainer(service);
    final notifier = container.read(notificationPermissionProvider.notifier);

    await notifier.request();
    // Android reports a plain check as "denied" even when it is permanent.
    service.permission = NotificationPermissionStatus.denied;
    await notifier.refresh();
    expect(
      container.read(notificationPermissionProvider).value,
      NotificationPermissionStatus.permanentlyDenied,
    );

    service.permission = NotificationPermissionStatus.granted;
    await notifier.refresh();
    expect(
      container.read(notificationPermissionProvider).value,
      NotificationPermissionStatus.granted,
    );
  });
}
