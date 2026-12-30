// AI-assisted draft; reviewed and verified by Latera Tilahun.
// End-to-end widget tests for the user stories in PROPOSAL.md section 5.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:library_seat_reservation/features/auth/domain/app_user.dart';
import 'package:library_seat_reservation/features/notifications/data/fake_notification_service.dart';
import 'package:library_seat_reservation/features/reservations/data/shared_prefs_reservation_repository.dart';
import 'package:library_seat_reservation/features/scanner/domain/camera_permission_status.dart';
import 'package:library_seat_reservation/features/seats/data/in_memory_seat_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/prefs_support.dart';
import 'support.dart';

void main() {
  const signedInUser = AppUser(
    uid: 'dummy-user-id',
    email: 'student@aau.edu.et',
    displayName: 'Test Student',
  );
  late SharedPreferences prefs;
  late InMemorySeatRepository seats;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    seats = InMemorySeatRepository(clock: () => fixedNow);
  });

  Future<void> bookA102(WidgetTester tester) async {
    await tapAndSettle(tester, find.text('A-102'));
    await tapAndSettle(tester, find.text('Reserve seat A-102'));
  }

  testWidgets('stories 1, 2, 7: filter, reserve, then cancel', (tester) async {
    await pumpApp(
      tester,
      prefs: prefs,
      seats: seats,
      signedInUser: signedInUser,
    );

    await tapAndSettle(tester, find.text('Power Outlet'));
    expect(find.text('A-101'), findsNothing);

    await tapAndSettle(tester, find.text('A-102'));
    expect(find.text('Seat A-102'), findsOneWidget);
    await tapAndSettle(tester, find.text('1 hour'));
    await tapAndSettle(tester, find.text('Reserve seat A-102'));

    // Lands on My reservations.
    expect(find.text('My reservations'), findsOneWidget);
    expect(find.text('Seat A-102'), findsOneWidget);
    expect((await seats.getSeatById('seat_a102'))!.isAvailable, isFalse);

    await tapAndSettle(tester, find.text('Cancel reservation'));
    await tapAndSettle(tester, find.text('Yes, cancel'));

    expect(find.text('No active reservation'), findsOneWidget);
    expect((await seats.getSeatById('seat_a102'))!.isAvailable, isTrue);
  });

  testWidgets('story 2: the booking is still shown after a restart', (
    tester,
  ) async {
    await pumpApp(
      tester,
      prefs: prefs,
      seats: seats,
      signedInUser: signedInUser,
    );
    await bookA102(tester);

    await pumpApp(
      tester,
      prefs: await simulateRestart(prefs),
      seats: seats,
      signedInUser: signedInUser,
    );
    await openTab(tester, 'Mine');

    expect(find.text('Seat A-102'), findsOneWidget);
  });

  testWidgets('story 5: booking schedules a reminder', (tester) async {
    final notifications = FakeNotificationService();
    await pumpApp(
      tester,
      prefs: prefs,
      seats: seats,
      signedInUser: signedInUser,
      notifications: notifications,
    );
    await bookA102(tester);

    final reminder = notifications.scheduled.values.single;
    expect(reminder.title, startsWith('Seat A-102 ends in'));
    expect(reminder.at.isAfter(fixedNow), isTrue);
  });

  testWidgets('story 5: a turned-off reminder is saved, not scheduled', (
    tester,
  ) async {
    final notifications = FakeNotificationService();
    await pumpApp(
      tester,
      prefs: prefs,
      seats: seats,
      signedInUser: signedInUser,
      notifications: notifications,
    );
    await tapAndSettle(tester, find.text('A-102'));
    await tapAndSettle(tester, find.textContaining('Remind me'));
    await tapAndSettle(tester, find.text('Reserve seat A-102'));

    final saved = await SharedPrefsReservationRepository(prefs)
        .getReservations('dummy-user-id');
    expect(saved.single.reminderEnabled, isFalse);
    expect(notifications.scheduled, isEmpty);
  });

  testWidgets('a second booking is refused while one is active', (
    tester,
  ) async {
    await pumpApp(
      tester,
      prefs: prefs,
      seats: seats,
      signedInUser: signedInUser,
    );
    await bookA102(tester);

    // The first tap returns to the tab, the second goes to its root.
    await openTab(tester, 'Seats');
    await openTab(tester, 'Seats');
    await tapAndSettle(tester, find.text('A-101'));
    await tapAndSettle(tester, find.text('Reserve seat A-101'));

    expect(
      find.text('You already have an active reservation. Cancel it first.'),
      findsOneWidget,
    );
    expect((await seats.getSeatById('seat_a101'))!.isAvailable, isTrue);
  });

  testWidgets('guest booking shows sign-in prompt and keeps seat free', (
    tester,
  ) async {
    await pumpApp(tester, prefs: prefs, seats: seats);
    await bookA102(tester);

    expect(
      find.text('Please sign in under Mine → Account to reserve a seat.'),
      findsOneWidget,
    );
    expect((await seats.getSeatById('seat_a102'))!.isAvailable, isTrue);
  });

  testWidgets('story 3: a typed or scanned desk code opens the seat', (
    tester,
  ) async {
    await pumpApp(tester, prefs: prefs, seats: seats);
    await openTab(tester, 'Scan');

    await tester.enterText(find.byType(TextField), 'hello');
    await tapAndSettle(tester, find.text('Check in'));
    expect(find.text('Enter a seat code like A-101.'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'B-201');
    await tapAndSettle(tester, find.text('Check in'));
    expect(find.text('Seat B-201'), findsOneWidget);

    await openTab(tester, 'Scan');
    await tapAndSettle(tester, find.text('Simulate scan'));
    expect(find.text('Seat A-101'), findsOneWidget);
  });

  testWidgets('story 3: without camera access, ISBN entry still opens a book', (
    tester,
  ) async {
    await pumpApp(
      tester,
      prefs: prefs,
      seats: seats,
      camera: CameraPermissionStatus.permanentlyDenied,
    );
    await openTab(tester, 'Scan');
    expect(find.text('Open App Settings'), findsOneWidget);

    await tapAndSettle(tester, find.text('Book ISBN'));
    await tester.enterText(find.byType(TextField), '9781119320913');
    await tapAndSettle(tester, find.text('Look up'));

    expect(find.text('Book details'), findsOneWidget);
    expect(find.text('Operating System Concepts'), findsOneWidget);
  });

  testWidgets('story 4: search the catalog and open a result', (tester) async {
    await pumpApp(tester, prefs: prefs, seats: seats);
    await openTab(tester, 'Catalog');

    await tester.enterText(find.byType(TextField), 'Tanenbaum');
    await tester.pump(const Duration(milliseconds: 400)); // search debounce
    await tester.pumpAndSettle();
    expect(find.text('Clean Architecture'), findsNothing);

    await tapAndSettle(tester, find.text('Modern Operating Systems'));
    expect(find.text('Book details'), findsOneWidget);

    await tapAndSettle(tester, find.byTooltip('Back to catalog'));
    await tester.enterText(find.byType(TextField), 'zzzz');
    final noMatch = find.text('No books match "zzzz".');
    for (var i = 0; i < 50 && noMatch.evaluate().isEmpty; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(noMatch, findsOneWidget);
  });

  testWidgets('story 6: consent, generate, save, reopen and delete a note', (
    tester,
  ) async {
    await pumpApp(tester, prefs: prefs, seats: seats);
    await openTab(tester, 'Catalog');
    await tapAndSettle(tester, find.text('Operating System Concepts'));

    await tapAndSettle(tester, find.text('Generate AI study summary'));
    expect(find.text('Before we use AI'), findsOneWidget);
    await tapAndSettle(tester, find.text('I agree'));
    await tapAndSettle(tester, find.text('Confirm & Save to Notes'));

    await openTab(tester, 'Mine');
    await tapAndSettle(tester, find.text('Operating System Concepts'));
    expect(find.text('Saved study note'), findsOneWidget);

    await tapAndSettle(tester, find.byTooltip('Delete note'));
    await tapAndSettle(tester, find.text('Delete'));
    expect(find.textContaining('No saved study notes yet'), findsOneWidget);
  });

  testWidgets('story 8: preferences survive a restart', (tester) async {
    await pumpApp(tester, prefs: prefs, seats: seats);
    await openTab(tester, 'Mine');

    await tapAndSettle(tester, find.text('AI summaries consent'));
    await tapAndSettle(tester, find.text('10 min'));
    await tapAndSettle(tester, find.text('30 min').last);

    await pumpApp(tester, prefs: await simulateRestart(prefs), seats: seats);
    await openTab(tester, 'Mine');

    expect(find.text('30 min'), findsOneWidget);
    final consent = tester.widget<SwitchListTile>(
      find.widgetWithText(SwitchListTile, 'AI summaries consent'),
    );
    expect(consent.value, isTrue);
  });

  testWidgets('account: sign in, then sign out', (tester) async {
    await pumpApp(tester, prefs: prefs, seats: seats);
    await openTab(tester, 'Mine');

    await tester.enterText(
      find.widgetWithText(TextField, 'University email'),
      'student@aau.edu.et',
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Password'),
      'password123',
    );
    await tapAndSettle(tester, find.widgetWithText(FilledButton, 'Sign in'));
    expect(find.text('Test Student'), findsOneWidget);

    await tapAndSettle(tester, find.text('Sign out'));
    expect(find.text('University email'), findsOneWidget);
  });
}
