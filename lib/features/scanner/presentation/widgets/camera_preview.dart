import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../domain/scanner_mode.dart';

class CameraPreview extends StatefulWidget {
  const CameraPreview({super.key, required this.mode, required this.onCode});

  final ScannerMode mode;

  /// Returns true if the code was accepted.
  final bool Function(String code) onCode;

  @override
  State<CameraPreview> createState() => _CameraPreviewState();
}

class _CameraPreviewState extends State<CameraPreview> {
  late final MobileScannerController _controller = MobileScannerController(
    formats: widget.mode == ScannerMode.deskQr
        ? const [BarcodeFormat.qrCode]
        : const [BarcodeFormat.ean13],
  );
  bool _handled = false;

  void _onDetect(BarcodeCapture capture) {
    if (_handled) return;
    for (final barcode in capture.barcodes) {
      final code = barcode.rawValue;
      if (code != null && widget.onCode(code)) {
        _handled = true;
        return;
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 4 / 3,
      child: MobileScanner(
        controller: _controller,
        onDetect: _onDetect,
        errorBuilder: (context, error) => const Center(
          child: Text('Camera unavailable. Enter the code below.'),
        ),
      ),
    );
  }
}
