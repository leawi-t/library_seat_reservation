import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:library_seat_reservation/core/providers/clock_provider.dart';
import 'package:library_seat_reservation/core/storage/saved_data_reset.dart';
import 'package:library_seat_reservation/core/theme/app_theme.dart';
import 'package:library_seat_reservation/features/catalog/data/shared_prefs_study_note_repository.dart';
import 'package:library_seat_reservation/features/catalog/presentation/study_notes_provider.dart';
import 'package:library_seat_reservation/features/reservations/data/shared_prefs_reservation_repository.dart';
import 'package:library_seat_reservation/features/reservations/domain/reservation.dart';
import 'package:library_seat_reservation/features/reservations/presentation/my_reservations_screen.dart';
import 'package:library_seat_reservation/features/reservations/presentation/reservations_provider.dart';
import 'package:library_seat_reservation/features/seats/data/in_memory_seat_repository.dart';
import 'package:library_seat_reservation/features/seats/presentation/seats_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/failing_prefs.dart';

/// Recovering from saved data that can no longer be read.
void main() {
  final now = DateTime(2026, 12, 16, 14);
  const reservationsKey = SharedPrefsReservationRepository.storageKey;
  const notesKey = SharedPrefsStudyNoteRepository.storageKey;

  Future<SharedPreferences> startWith(Map<String, Object> stored) async {
    SharedPreferences.setMockInitialValues(stored);
    return SharedPreferences.getInstance();
  }

  Future<void> pumpScreen(
    WidgetTester tester,
    SharedPreferences prefs, {
    bool offerReset = true,
    SavedDataReset? reservationsReset,
  }) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final reservations = SharedPrefsReservationRepository(prefs);
    final notes = SharedPrefsStudyNoteRepository(prefs);

    await tester.pumpWidget(
      ProviderScope(
        retry: (retryCount, error) => null,
        overrides: [
          seatRepositoryProvider.overrideWithValue(
            InMemorySeatRepository(initialSeats: const []),
          ),
          reservationRepositoryProvider.overrideWithValue(reservations),
          studyNoteRepositoryProvider.overrideWithValue(notes),
          clockProvider.overrideWithValue(() => now),
          if (offerReset) ...[
            resetSavedReservationsProvider.overrideWithValue(
              reservationsReset ?? reservations.clear,
            ),
            resetSavedStudyNotesProvider.overrideWithValue(notes.clear),
          ],
        ],
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: const MyReservationsScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  group('unreadable saved reservations', () {
    testWidgets('Cancel keeps the data, Reset wipes it and recovers', (
      tester,
    ) async {
      final prefs = await startWith({reservationsKey: '{broken'});
      await pumpScreen(tester, prefs);

      expect(find.text('Could not load your reservations.'), findsOneWidget);
      await tester.tap(find.text('Reset saved reservations'));
      await tester.pumpAndSettle();
      expect(find.text('Reset saved reservations?'), findsOneWidget);

      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(find.text('Could not load your reservations.'), findsOneWidget);
      expect(prefs.getString(reservationsKey), '{broken');

      await tester.tap(find.text('Reset saved reservations'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Reset'));
      await tester.pumpAndSettle();

      expect(find.text('Could not load your reservations.'), findsNothing);
      expect(find.text('No active reservation'), findsOneWidget);
      expect(prefs.getString(reservationsKey), isNull);
    });

    testWidgets('a reset that fails says so and keeps the error', (
      tester,
    ) async {
      final prefs = await startWith({reservationsKey: '{broken'});
      await pumpScreen(
        tester,
        prefs,
        reservationsReset: () async => throw StateError('disk full'),
      );

      await tester.tap(find.text('Reset saved reservations'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Reset'));
      await tester.pumpAndSettle();

      expect(
        find.text('Could not reset saved data. Try again.'),
        findsOneWidget,
      );
      expect(find.text('Could not load your reservations.'), findsOneWidget);
    });

    testWidgets('no Reset button when the app cannot wipe the data', (
      tester,
    ) async {
      final prefs = await startWith({reservationsKey: '{broken'});
      await pumpScreen(tester, prefs, offerReset: false);

      expect(find.text('Retry'), findsOneWidget);
      expect(find.text('Reset saved reservations'), findsNothing);
    });
  });

  group('unreadable saved study notes', () {
    testWidgets('Reset wipes only the notes', (tester) async {
      final prefs = await startWith({notesKey: '{broken'});
      await SharedPrefsReservationRepository(prefs).createReservation(
        Reservation(
          id: 'res-1',
          userId: 'dummy-user-id',
          seatId: 'seat-b01',
          seatCode: 'B-01',
          startTime: now,
          endTime: now.add(const Duration(hours: 2)),
          reminderEnabled: false,
          status: ReservationStatus.cancelled,
        ),
      );
      await pumpScreen(tester, prefs);

      expect(find.text('Could not load saved study notes.'), findsOneWidget);
      await tester.ensureVisible(find.text('Reset notes'));
      await tester.tap(find.text('Reset notes'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Reset'));
      await tester.pumpAndSettle();

      expect(find.text('Could not load saved study notes.'), findsNothing);
      expect(find.textContaining('No saved study notes yet'), findsOneWidget);
      expect(prefs.getString(notesKey), isNull);
      expect(prefs.getString(reservationsKey), isNotNull); // untouched
    });
  });

  group('clear()', () {
    test('lets reservations be saved again after corrupt data', () async {
      final prefs = await startWith({reservationsKey: '{broken'});
      final repository = SharedPrefsReservationRepository(prefs);
      expect(repository.getReservations('u'), throwsFormatException);

      await repository.clear();

      expect(await repository.getReservations('u'), isEmpty);
    });

    test('lets study notes be read again after corrupt data', () async {
      final prefs = await startWith({notesKey: '{broken'});
      final repository = SharedPrefsStudyNoteRepository(prefs);
      expect(repository.getNotes('u'), throwsFormatException);

      await repository.clear();

      expect(await repository.getNotes('u'), isEmpty);
    });

    test('a failed wipe is reported to the caller', () async {
      expect(
        SharedPrefsReservationRepository(WriteFailingPreferences()).clear(),
        throwsStateError,
      );
      expect(
        SharedPrefsStudyNoteRepository(WriteFailingPreferences()).clear(),
        throwsStateError,
      );
    });
  });
}
