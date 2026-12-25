import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:library_seat_reservation/core/providers/clock_provider.dart';
import 'package:library_seat_reservation/core/theme/app_theme.dart';
import 'package:library_seat_reservation/features/catalog/data/in_memory_study_note_repository.dart';
import 'package:library_seat_reservation/features/catalog/data/shared_prefs_study_note_repository.dart';
import 'package:library_seat_reservation/features/catalog/domain/study_note.dart';
import 'package:library_seat_reservation/features/catalog/domain/study_note_repository.dart';
import 'package:library_seat_reservation/features/catalog/presentation/study_notes_provider.dart';
import 'package:library_seat_reservation/features/reservations/data/in_memory_reservation_repository.dart';
import 'package:library_seat_reservation/features/reservations/data/shared_prefs_reservation_repository.dart';
import 'package:library_seat_reservation/features/reservations/domain/reservation.dart';
import 'package:library_seat_reservation/features/reservations/domain/reservation_countdown.dart';
import 'package:library_seat_reservation/features/reservations/domain/reservation_repository.dart';
import 'package:library_seat_reservation/features/reservations/presentation/my_reservations_screen.dart';
import 'package:library_seat_reservation/features/reservations/presentation/reservations_provider.dart';
import 'package:library_seat_reservation/features/seats/data/in_memory_seat_repository.dart';
import 'package:library_seat_reservation/features/seats/domain/seat.dart';
import 'package:library_seat_reservation/features/seats/presentation/seats_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/prefs_support.dart';

/// Waits on [gate] before answering, so a test can look at the loading state.
class _GatedReservationRepository extends InMemoryReservationRepository {
  _GatedReservationRepository(this.gate);

  final Completer<void> gate;

  @override
  Future<List<Reservation>> getReservations(String userId) async {
    await gate.future;
    return super.getReservations(userId);
  }
}

/// Fails the first [failures] reads, then behaves normally.
class _FlakyReservationRepository extends InMemoryReservationRepository {
  _FlakyReservationRepository({required this.failures});

  int failures;

  @override
  Future<List<Reservation>> getReservations(String userId) async {
    if (failures > 0) {
      failures--;
      throw StateError('storage unavailable');
    }
    return super.getReservations(userId);
  }
}

class _CancelFailsRepository extends InMemoryReservationRepository {
  _CancelFailsRepository({super.reservations});

  @override
  Future<void> cancelReservation(String reservationId) async {
    throw StateError('could not write');
  }
}

