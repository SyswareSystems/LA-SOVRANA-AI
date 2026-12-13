import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../theme.dart';

/// Scans the login QR code printed from Settings > Mobile App and returns its text.
/// The scanner widget starts and stops the camera itself; problems are shown with their real reason.
class QrScanScreen extends StatefulWidget {
  const QrScanScreen({super.key});
  @override
  State<QrScanScreen> createState() => _QrScanScreenState();
}

class _QrScanScreenState extends State<QrScanScreen> {
  bool _done = false;
  int _attempt = 0; // changing the key rebuilds the scanner ("Try again")

  void _onDetect(BarcodeCapture capture) {
    if (_done) return;
    for (final b in capture.barcodes) {
      final v = (b.rawValue ?? '').trim();
      if (v.startsWith('FLOWARE1|')) {
        _done = true;
        Navigator.pop(context, v);
        return;
      }
    }
  }

  Widget _error(BuildContext context, MobileScannerException error, Widget? child) {
    final denied = error.errorCode == MobileScannerErrorCode.permissionDenied;
    final details = [error.errorCode.name, error.errorDetails?.code, error.errorDetails?.message]
        .where((s) => s != null && s.toString().isNotEmpty)
        .join(' · ');
    return Container(
      color: Colors.black,
      padding: const EdgeInsets.all(24),
      alignment: Alignment.center,
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        const Icon(Icons.no_photography, color: Colors.white, size: 56),
        const SizedBox(height: 12),
        Text(
          denied
              ? 'The camera is not allowed for La Sovrana Orders.\nPhone Settings > Apps > La Sovrana Orders > Permissions > Camera > Allow.'
              : 'The camera could not start.',
          textAlign: TextAlign.center,
          style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 8),
        Text(details, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white54, fontSize: 12)),
        const SizedBox(height: 16),
        FilledButton(onPressed: () => setState(() => _attempt++), child: const Text('Try again')),
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Sign in with user name and password instead', style: TextStyle(color: Colors.white)),
        ),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(title: const Text('Scan your login QR code'), backgroundColor: FwColors.deep),
      body: Stack(
        children: [
          MobileScanner(
            key: ValueKey(_attempt),
            onDetect: _onDetect,
            errorBuilder: _error,
          ),
          IgnorePointer(
            child: Center(
              child: Container(
                width: 250,
                height: 250,
                decoration: BoxDecoration(border: Border.all(color: FwColors.pink, width: 4), borderRadius: BorderRadius.circular(24)),
              ),
            ),
          ),
          const Positioned(
            left: 24,
            right: 24,
            bottom: 40,
            child: IgnorePointer(
              child: Text('Point the camera at the QR code your supplier gave you.',
                  textAlign: TextAlign.center, style: TextStyle(color: Colors.white, fontSize: 16)),
            ),
          ),
        ],
      ),
    );
  }
}
