import 'package:flutter/material.dart';

import '../services/voice_service.dart';

enum PayVoiceErrorType { microphone, camera, network, scanner, payment }

class PayVoiceErrorHandler {
  static String messageFor(PayVoiceErrorType type, [String? detail]) {
    final base = switch (type) {
      PayVoiceErrorType.microphone =>
        'Microphone is unavailable. Please allow microphone permission or type your details.',
      PayVoiceErrorType.camera =>
        'Camera is unavailable. Please allow camera permission or enter the UPI ID manually.',
      PayVoiceErrorType.network =>
        'No internet connection detected. Please check your network and try again.',
      PayVoiceErrorType.scanner =>
        'Could not read the QR code clearly. Please hold steady and retry.',
      PayVoiceErrorType.payment =>
        'Could not complete the payment request. No money was sent. Please check your UPI app.',
    };
    return (detail != null && detail.trim().isNotEmpty) ? '$base $detail' : base;
  }

  static Future<void> showErrorDialog({
    required BuildContext context,
    required VoiceService voiceService,
    required PayVoiceErrorType type,
    String? detail,
    VoidCallback? onRetry,
    VoidCallback? onCancel,
  }) async {
    final message = messageFor(type, detail);
    await voiceService.vibrate(strong: true);
    await voiceService.speak(message);

    if (!context.mounted) return;
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: const Text('Something went wrong'),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              onCancel?.call();
            },
            child: const Text('Cancel'),
          ),
          if (onRetry != null)
            FilledButton(
              onPressed: () {
                Navigator.pop(ctx);
                onRetry();
              },
              child: const Text('Retry'),
            ),
        ],
      ),
    );
  }
}
