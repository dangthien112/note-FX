import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

/// Mở camera để quét mã QR chứa địa chỉ PC.
/// Trả về String URL hợp lệ (bắt đầu bằng http:// hoặc https://), hoặc null nếu hủy.
class QrScanDialog extends StatefulWidget {
  const QrScanDialog({super.key});

  @override
  State<QrScanDialog> createState() => _QrScanDialogState();
}

class _QrScanDialogState extends State<QrScanDialog> {
  bool _found = false;
  MobileScannerController? _controller;

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: () async {
        await _controller?.dispose();
        return true;
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Quét mã QR máy PC'),
        ),
        body: MobileScanner(
          controller: _controller = MobileScannerController(),
          onDetect: (capture) {
            if (_found) return;
            for (final barcode in capture.barcodes) {
              final raw = barcode.rawValue;
              if (raw != null &&
                  (raw.startsWith('http://') || raw.startsWith('https://'))) {
                _found = true;
                Navigator.pop(context, raw);
                break;
              }
            }
          },
        ),
      ),
    );
  }
}
