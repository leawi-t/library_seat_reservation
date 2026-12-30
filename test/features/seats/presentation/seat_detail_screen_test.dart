import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:library_seat_reservation/core/theme/app_theme.dart';
import 'package:library_seat_reservation/features/auth/data/in_memory_auth_repository.dart';
import 'package:library_seat_reservation/features/auth/domain/app_user.dart';
import 'package:library_seat_reservation/features/auth/presentation/auth_provider.dart';
import 'package:library_seat_reservation/features/reservations/data/in_memory_reservation_repository.dart';
import 'package:library_seat_reservation/features/reservations/data/shared_prefs_reservation_repository.dart';
import 'package:library_seat_reservation/features/reservations/domain/reservation.dart';
import 'package:library_seat_reservation/features/reservations/domain/reservation_repository.dart';
import 'package:library_seat_reservation/features/reservations/presentation/reservations_provider.dart';
import 'package:library_seat_reservation/features/seats/data/in_memory_seat_repository.dart';
import 'package:library_seat_reservation/features/seats/domain/seat.dart';
import 'package:library_seat_reservation/features/seats/domain/seat_repository.dart';
import 'package:library_seat_reservation/features/seats/presentation/seat_detail_screen.dart';
import 'package:library_seat_reservation/features/seats/presentation/seats_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Waits on [gate] before returning a seat, to show the loading state.
class _GatedSeatRepository extends InMemorySeatRepository {
  _GatedSeatRepository(this.gate, {super.initialSeats});

  final Completer<void> gate;

  @override
  Future<Seat?> getSeatById(String id) async {
    await gate.future;
    return super.getSeatById(id);
  }
}

/// Fails the first [failures] reads of a seat, then behaves normally.
class _FlakySeatRepository extends InMemorySeatRepository {
  _FlakySeatRepository({required this.failures, super.initialSeats});

  int failures;

  @override
  Future<Seat?> getSeatById(String id) async {
    if (failures > 0) {
      failures--;
      throw StateError('seat store unavailable');
    }
    return super.getSeatById(id);
  }
}

class _CreateFailsRepository extends InMemoryReservationRepository {
  @override
  Future<void> createReservation(Reservation reservation) async {
    throw StateError('could not write');
  }
}

/// Holds createReservation until [gate] completes.
class _GatedCreateRepository extends InMemoryReservationRepository {
  _GatedCreateRepository(this.gate);

  final Completer<void> gate;

  @override
  Future<void> createReservation(Reservation reservation) async {
    await gate.future;
    return super.createReservation(reservation);
  }
}

