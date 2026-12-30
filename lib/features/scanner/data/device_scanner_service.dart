import 'package:permission_handler/permission_handler.dart';

import '../domain/camera_permission_status.dart';
import '../domain/scanner_mode.dart';
import '../domain/scanner_service.dart';

class DeviceScannerService implements ScannerService {
  @override
  Future<CameraPermissionStatus> checkPermission() async =>
      _map(await Permission.camera.status);

  @override
  Future<CameraPermissionStatus> requestPermission() async =>
      _map(await Permission.camera.request());

  @override
  Future<void> openSettings() async {
    await openAppSettings();
  }

  /// The live preview reports codes itself.
  @override
  Future<String?> scanCode(ScannerMode mode) async => null;

  CameraPermissionStatus _map(PermissionStatus status) {
    if (status.isGranted) return CameraPermissionStatus.granted;
    if (status.isPermanentlyDenied) {
      return CameraPermissionStatus.permanentlyDenied;
    }
    if (status.isRestricted) return CameraPermissionStatus.unavailable;
    return CameraPermissionStatus.denied;
  }
}
