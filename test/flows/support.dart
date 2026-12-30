// AI-assisted draft; reviewed and verified by Latera Tilahun.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:library_seat_reservation/app.dart';
import 'package:library_seat_reservation/core/providers/clock_provider.dart';
import 'package:library_seat_reservation/features/auth/data/in_memory_auth_repository.dart';
import 'package:library_seat_reservation/features/auth/domain/app_user.dart';
import 'package:library_seat_reservation/features/auth/presentation/auth_provider.dart';
import 'package:library_seat_reservation/features/catalog/data/shared_prefs_study_note_repository.dart';
import 'package:library_seat_reservation/features/catalog/presentation/study_notes_provider.dart';
import 'package:library_seat_reservation/features/notifications/data/fake_notification_service.dart';
import 'package:library_seat_reservation/features/notifications/presentation/notification_providers.dart';
import 'package:library_seat_reservation/features/reservations/data/shared_prefs_reservation_repository.dart';
import 'package:library_seat_reservation/features/reservations/data/shared_prefs_user_preferences_store.dart';
import 'package:library_seat_reservation/features/reservations/domain/reservation_countdown.dart';
import 'package:library_seat_reservation/features/reservations/presentation/preferences_provider.dart';
import 'package:library_seat_reservation/features/reservations/presentation/reservations_provider.dart';
import 'package:library_seat_reservation/features/scanner/data/fake_scanner_service.dart';
import 'package:library_seat_reservation/features/scanner/domain/camera_permission_status.dart';
import 'package:library_seat_reservation/features/scanner/presentation/scanner_provider.dart';
import 'package:library_seat_reservation/features/seats/data/in_memory_seat_repository.dart';
import 'package:library_seat_reservation/features/seats/presentation/seats_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

final fixedNow = DateTime(2026, 12, 22, 10);

/// Starts the whole app (real router, screens and local persistence) with
/// fakes only where it would leave the device: seats, auth, camera.
/// Books and AI use the provider defaults, which are already in memory.
Future<void> pumpApp(
  WidgetTester tester, {
  required SharedPreferences prefs,
  required InMemorySeatRepository seats,
  CameraPermissionStatus camera = CameraPermissionStatus.granted,
  AppUser? signedInUser,
  FakeNotificationService? notifications,
}) async {
  // Tall phone, so flows do not depend on scroll positions.
  tester.view.physicalSize = const Size(420, 1600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  // Use the test keyboard so the device keyboard cannot interfere.
  tester.testTextInput.register();
  await tester.pumpWidget(
    ProviderScope(
      // A new key gives a new scope, like a cold start.
      key: UniqueKey(),
      overrides: [
        clockProvider.overrideWithValue(() => fixedNow),
        authRepositoryProvider.overrideWithValue(
          InMemoryAuthRepository(initialUser: signedInUser),
        ),
        seatRepositoryProvider.overrideWithValue(seats),
        reservationRepositoryProvider.overrideWithValue(
          SharedPrefsReservationRepository(prefs),
        ),
        studyNoteRepositoryProvider.overrideWithValue(
          SharedPrefsStudyNoteRepository(prefs),
        ),
        userPreferencesStoreProvider.overrideWithValue(
          SharedPrefsUserPreferencesStore(prefs),
        ),
        scannerServiceProvider.overrideWithValue(
          FakeScannerService(initialPermission: camera),
        ),
        notificationServiceProvider.overrideWithValue(
          notifications ?? FakeNotificationService(),
        ),
        // A fixed value avoids a real one-second timer.
        reservationCountdownProvider.overrideWith(
          (ref) => Stream.value(
            const ReservationCountdown(
              remaining: Duration(hours: 1),
              total: Duration(hours: 2),
            ),
          ),
        ),
      ],
      child: const App(),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> tapAndSettle(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

/// Taps a bottom navigation destination.
Future<void> openTab(WidgetTester tester, String label) => tapAndSettle(
  tester,
  find.descendant(of: find.byType(NavigationBar), matching: find.text(label)),
);