void main() {
  final now = DateTime(2026, 12, 16, 14, 36);
  final activeReservation = Reservation(
    id: 'res-1',
    userId: 'dummy-user-id',
    seatId: 'seat-b01',
    seatCode: 'B-01',
    startTime: DateTime(2026, 12, 16, 14),
    endTime: DateTime(2026, 12, 16, 16),
    reminderEnabled: true,
    status: ReservationStatus.reserved,
  );
  const bookedSeat = Seat(
    id: 'seat-b01',
    code: 'B-01',
    floorArea: 'Floor 2 North',
    hasPowerOutlet: true,
    isQuietZone: true,
    isAvailable: false,
  );

  Future<void> pumpScreen(
    WidgetTester tester, {
    required ReservationRepository reservations,
    StudyNoteRepository? notes,
    bool settle = true,
  }) async {
    // Phone-sized viewport: any overflow fails the test.
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        retry: (retryCount, error) => null, // no automatic retries in tests
        overrides: [
          seatRepositoryProvider.overrideWithValue(
            InMemorySeatRepository(initialSeats: const [bookedSeat]),
          ),
          reservationRepositoryProvider.overrideWithValue(reservations),
          studyNoteRepositoryProvider.overrideWithValue(
            notes ?? InMemoryStudyNoteRepository(initialNotes: const []),
          ),
          clockProvider.overrideWithValue(() => now),
          // A fixed value avoids a real one-second timer in the test.
          reservationCountdownProvider.overrideWith(
            (ref) => Stream.value(
              const ReservationCountdown(
                remaining: Duration(hours: 1, minutes: 24, seconds: 9),
                total: Duration(hours: 2),
              ),
            ),
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: const MyReservationsScreen(),
        ),
      ),
    );
    if (settle) await tester.pumpAndSettle();
  }

  group('loading, error and empty states', () {
    testWidgets('shows a spinner while reservations load', (tester) async {
      final gate = Completer<void>();
      await pumpScreen(
        tester,
        reservations: _GatedReservationRepository(gate),
        settle: false,
      );
      await tester.pump();

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.text('No active reservation'), findsNothing);

      gate.complete();
      await tester.pumpAndSettle();

      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.text('No active reservation'), findsOneWidget);
    });

    testWidgets('shows an error with Retry, and Retry recovers', (
      tester,
    ) async {
      await pumpScreen(
        tester,
        reservations: _FlakyReservationRepository(failures: 1),
      );

      expect(find.text('Could not load your reservations.'), findsOneWidget);
      expect(find.text('No active reservation'), findsNothing);

      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();

      expect(find.text('Could not load your reservations.'), findsNothing);
      expect(find.text('No active reservation'), findsOneWidget);
    });

    testWidgets('shows the empty state when there is nothing stored', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      await pumpScreen(
        tester,
        reservations: SharedPrefsReservationRepository(
          await SharedPreferences.getInstance(),
        ),
      );

      expect(find.text('No active reservation'), findsOneWidget);
      expect(find.text('Browse seats'), findsOneWidget);
      expect(find.textContaining('No saved study notes yet'), findsOneWidget);
    });

    testWidgets('keeps the active card when cancelling cannot be saved', (
      tester,
    ) async {
      await pumpScreen(
        tester,
        reservations: _CancelFailsRepository(reservations: [activeReservation]),
      );

      await tester.tap(find.text('Cancel reservation'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Yes, cancel'));
      await tester.pumpAndSettle();

      expect(
        find.text('Could not cancel your reservation. Try again.'),
        findsOneWidget,
      );
      expect(find.text('Seat B-01'), findsOneWidget);
      expect(find.text('No active reservation'), findsNothing);
    });
  });

  group('after an app restart', () {
    testWidgets('the active reservation is shown again', (tester) async {
      SharedPreferences.setMockInitialValues({});
      final before = await SharedPreferences.getInstance();
      await SharedPrefsReservationRepository(before)
          .createReservation(activeReservation);

      final afterRestart = await simulateRestart(before);
      await pumpScreen(
        tester,
        reservations: SharedPrefsReservationRepository(afterRestart),
      );

      expect(find.text('Seat B-01'), findsOneWidget);
      expect(find.text('Reserved'), findsOneWidget);
      expect(find.text('01:24:09'), findsOneWidget);
    });

    testWidgets('a cancellation made before the restart is remembered', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      final before = await SharedPreferences.getInstance();
      await SharedPrefsReservationRepository(before)
          .createReservation(activeReservation);

      // First run: open the screen and cancel.
      await pumpScreen(
        tester,
        reservations: SharedPrefsReservationRepository(before),
      );
      await tester.tap(find.text('Cancel reservation'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Yes, cancel'));
      await tester.pumpAndSettle();
      expect(find.text('No active reservation'), findsOneWidget);

      // Second run: a fresh widget tree over a fresh store.
      await tester.pumpWidget(const SizedBox());
      final afterRestart = await simulateRestart(before);
      await pumpScreen(
        tester,
        reservations: SharedPrefsReservationRepository(afterRestart),
      );

      expect(find.text('No active reservation'), findsOneWidget);
      expect(find.text('Seat B-01'), findsNothing);
    });

    testWidgets('saved study notes are listed again', (tester) async {
      SharedPreferences.setMockInitialValues({});
      final before = await SharedPreferences.getInstance();
      await SharedPrefsStudyNoteRepository(before).saveNote(
        StudyNote(
          id: 'note-1',
          userId: 'dummy-user-id',
          isbn: '9781119320913',
          bookTitle: 'Operating System Concepts',
          studyTopicQuery: 'Process scheduling',
          aiSummaryMarkdown: '## Summary\nCPU scheduling.',
          createdAt: DateTime(2026, 11, 6, 10, 30),
        ),
      );

      final afterRestart = await simulateRestart(before);
      await pumpScreen(
        tester,
        reservations: InMemoryReservationRepository(),
        notes: SharedPrefsStudyNoteRepository(afterRestart),
      );

      expect(find.text('Operating System Concepts'), findsOneWidget);
      expect(find.text('Process scheduling · 6 Nov'), findsOneWidget);
    });

    testWidgets('unreadable saved notes show an error, not an empty list', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({
        SharedPrefsStudyNoteRepository.storageKey: '{broken',
      });
      await pumpScreen(
        tester,
        reservations: InMemoryReservationRepository(),
        notes: SharedPrefsStudyNoteRepository(
          await SharedPreferences.getInstance(),
        ),
      );

      expect(find.text('Could not load saved study notes.'), findsOneWidget);
      expect(find.textContaining('No saved study notes yet'), findsNothing);
    });
  });
}
