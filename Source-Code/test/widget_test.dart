import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:rainwater_calculator/app.dart';
import 'package:rainwater_calculator/services/upi_service.dart';
import 'package:rainwater_calculator/services/voice_service.dart';
import 'package:rainwater_calculator/utils/error_handler.dart';

void main() {
  testWidgets('PayVoice app shell navigates between all 5 tabs', (tester) async {
    await tester.pumpWidget(const PayVoiceApp());
    final nav = find.byType(NavigationBar);

    expect(find.text('PayVoice'), findsOneWidget);
    expect(find.descendant(of: nav, matching: find.text('Home')), findsOneWidget);
    expect(find.descendant(of: nav, matching: find.text('Scanner')), findsOneWidget);
    expect(find.descendant(of: nav, matching: find.text('Payment')), findsOneWidget);
    expect(find.descendant(of: nav, matching: find.text('History')), findsOneWidget);
    expect(find.descendant(of: nav, matching: find.text('Settings')), findsOneWidget);

    await tester.tap(find.descendant(of: nav, matching: find.text('Scanner')));
    await tester.pump();
    expect(find.text('Scan QR Code'), findsOneWidget);

    await tester.tap(find.descendant(of: nav, matching: find.text('Payment')));
    await tester.pump();
    expect(find.text('Send Money'), findsOneWidget);
    expect(find.text('Tap to Speak'), findsOneWidget);

    await tester.tap(find.descendant(of: nav, matching: find.text('History')));
    await tester.pump();
    expect(find.text('Transaction History'), findsOneWidget);
    expect(find.text('Mock / Demo'), findsOneWidget);

    await tester.tap(find.descendant(of: nav, matching: find.text('Settings')));
    await tester.pump();
    expect(find.text('Profile & Settings'), findsOneWidget);
    expect(find.text('Voice & Sound Feedback'), findsOneWidget);
    expect(find.text('Vibration Feedback'), findsOneWidget);
  });

  group('VoiceService parsing', () {
    final voice = VoiceService();

    test('detects wake phrase', () {
      expect(voice.containsWakePhrase('Hey PayVoice'), isTrue);
      expect(voice.containsWakePhrase('hey pay voice please help'), isTrue);
      expect(voice.containsWakePhrase('hello world'), isFalse);
    });

    test('parses payment and navigation commands', () {
      final pay = voice.parsePaymentCommand('pay 500 to Arjun');
      expect(pay.intent, VoiceIntent.payment);
      expect(pay.amount, '500');
      expect(pay.recipient, 'Arjun');

      expect(voice.parsePaymentCommand('open scanner').intent, VoiceIntent.openScanner);
      expect(voice.parsePaymentCommand('show transaction history').intent, VoiceIntent.openHistory);
      expect(voice.parsePaymentCommand('open settings').intent, VoiceIntent.openSettings);
      expect(voice.parsePaymentCommand('go home').intent, VoiceIntent.openHome);
      expect(voice.parsePaymentCommand('check balance').intent, VoiceIntent.checkBalance);
      expect(voice.parsePaymentCommand('help').intent, VoiceIntent.help);
    });
  });

  group('UpiService safety', () {
    test('mock mode never reports verified success', () async {
      final service = UpiService();
      final result = await service.initiatePayment(
        const UpiPaymentRequest(
          payeeVpa: 'merchant@upi',
          payeeName: 'Demo Merchant',
          amount: 100,
        ),
      );
      expect(result.isMock, isTrue);
      expect(result.providerVerified, isFalse);
      expect(result.status, TransactionStatus.unknown);
      expect(result.toSpokenMessage().toLowerCase(), isNot(contains('successful')));
    });

    test('builds valid upi://pay intent URI', () {
      const req = UpiPaymentRequest(
        payeeVpa: 'arjun@upi',
        payeeName: 'Arjun',
        amount: 250.5,
      );
      final uri = req.toUpiUri();
      expect(uri.scheme, 'upi');
      expect(uri.host, 'pay');
      expect(uri.queryParameters['pa'], 'arjun@upi');
      expect(uri.queryParameters['am'], '250.50');
    });
  });

  test('PayVoiceErrorHandler covers all error types', () {
    for (final type in PayVoiceErrorType.values) {
      expect(PayVoiceErrorHandler.messageFor(type), isNotEmpty);
    }
  });
}
