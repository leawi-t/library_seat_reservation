import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:library_seat_reservation/features/scanner/data/fake_scanner_service.dart';
import 'package:library_seat_reservation/features/scanner/domain/camera_permission_status.dart';
import 'package:library_seat_reservation/features/scanner/domain/scanner_mode.dart';
import 'package:library_seat_reservation/features/scanner/presentation/scanner_provider.dart';
import 'package:library_seat_reservation/features/seats/domain/seat.dart';
import 'package:library_seat_reservation/features/seats/domain/seat_repository.dart';
import 'package:library_seat_reservation/features/seats/presentation/seats_provider.dart';
import 'package:library_seat_reservation/features/scanner/domain/scanner_service.dart';

class TestSeatRepository implements SeatRepository {
  TestSeatRepository({this.seats = const [], this.shouldThrow = false});

  final List<Seat> seats;
  final bool shouldThrow;

  @override
  Future<List<Seat>> getSeats() async {
    if (shouldThrow) {
      throw Exception('Repository unavailable');
    }
    return seats;
  }

  @override
  Future<Seat?> getSeatById(String id) async {
    throw UnimplementedError();
  }

  @override
  Future<Seat> reserveSeat(String id, {required DateTime until}) async {
    throw UnimplementedError();
  }

  @override
  Future<Seat> releaseSeat(String id) async {
    throw UnimplementedError();
  }
}

class ControlledScannerService implements ScannerService {
  ControlledScannerService(this.permission);

  CameraPermissionStatus permission;

  @override
  Future<CameraPermissionStatus> checkPermission() async => permission;

  @override
  Future<CameraPermissionStatus> requestPermission() async => permission;

  @override
  Future<void> openSettings() async {}

  @override
  Future<String?> scanCode(ScannerMode mode) async => null;
}

Seat makeTestSeat({String id = 'firestore_seat_123', String code = 'A-101'}) {
  return Seat(
    id: id,
    code: code,
    floorArea: 'First Floor',
    hasPowerOutlet: true,
    isQuietZone: false,
    isAvailable: true,
  );
}

ProviderContainer makeContainer(
  CameraPermissionStatus permission, {
  SeatRepository? repository,
}) {
  final container = ProviderContainer(
    overrides: [
      scannerServiceProvider.overrideWithValue(
        FakeScannerService(initialPermission: permission),
      ),
      if (repository != null)
        seatRepositoryProvider.overrideWithValue(repository),
    ],
  );

  addTearDown(container.dispose);
  return container;
}

void main() {
  test('denied permission becomes granted after a re-request', () async {
    final container = makeContainer(CameraPermissionStatus.denied);
    final initial = await container.read(scannerProvider.future);
    expect(initial.permission, CameraPermissionStatus.denied);

    await container.read(scannerProvider.notifier).requestPermission();

    expect(
      container.read(scannerProvider).value!.permission,
      CameraPermissionStatus.granted,
    );
  });

  test(
    'permanently denied stays denied on re-request, settings fixes it',
    () async {
      final container = makeContainer(CameraPermissionStatus.permanentlyDenied);
      await container.read(scannerProvider.future);
      final notifier = container.read(scannerProvider.notifier);

      await notifier.requestPermission();
      expect(
        container.read(scannerProvider).value!.permission,
        CameraPermissionStatus.permanentlyDenied,
      );

      await notifier.openSettings();
      expect(
        container.read(scannerProvider).value!.permission,
        CameraPermissionStatus.granted,
      );
    },
  );

  test('refreshPermission picks up a settings change', () async {
    final service = FakeScannerService(
      initialPermission: CameraPermissionStatus.permanentlyDenied,
    );
    final container = ProviderContainer(
      overrides: [scannerServiceProvider.overrideWithValue(service)],
    );
    addTearDown(container.dispose);
    await container.read(scannerProvider.future);

    await service.openSettings();
    await container.read(scannerProvider.notifier).refreshPermission();

    expect(
      container.read(scannerProvider).value!.permission,
      CameraPermissionStatus.granted,
    );
  });

  test('resolveCode returns the route for a valid code in each mode', () async {
    final container = makeContainer(CameraPermissionStatus.granted);
    await container.read(scannerProvider.future);
    final notifier = container.read(scannerProvider.notifier);

    expect(notifier.resolveCode('A-101'), '/seats/seat_a101');

    notifier.setMode(ScannerMode.bookIsbn);
    expect(notifier.resolveCode('978-1-119-80036-1'), '/catalog/9781119800361');
  });

  test(
    'resolveCode sets an error for invalid input and clears it later',
    () async {
      final container = makeContainer(CameraPermissionStatus.granted);
      await container.read(scannerProvider.future);
      final notifier = container.read(scannerProvider.notifier);

      expect(notifier.resolveCode('hello'), isNull);
      expect(container.read(scannerProvider).value!.errorMessage, isNotNull);

      expect(notifier.resolveCode('A-101'), isNotNull);
      expect(container.read(scannerProvider).value!.errorMessage, isNull);
    },
  );

  test('scan() resolves the simulated scan result to a route', () async {
    final container = makeContainer(CameraPermissionStatus.granted);
    await container.read(scannerProvider.future);

    final route = await container.read(scannerProvider.notifier).scan();

    expect(route, '/seats/seat_a101');
  });

  test('resolveSeatRoute maps a seat code to its Firestore ID', () async {
    final container = makeContainer(
      CameraPermissionStatus.granted,
      repository: TestSeatRepository(seats: [makeTestSeat()]),
    );

    await container.read(scannerProvider.future);

    final result = await container
        .read(scannerProvider.notifier)
        .resolveSeatRoute('/seats/seat_a101');

    expect(result, '/seats/firestore_seat_123');
  });

  test('resolveSeatRoute passes non-seat routes through unchanged', () async {
    final container = makeContainer(
      CameraPermissionStatus.granted,
      repository: TestSeatRepository(),
    );

    await container.read(scannerProvider.future);

    const route = '/catalog/9781119800361';

    final result = await container
        .read(scannerProvider.notifier)
        .resolveSeatRoute(route);

    expect(result, route);
  });

  test(
    'resolveSeatRoute returns original route when repository fails',
    () async {
      final container = makeContainer(
        CameraPermissionStatus.granted,
        repository: TestSeatRepository(shouldThrow: true),
      );

      await container.read(scannerProvider.future);

      const route = '/seats/seat_a101';

      final result = await container
          .read(scannerProvider.notifier)
          .resolveSeatRoute(route);

      expect(result, route);
    },
  );

  test('refreshPermission preserves permanentlyDenied when platform reports denied', () async {
    final service = ControlledScannerService(
      CameraPermissionStatus.permanentlyDenied,
    );

    final container = ProviderContainer(
      overrides: [scannerServiceProvider.overrideWithValue(service)],
    );
    addTearDown(container.dispose);

    await container.read(scannerProvider.future);

    // Android may report denied even when permission is permanently denied.
    service.permission = CameraPermissionStatus.denied;

    await container.read(scannerProvider.notifier).refreshPermission();

    expect(
      container.read(scannerProvider).value!.permission,
      CameraPermissionStatus.permanentlyDenied,
    );
  });
}
