import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:library_seat_reservation/features/scanner/data/fake_scanner_service.dart';
import 'package:library_seat_reservation/features/scanner/domain/camera_permission_status.dart';
import 'package:library_seat_reservation/features/scanner/presentation/scanner_provider.dart';
import 'package:library_seat_reservation/features/scanner/presentation/scanner_screen.dart';
import 'package:library_seat_reservation/features/seats/domain/seat.dart';
import 'package:library_seat_reservation/features/seats/domain/seat_repository.dart';
import 'package:library_seat_reservation/features/seats/presentation/seats_provider.dart';

class DelayedSeatRepository implements SeatRepository {
  final Completer<List<Seat>> _seatsCompleter = Completer<List<Seat>>();

  @override
  Future<List<Seat>> getSeats() => _seatsCompleter.future;

  void completeWithSeats(List<Seat> seats) {
    _seatsCompleter.complete(seats);
  }

  @override
  Future<Seat?> getSeatById(String id) async => null;

  @override
  Future<Seat> reserveSeat(String id, {required DateTime until}) async =>
      throw UnimplementedError();

  @override
  Future<Seat> releaseSeat(String id) async => throw UnimplementedError();
}

Future<void> pumpScanner(
  WidgetTester tester,
  CameraPermissionStatus permission, {
  CameraPreviewBuilder? previewBuilder,
  SeatRepository? repository,
  bool tickerModeEnabled = true,
  VoidCallback? onSeatRouteBuilt,
}) async {
  final router = GoRouter(
    routes: [
      GoRoute(path: '/', builder: (context, state) => const ScannerScreen()),
      GoRoute(
        path: '/seats/:seatId',
        builder: (context, state) {
          onSeatRouteBuilt?.call();
          return Scaffold(
            body: Text('opened ${state.pathParameters['seatId']}'),
          );
        },
      ),
    ],
  );

  final container = ProviderContainer(
    overrides: [
      scannerServiceProvider.overrideWithValue(
        FakeScannerService(initialPermission: permission),
      ),
      if (previewBuilder != null)
        cameraPreviewBuilderProvider.overrideWithValue(previewBuilder),
      if (repository != null)
        seatRepositoryProvider.overrideWithValue(repository),
    ],
  );
  addTearDown(container.dispose);
  await container.read(scannerProvider.future);

  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: TickerMode(
        enabled: tickerModeEnabled,
        child: MaterialApp.router(routerConfig: router),
      ),
    ),
  );

  await tester.pump();
  await tester.pump(const Duration(milliseconds: 100));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('granted: shows the viewfinder and the manual field', (
    tester,
  ) async {
    await pumpScanner(tester, CameraPermissionStatus.granted);

    expect(find.text('Point at the desk QR code'), findsOneWidget);
    expect(find.byType(TextField), findsOneWidget);
  });

  testWidgets('denied: shows rationale, manual entry, and recovers on grant', (
    tester,
  ) async {
    await pumpScanner(tester, CameraPermissionStatus.denied);

    expect(find.text('Camera access needed'), findsOneWidget);
    expect(find.byType(TextField), findsOneWidget);

    await tester.tap(find.text('Grant Camera Access'));
    await tester.pumpAndSettle();

    expect(find.text('Point at the desk QR code'), findsOneWidget);
  });

  testWidgets('permanently denied: offers Open App Settings', (tester) async {
    await pumpScanner(tester, CameraPermissionStatus.permanentlyDenied);

    expect(find.text('Open App Settings'), findsOneWidget);
    expect(find.byType(TextField), findsOneWidget);
  });

  testWidgets('unavailable: explains and keeps manual entry', (tester) async {
    await pumpScanner(tester, CameraPermissionStatus.unavailable);

    expect(find.text('Camera unavailable'), findsOneWidget);
    expect(find.byType(TextField), findsOneWidget);
  });

  testWidgets('manual seat code navigates to the seat detail route', (
    tester,
  ) async {
    await pumpScanner(tester, CameraPermissionStatus.denied);

    await tester.enterText(find.byType(TextField), 'A-101');
    await tester.tap(find.widgetWithText(FilledButton, 'Check in'));
    await tester.pumpAndSettle();

    expect(find.text('opened seat_a101'), findsOneWidget);
  });

  testWidgets('invalid manual code shows an error and does not navigate', (
    tester,
  ) async {
    await pumpScanner(tester, CameraPermissionStatus.granted);

    await tester.enterText(find.byType(TextField), 'nonsense');
    await tester.tap(find.widgetWithText(FilledButton, 'Check in'));
    await tester.pumpAndSettle();

    expect(find.text('Enter a seat code like A-101.'), findsOneWidget);
    expect(find.byType(ScannerScreen), findsOneWidget);
  });

  testWidgets('camera preview appears when granted and TickerMode is enabled', (
    tester,
  ) async {
    await pumpScanner(
      tester,
      CameraPermissionStatus.granted,
      previewBuilder: (mode, onCode) => const Text('TEST CAMERA PREVIEW'),
    );

    expect(find.text('TEST CAMERA PREVIEW'), findsOneWidget);
    expect(find.text('Point at the desk QR code'), findsOneWidget);
  });

  testWidgets('camera preview is hidden when TickerMode is disabled', (
    tester,
  ) async {
    await pumpScanner(
      tester,
      CameraPermissionStatus.granted,
      tickerModeEnabled: false,
      previewBuilder: (mode, onCode) => const Text('TEST CAMERA PREVIEW'),
    );

    expect(find.text('TEST CAMERA PREVIEW'), findsNothing);
    expect(find.byType(ScannerScreen), findsOneWidget);

    expect(find.text('Live camera viewfinder (simulated)'), findsOneWidget);
  });
  testWidgets('rapid manual submissions trigger only one navigation', (
    tester,
  ) async {
    final repository = DelayedSeatRepository();
    var seatRouteBuildCount = 0;

    await pumpScanner(
      tester,
      CameraPermissionStatus.denied,
      repository: repository,
      onSeatRouteBuilt: () => seatRouteBuildCount++,
    );

    final field = find.byType(TextField);
    final submitButton = find.widgetWithText(FilledButton, 'Check in');

    // First submission starts navigation, but repository lookup is pending.
    await tester.enterText(field, 'A-101');
    await tester.tap(submitButton);
    await tester.pump();

    // Submit again while the first navigation is still pending.
    await tester.enterText(field, 'A-101');
    await tester.tap(submitButton);
    await tester.pump();

    repository.completeWithSeats([
      const Seat(
        id: 'firestore_seat_123',
        code: 'A-101',
        floorArea: 'First Floor',
        hasPowerOutlet: true,
        isQuietZone: false,
        isAvailable: true,
      ),
    ]);

    await tester.pumpAndSettle();

    expect(find.text('opened firestore_seat_123'), findsOneWidget);
    expect(seatRouteBuildCount, 1);
  });
}
