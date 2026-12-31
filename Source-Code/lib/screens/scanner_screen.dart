import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:permission_handler/permission_handler.dart';

import '../services/voice_service.dart';
import '../theme/app_theme.dart';

class ScannerScreen extends StatefulWidget {
  const ScannerScreen({
    super.key,
    required this.onScanSuccess,
    required this.onEnterManually,
  });

  final VoidCallback onScanSuccess;
  final VoidCallback onEnterManually;

  @override
  State<ScannerScreen> createState() => _ScannerScreenState();
}

class _ScannerScreenState extends State<ScannerScreen> {
  final MobileScannerController _controller = MobileScannerController();
  final VoiceService _voiceService = VoiceService();

  bool _hasPermission = false;
  bool _permissionChecked = false;
  bool _torchOn = false;
  bool _handledScan = false;
  String? _statusMessage;

  @override
  void initState() {
    super.initState();
    _checkCameraPermission();
  }

  @override
  void dispose() {
    _controller.dispose();
    _voiceService.dispose();
    super.dispose();
  }

  Future<void> _checkCameraPermission() async {
    final status = await Permission.camera.request();
    if (!mounted) return;
    setState(() {
      _permissionChecked = true;
      _hasPermission = status.isGranted;
      if (!status.isGranted) {
        _statusMessage = status.isPermanentlyDenied
            ? 'Camera permission is permanently denied. Enable it in settings to scan QR codes.'
            : 'Camera permission is required to scan UPI QR codes.';
      }
    });
  }

  Future<void> _toggleTorch() async {
    try {
      await _controller.toggleTorch();
      if (mounted) setState(() => _torchOn = !_torchOn);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Flashlight is not available on this device.')),
        );
      }
    }
  }

  void _retryScan() {
    setState(() {
      _handledScan = false;
      _statusMessage = null;
    });
    _controller.start();
  }

  static final _vpaPattern = RegExp(r'^[a-zA-Z0-9._-]+@[a-zA-Z0-9]+$');

  Future<void> _onDetect(BarcodeCapture capture) async {
    if (_handledScan) return;
    final rawValue = capture.barcodes.firstOrNull?.rawValue?.trim();
    if (rawValue == null || rawValue.isEmpty) {
      _handleInvalidQr('Unreadable QR code. Please try scanning again.');
      return;
    }

    _handledScan = true;
    await _controller.stop();

    final uri = Uri.tryParse(rawValue);
    final isUpi = uri != null &&
        uri.scheme.toLowerCase() == 'upi' &&
        uri.host.toLowerCase() == 'pay';
    final payeeId = uri?.queryParameters['pa']?.trim() ?? '';
    final payeeName = uri?.queryParameters['pn']?.trim();
    final amountStr = uri?.queryParameters['am']?.trim();

    if (!isUpi) {
      _handleInvalidQr('Unsupported QR code. Only valid UPI payment QR codes are accepted.');
      return;
    }

    if (payeeId.isEmpty || !_vpaPattern.hasMatch(payeeId)) {
      _handleInvalidQr('Invalid UPI QR code: missing or malformed recipient UPI ID.');
      return;
    }

    if (amountStr != null && amountStr.isNotEmpty) {
      final parsedAmount = double.tryParse(amountStr);
      if (parsedAmount == null || !parsedAmount.isFinite || parsedAmount <= 0) {
        _handleInvalidQr('Invalid UPI QR code: amount is not valid.');
        return;
      }
    }

    final displayName = (payeeName != null && payeeName.isNotEmpty) ? payeeName : payeeId;
    final amountText = (amountStr != null && amountStr.isNotEmpty) ? ' for $amountStr rupees' : '';
    final spoken =
        'Unverified UPI QR scanned for $displayName$amountText. Please verify the recipient before paying.';

    if (mounted) {
      setState(() => _statusMessage = spoken);
    }
    await _voiceService.speak(spoken);
    if (mounted) {
      widget.onScanSuccess();
    }
  }

  Future<void> _handleInvalidQr(String message) async {
    if (mounted) {
      setState(() => _statusMessage = message);
    }
    await _voiceService.speak(message);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Scan QR Code'),
        actions: [
          if (_hasPermission)
            IconButton(
              onPressed: _toggleTorch,
              tooltip: _torchOn ? 'Turn off flashlight' : 'Turn on flashlight',
              icon: Icon(_torchOn ? Icons.flash_on : Icons.flash_off),
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: Container(
              height: 300,
              decoration: BoxDecoration(
                color: const Color(0xFF0F172A),
                border: Border.all(color: AppTheme.accent, width: 3),
                borderRadius: BorderRadius.circular(24),
              ),
              child: !_permissionChecked
                  ? const Center(child: CircularProgressIndicator())
                  : _hasPermission
                      ? MobileScanner(controller: _controller, onDetect: _onDetect)
                      : Center(
                          child: Padding(
                            padding: const EdgeInsets.all(20),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.no_photography_outlined, size: 56, color: Colors.white70),
                                const SizedBox(height: 12),
                                Text(
                                  _statusMessage ?? 'Camera permission required.',
                                  style: const TextStyle(color: Colors.white),
                                  textAlign: TextAlign.center,
                                ),
                                const SizedBox(height: 12),
                                FilledButton(
                                  onPressed: _checkCameraPermission,
                                  child: const Text('Grant Camera Permission'),
                                ),
                              ],
                            ),
                          ),
                        ),
            ),
          ),
          if (_statusMessage != null && _hasPermission) ...[
            const SizedBox(height: 16),
            Card(
              child: ListTile(
                leading: const Icon(Icons.qr_code_2, color: AppTheme.primary),
                title: Text(_statusMessage!),
              ),
            ),
          ],
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 50,
                  child: FilledButton.icon(
                    onPressed: _hasPermission ? _retryScan : _checkCameraPermission,
                    style: FilledButton.styleFrom(
                      backgroundColor: AppTheme.primary,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    icon: const Icon(Icons.refresh),
                    label: const Text('Retry Scan'),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: SizedBox(
                  height: 50,
                  child: OutlinedButton.icon(
                    onPressed: _hasPermission ? _toggleTorch : null,
                    style: OutlinedButton.styleFrom(
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    icon: Icon(_torchOn ? Icons.flash_on : Icons.flash_off),
                    label: Text(_torchOn ? 'Light Off' : 'Light On'),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 52,
            child: OutlinedButton.icon(
              onPressed: widget.onEnterManually,
              style: OutlinedButton.styleFrom(
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              icon: const Icon(Icons.keyboard),
              label: const Text(
                'Enter UPI ID Manually',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
