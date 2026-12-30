import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:library_seat_reservation/core/providers/clock_provider.dart';
import 'package:library_seat_reservation/features/auth/data/in_memory_auth_repository.dart';
import 'package:library_seat_reservation/features/auth/domain/app_user.dart';
import 'package:library_seat_reservation/features/auth/presentation/auth_provider.dart';
import 'package:library_seat_reservation/features/reservations/data/shared_prefs_reservation_repository.dart';
import 'package:library_seat_reservation/features/reservations/domain/reservation.dart';
import 'package:library_seat_reservation/features/reservations/presentation/reservations_provider.dart';
import 'package:library_seat_reservation/features/seats/data/in_memory_seat_repository.dart';
import 'package:library_seat_reservation/features/seats/domain/booking_draft.dart';
import 'package:library_seat_reservation/features/seats/domain/seat.dart';
import 'package:library_seat_reservation/features/seats/presentation/seats_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/prefs_support.dart';

/// "Active reservations survive an app restart", tested the way the course
/// suggests: two containers (two app runs) over one shared store.
void main() {
  final now = DateTime(2026, 12, 16, 14);
  const seatB01 = Seat(
    id: 'seat-b01',
    code: 'B-01',
    floorArea: 'Floor 2 North',
    hasPowerOutlet: true,
    isQuietZone: true,
    isAvailable: true,
  );
  final draft = BookingDraft(startTime: now, durationHours: 2);

  /// One "app run": a container wired to [prefs] and a clock fixed at [at].
  ProviderContainer appRun(SharedPreferences prefs, {required DateTime at}) {
    return ProviderContainer(
      retry: (retryCount, error) => null,
      overrides: [
        authRepositoryProvider.overrideWithValue(
          InMemoryAuthRepository(
            initialUser: const AppUser(
              uid: 'dummy-user-id',
              email: 'student@aau.edu.et',
            ),
          ),
        ),
        reservationRepositoryProvider.overrideWithValue(
          SharedPrefsReservationRepository(prefs),
        ),
        seatRepositoryProvider.overrideWithValue(
          InMemorySeatRepository(
            initialSeats: const [seatB01],
            clock: () => at,
          ),
        ),
        clockProvider.overrideWithValue(() => at),
      ],
    );
  }

  late SharedPreferences prefs;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
  });

  test(
    'a booked seat is still the active reservation after a restart',
    () async {
      final firstRun = appRun(prefs, at: now);
      final failure = await firstRun
          .read(myReservationsProvider.notifier)
          .reserve(seat: seatB01, draft: draft);
      expect(failure, isNull);
      firstRun.dispose();

      final secondRun = appRun(await simulateRestart(prefs), at: now);
      addTearDown(secondRun.dispose);
      final reservations = await secondRun.read(myReservationsProvider.future);

      expect(reservations.single.seatCode, 'B-01');
      expect(reservations.single.status, ReservationStatus.reserved);
      expect(secondRun.read(activeReservationProvider)?.seatId, 'seat-b01');
    },
  );

  test('a cancelled reservation stays cancelled after a restart', () async {
    final firstRun = appRun(prefs, at: now);
    final notifier = firstRun.read(myReservationsProvider.notifier);
    await notifier.reserve(seat: seatB01, draft: draft);
    final id = (await firstRun.read(myReservationsProvider.future)).single.id;
    await notifier.cancel(id);
    firstRun.dispose();

    final secondRun = appRun(await simulateRestart(prefs), at: now);
    addTearDown(secondRun.dispose);
    final reservations = await secondRun.read(myReservationsProvider.future);

    expect(reservations.single.status, ReservationStatus.cancelled);
    expect(secondRun.read(activeReservationProvider), isNull);
  });

  test(
    'a reservation that ended while the app was closed is not active',
    () async {
      final firstRun = appRun(prefs, at: now);
      await firstRun
          .read(myReservationsProvider.notifier)
          .reserve(seat: seatB01, draft: draft); // 14:00 - 16:00
      firstRun.dispose();

      final reopenedAfterItEnded = appRun(
        await simulateRestart(prefs),
        at: DateTime(2026, 12, 16, 17),
      );
      addTearDown(reopenedAfterItEnded.dispose);
      await reopenedAfterItEnded.read(myReservationsProvider.future);

      expect(reopenedAfterItEnded.read(activeReservationProvider), isNull);
    },
  );

  test('a restart does not leak one user\'s reservation to another', () async {
    final firstRun = appRun(prefs, at: now);
    await firstRun
        .read(myReservationsProvider.notifier)
        .reserve(seat: seatB01, draft: draft);
    firstRun.dispose();

    final otherUser = ProviderContainer(
      retry: (retryCount, error) => null,
      overrides: [
        authRepositoryProvider.overrideWithValue(
          InMemoryAuthRepository(
            initialUser: const AppUser(
              uid: 'dummy-user-id',
              email: 'student@aau.edu.et',
            ),
          ),
        ),
        reservationRepositoryProvider.overrideWithValue(
          SharedPrefsReservationRepository(await simulateRestart(prefs)),
        ),
        currentUserIdProvider.overrideWithValue('someone-else'),
        clockProvider.overrideWithValue(() => now),
      ],
    );
    addTearDown(otherUser.dispose);

    expect(await otherUser.read(myReservationsProvider.future), isEmpty);
  });
}