void main() {
  const seatB01 = Seat(
    id: 'seat-b01',
    code: 'B-01',
    floorArea: 'Floor 2 North',
    hasPowerOutlet: true,
    isQuietZone: true,
    isAvailable: true,
  );

  Future<void> pumpDetail(
    WidgetTester tester, {
    required SeatRepository seats,
    ReservationRepository? reservations,
    String seatId = 'seat-b01',
    bool settle = true,
  }) async {
    // Tall enough to show the whole form including the Reserve button.
    tester.view.physicalSize = const Size(400, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final router = GoRouter(
      initialLocation: '/seats/$seatId',
      routes: [
        GoRoute(
          path: '/seats',
          builder: (context, state) =>
              const Scaffold(body: Text('Seats list page')),
          routes: [
            GoRoute(
              path: ':seatId',
              builder: (context, state) =>
                  SeatDetailScreen(seatId: state.pathParameters['seatId']!),
            ),
          ],
        ),
        GoRoute(
          path: '/reservations',
          builder: (context, state) =>
              const Scaffold(body: Text('Reservations page')),
        ),
      ],
    );

    await tester.pumpWidget(
      ProviderScope(
        retry: (retryCount, error) => null, // no automatic retries in tests
        overrides: [
          authRepositoryProvider.overrideWithValue(
            InMemoryAuthRepository(
              initialUser: const AppUser(
                uid: 'dummy-user-id',
                email: 'student@aau.edu.et',
              ),
            ),
          ),
          seatRepositoryProvider.overrideWithValue(seats),
          reservationRepositoryProvider.overrideWithValue(
            reservations ?? InMemoryReservationRepository(),
          ),
        ],
        child: MaterialApp.router(
          theme: AppTheme.lightTheme,
          routerConfig: router,
        ),
      ),
    );
    if (settle) await tester.pumpAndSettle();
  }

  group('loading, error and empty states', () {
    testWidgets('shows a spinner while the seat loads', (tester) async {
      final gate = Completer<void>();
      await pumpDetail(
        tester,
        seats: _GatedSeatRepository(gate, initialSeats: const [seatB01]),
        settle: false,
      );
      await tester.pump();

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.text('Reserve seat B-01'), findsNothing);

      gate.complete();
      await tester.pumpAndSettle();

      expect(find.text('Reserve seat B-01'), findsOneWidget);
    });

    testWidgets('shows an error with Retry, and Retry recovers', (
      tester,
    ) async {
      await pumpDetail(
        tester,
        seats: _FlakySeatRepository(failures: 1, initialSeats: const [seatB01]),
      );

      expect(find.text('Could not load this seat.'), findsOneWidget);
      expect(find.text('Reserve seat B-01'), findsNothing);

      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();

      expect(find.text('Could not load this seat.'), findsNothing);
      expect(find.text('Reserve seat B-01'), findsOneWidget);
    });

    testWidgets('an unknown seat shows "not found" with a way back', (
      tester,
    ) async {
      await pumpDetail(
        tester,
        seats: InMemorySeatRepository(initialSeats: const [seatB01]),
        seatId: 'no-such-seat',
      );

      expect(find.text('Seat not found'), findsOneWidget);

      await tester.tap(find.text('Back to seats'));
      await tester.pumpAndSettle();

      expect(find.text('Seats list page'), findsOneWidget);
    });
  });

  group('reserving', () {
    testWidgets('saves the reservation to storage and opens My reservations', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final reservations = SharedPrefsReservationRepository(prefs);
      await pumpDetail(
        tester,
        seats: InMemorySeatRepository(initialSeats: const [seatB01]),
        reservations: reservations,
      );

      await tester.tap(find.text('Reserve seat B-01'));
      await tester.pumpAndSettle();

      expect(find.text('Reservations page'), findsOneWidget);
      final saved = await reservations.getReservations('dummy-user-id');
      expect(saved.single.seatCode, 'B-01');
      expect(saved.single.status, ReservationStatus.reserved);
    });

    testWidgets('shows progress and blocks a second tap while saving', (
      tester,
    ) async {
      final gate = Completer<void>();
      await pumpDetail(
        tester,
        seats: InMemorySeatRepository(initialSeats: const [seatB01]),
        reservations: _GatedCreateRepository(gate),
      );

      await tester.tap(find.text('Reserve seat B-01'));
      await tester.pump();

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      final button = tester.widget<FilledButton>(find.byType(FilledButton));
      expect(button.onPressed, isNull);

      gate.complete();
      await tester.pumpAndSettle();

      expect(find.text('Reservations page'), findsOneWidget);
    });

    testWidgets('a failed save shows a message and frees the seat again', (
      tester,
    ) async {
      final seats = InMemorySeatRepository(initialSeats: const [seatB01]);
      await pumpDetail(
        tester,
        seats: seats,
        reservations: _CreateFailsRepository(),
      );

      await tester.tap(find.text('Reserve seat B-01'));
      await tester.pumpAndSettle();

      expect(
        find.text('Could not save your reservation. Please try again.'),
        findsOneWidget,
      );
      // Still on the form, button usable again, seat not left locked.
      expect(find.text('Reserve seat B-01'), findsOneWidget);
      expect(find.text('Reservations page'), findsNothing);
      expect((await seats.getSeatById('seat-b01'))?.isAvailable, isTrue);
    });

    testWidgets(
      'already-reserved seat hides booking controls and reminder toggle',
      (tester) async {
        final reservedSeat = seatB01.copyWith(isAvailable: false);
        await pumpDetail(
          tester,
          seats: InMemorySeatRepository(initialSeats: [reservedSeat]),
        );

        expect(find.text('This seat is currently reserved.'), findsOneWidget);
        expect(find.text('Seat unavailable'), findsOneWidget);
        expect(find.text('Duration'), findsNothing);
        expect(find.textContaining('Remind me'), findsNothing);
      },
    );
  });
}
