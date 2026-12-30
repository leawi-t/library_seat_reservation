import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/widgets.dart';

import '../../../core/router/app_routes.dart';
import '../data/fake_scanner_service.dart';
import '../domain/camera_permission_status.dart';
import '../domain/scan_code_parser.dart';
import '../domain/scan_target.dart';
import '../domain/scanner_mode.dart';
import '../domain/scanner_service.dart';
import 'scanner_state.dart';
import '../../seats/presentation/seats_provider.dart';

final scannerServiceProvider = Provider<ScannerService>((ref) {
  return FakeScannerService();
});

typedef CameraPreviewBuilder = Widget Function(
  ScannerMode mode,
  bool Function(String code) onCode,
);

/// Null (the default, used by tests) shows the simulated viewfinder.
final cameraPreviewBuilderProvider = Provider<CameraPreviewBuilder?>(
  (ref) => null,
);

final scannerProvider = AsyncNotifierProvider<ScannerNotifier, ScannerState>(
  ScannerNotifier.new,
);

class ScannerNotifier extends AsyncNotifier<ScannerState> {
  ScannerService get _service => ref.read(scannerServiceProvider);

  @override
  Future<ScannerState> build() async {
    var permission = CameraPermissionStatus.unavailable;
    try {
      permission = await ref.watch(scannerServiceProvider).checkPermission();
    } catch (_) {
      // Hardware / platform error: fall back to manual entry.
    }
    return ScannerState(mode: ScannerMode.deskQr, permission: permission);
  }

  void _update(ScannerState Function(ScannerState current) change) {
    final current = state.value;
    if (current == null) return;
    state = AsyncData(change(current));
  }

  void setMode(ScannerMode mode) {
    _update((s) => s.copyWith(mode: mode, errorMessage: null));
  }

  void clearError() {
    _update((s) => s.copyWith(errorMessage: null));
  }

  Future<void> requestPermission() async {
    try {
      final permission = await _service.requestPermission();
      _update((s) => s.copyWith(permission: permission));
    } catch (error) {
      debugPrint('Could not request camera permission: $error');
    }
  }

  Future<void> openSettings() async {
    try {
      await _service.openSettings();

      final permission = await _service.checkPermission();
      _update((s) => s.copyWith(permission: permission));
    } catch (error) {
      debugPrint('Could not open app settings: $error');
    }
  }

  Future<void> refreshPermission() async {
    final CameraPermissionStatus latest;

    try {
      latest = await _service.checkPermission();
    } catch (error) {
      // Keep what we last knew; manual entry still works.
      debugPrint('Could not refresh camera permission: $error');
      return;
    }

    _update((s) {
      // Android can report "denied" for a permanently denied permission.
      final keep =
          s.permission == CameraPermissionStatus.permanentlyDenied &&
          latest == CameraPermissionStatus.denied;

      return keep ? s : s.copyWith(permission: latest);
    });
  }

  /// Validates a code and returns its destination route.
  ///
  /// Does not modify errorMessage. Safe to call repeatedly
  /// while processing camera frames.
  String? routeFor(String raw) {
    final current = state.value;
    if (current == null) return null;

    final target = ScanCodeParser.parse(current.mode, raw);

    if (target == null) return null;

    return switch (target.type) {
      ScanTargetType.seat => AppRoutes.seatDetail(target.value),
      ScanTargetType.book => AppRoutes.bookDetail(target.value),
    };
  }

  /// Validates manually entered input and updates the error message.
  String? resolveCode(String raw) {
    final current = state.value;
    if (current == null) return null;

    final route = routeFor(raw);

    final message = route != null
        ? null
        : switch (current.mode) {
            ScannerMode.deskQr => 'Enter a seat code like A-101.',
            ScannerMode.bookIsbn => 'Enter a 10 or 13 digit ISBN.',
          };

    _update((s) => s.copyWith(errorMessage: message));

    return route;
  }

  /// Runs one (simulated) camera scan and resolves its result to a route.
  /// Swaps a code-based seat route for the seat's real database ID.
  Future<String> resolveSeatRoute(String route) async {
    final prefix = AppRoutes.seatDetail('seat_');
    if (!route.startsWith(prefix)) return route;
    final code = route.substring(prefix.length);
    try {
      final seats = await ref.read(seatRepositoryProvider).getSeats();
      for (final seat in seats) {
        if (seat.code.replaceAll('-', '').toLowerCase() == code) {
          return AppRoutes.seatDetail(seat.id);
        }
      }
    } catch (_) {
      // The seat screen will report the problem.
    }
    return route;
  }

  Future<String?> scan() async {
    final mode = state.value?.mode;
    if (mode == null) return null;
    final code = await _service.scanCode(mode);
    if (code == null) return null;
    return resolveCode(code);
  }
}
