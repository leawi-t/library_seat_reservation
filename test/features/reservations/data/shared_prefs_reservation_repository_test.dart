import 'package:flutter_test/flutter_test.dart';
import 'package:library_seat_reservation/features/reservations/data/shared_prefs_reservation_repository.dart';
import 'package:library_seat_reservation/features/reservations/domain/reservation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../support/failing_prefs.dart';
import '../../../support/prefs_support.dart';

void main() {
  Reservation reservation({
    String id = 'res-1',
    String userId = 'user-1',
    String seatCode = 'B-01',
    ReservationStatus status = ReservationStatus.reserved,
  }) {
    return Reservation(
      id: id,
      userId: userId,
      seatId: 'seat-${seatCode.toLowerCase()}',
      seatCode: seatCode,
      startTime: DateTime(2026, 12, 16, 14),
      endTime: DateTime(2026, 12, 16, 16),
      reminderEnabled: true,
      status: status,
    );
  }

  late SharedPreferences prefs;
  late SharedPrefsReservationRepository repository;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    repository = SharedPrefsReservationRepository(prefs);
  });

  test('first launch: nothing stored means no reservations', () async {
    expect(await repository.getReservations('user-1'), isEmpty);
  });

  test('a created reservation can be read back', () async {
    await repository.createReservation(reservation());

    expect(await repository.getReservations('user-1'), [reservation()]);
  });

  test('only the given user\'s reservations are returned', () async {
    await repository.createReservation(reservation(id: 'res-1'));
    await repository.createReservation(
      reservation(id: 'res-2', userId: 'user-2', seatCode: 'B-02'),
    );

    final mine = await repository.getReservations('user-1');

    expect(mine.map((r) => r.id), ['res-1']);
  });

  test('creating the same id twice replaces instead of duplicating', () async {
    await repository.createReservation(reservation());
    await repository.createReservation(
      reservation(status: ReservationStatus.checkedIn),
    );

    final all = await repository.getReservations('user-1');

    expect(all, hasLength(1));
    expect(all.single.status, ReservationStatus.checkedIn);
  });

  test(
    'cancelling keeps the reservation as history, marked cancelled',
    () async {
      await repository.createReservation(reservation());

      await repository.cancelReservation('res-1');

      final all = await repository.getReservations('user-1');
      expect(all.single.status, ReservationStatus.cancelled);
    },
  );

  test('cancelling an unknown id changes nothing', () async {
    await repository.createReservation(reservation());

    await repository.cancelReservation('does-not-exist');

    final all = await repository.getReservations('user-1');
    expect(all.single.status, ReservationStatus.reserved);
  });

  group('restart', () {
    test(
      'a created reservation is still there after the app restarts',
      () async {
        await repository.createReservation(reservation());

        final afterRestart = SharedPrefsReservationRepository(
          await simulateRestart(prefs),
        );

        expect(await afterRestart.getReservations('user-1'), [reservation()]);
      },
    );

    test('a cancellation is still there after the app restarts', () async {
      await repository.createReservation(reservation());
      await repository.cancelReservation('res-1');

      final afterRestart = SharedPrefsReservationRepository(
        await simulateRestart(prefs),
      );

      final all = await afterRestart.getReservations('user-1');
      expect(all.single.status, ReservationStatus.cancelled);
    });
  });

  group('bad storage', () {
    test(
      'corrupt stored data is reported, not silently treated as empty',
      () async {
        SharedPreferences.setMockInitialValues({
          SharedPrefsReservationRepository.storageKey: '{broken',
        });
        final broken = SharedPrefsReservationRepository(
          await SharedPreferences.getInstance(),
        );

        expect(
          () => broken.getReservations('user-1'),
          throwsA(isA<FormatException>()),
        );
      },
    );

    test('a failed write is reported to the caller', () async {
      final failing = SharedPrefsReservationRepository(
        WriteFailingPreferences(),
      );

      expect(
        () => failing.createReservation(reservation()),
        throwsA(isA<StateError>()),
      );
    });
  });
}
