import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:speech_to_text/speech_to_text.dart';

enum VoiceIntent { payment, openHome, openScanner, openPayment, openHistory, openSettings, checkBalance, help, unknown }

class VoiceCommandResult {
  const VoiceCommandResult({
    this.intent = VoiceIntent.unknown,
    this.amount,
    this.recipient,
    required this.rawText,
  });

  final VoiceIntent intent;
  final String? amount;
  final String? recipient;
  final String rawText;
}

class VoiceService {
  static const String wakePhrase = 'hey payvoice';
  static const String greeting = 'Hi, how can I help you?';
  static const String _prefSoundKey = 'payvoice_sound_enabled';
  static const String _prefVibrationKey = 'payvoice_vibration_enabled';

  final FlutterTts _tts = FlutterTts();
  final SpeechToText _stt = SpeechToText();

  bool _ttsReady = false;
  bool _sttReady = false;
  String? _lastSpoken;
  DateTime? _lastSpokenAt;

  bool get isListening => _stt.isListening;

  Future<bool> isSoundEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_prefSoundKey) ?? true;
  }

  Future<void> setSoundEnabled(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_prefSoundKey, enabled);
    if (!enabled) await stopSpeaking();
  }

  Future<bool> isVibrationEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_prefVibrationKey) ?? true;
  }

  Future<void> setVibrationEnabled(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_prefVibrationKey, enabled);
  }

  Future<void> vibrate({bool strong = false}) async {
    if (!await isVibrationEnabled()) return;
    if (strong) {
      await HapticFeedback.mediumImpact();
    } else {
      await HapticFeedback.lightImpact();
    }
  }

  bool containsWakePhrase(String text) {
    final normalized = text.toLowerCase().replaceAll(RegExp(r'\s+'), ' ').trim();
    return normalized.contains(wakePhrase) || normalized.contains('hey pay voice');
  }

  Future<void> initTts() async {
    if (_ttsReady) return;
    try {
      await _tts.setLanguage('en-US');
      await _tts.setSpeechRate(0.48);
      await _tts.setVolume(1.0);
      await _tts.setPitch(1.0);
      _ttsReady = true;
    } catch (e) {
      debugPrint('TTS init error: $e');
    }
  }

  Future<void> speak(String text) async {
    try {
      if (!await isSoundEnabled()) return;
      final now = DateTime.now();
      // Avoid repeating the exact same phrase within 2 seconds.
      if (_lastSpoken == text &&
          _lastSpokenAt != null &&
          now.difference(_lastSpokenAt!) < const Duration(seconds: 2)) {
        return;
      }
      _lastSpoken = text;
      _lastSpokenAt = now;
      await initTts();
      await _tts.stop();
      await _tts.speak(text);
    } catch (e) {
      debugPrint('TTS speak error: $e');
    }
  }

  Future<void> stopSpeaking() async {
    try {
      await _tts.stop();
    } catch (e) {
      debugPrint('TTS stop error: $e');
    }
  }

  Future<String?> ensureMicrophonePermission() async {
    try {
      final status = await Permission.microphone.request();
      if (status.isGranted) return null;
      if (status.isPermanentlyDenied) {
        return 'Microphone permission is permanently denied. Please enable it in app settings.';
      }
      return 'Microphone permission is required for voice payments.';
    } catch (e) {
      debugPrint('Permission error: $e');
      return 'Unable to check microphone permission on this device.';
    }
  }

  Future<String?> startListening({
    required void Function(String recognizedText, bool isFinal) onResult,
    required void Function(String errorMessage) onError,
    required void Function(String status) onStatus,
  }) async {
    final permissionError = await ensureMicrophonePermission();
    if (permissionError != null) return permissionError;

    try {
      if (!_sttReady) {
        _sttReady = await _stt.initialize(
          onError: (error) => onError(error.errorMsg),
          onStatus: onStatus,
        );
      }

      if (!_sttReady) {
        return 'Speech recognition is not available on this device.';
      }

      await stopSpeaking();
      await _stt.listen(
        onResult: (result) => onResult(result.recognizedWords, result.finalResult),
        listenOptions: SpeechListenOptions(
          localeId: 'en_US',
          listenFor: const Duration(seconds: 60),
          pauseFor: const Duration(seconds: 10),
          partialResults: true,
          cancelOnError: true,
          listenMode: ListenMode.dictation,
        ),
      );
      return null;
    } catch (e) {
      debugPrint('STT listen error: $e');
      return 'Could not start voice listening. Please try again.';
    }
  }

  Future<void> stopListening() async {
    try {
      if (_stt.isListening) {
        await _stt.stop();
      }
    } catch (e) {
      debugPrint('STT stop error: $e');
    }
  }

  /// Parses ordinary English speech from any speaker (no voice registration
  /// or biometric verification is used).
  VoiceCommandResult parsePaymentCommand(String text) {
    final cleaned = text.trim();
    final lower = cleaned.toLowerCase();

    if (lower.contains('balance')) {
      return VoiceCommandResult(intent: VoiceIntent.checkBalance, rawText: cleaned);
    }
    if (lower.contains('scan') || lower.contains('qr')) {
      return VoiceCommandResult(intent: VoiceIntent.openScanner, rawText: cleaned);
    }
    if (lower.contains('history') || lower.contains('transaction')) {
      return VoiceCommandResult(intent: VoiceIntent.openHistory, rawText: cleaned);
    }
    if (lower.contains('setting') || lower.contains('profile')) {
      return VoiceCommandResult(intent: VoiceIntent.openSettings, rawText: cleaned);
    }
    if (lower.contains('home') || lower.contains('dashboard')) {
      return VoiceCommandResult(intent: VoiceIntent.openHome, rawText: cleaned);
    }
    if (lower.contains('help')) {
      return VoiceCommandResult(intent: VoiceIntent.help, rawText: cleaned);
    }

    final amountMatch = RegExp(r'(\d+(?:\.\d{1,2})?)').firstMatch(cleaned);
    final toMatch = RegExp(r'\bto\s+([a-zA-Z0-9._@\s]+)$', caseSensitive: false).firstMatch(cleaned);
    final amount = amountMatch?.group(1);
    final recipient = toMatch?.group(1)?.trim();

    if (amount != null || recipient != null) {
      return VoiceCommandResult(
        intent: VoiceIntent.payment,
        amount: amount,
        recipient: recipient,
        rawText: cleaned,
      );
    }

    return VoiceCommandResult(intent: VoiceIntent.unknown, rawText: cleaned);
  }

  Future<void> dispose() async {
    await stopListening();
    await stopSpeaking();
  }
}
