import 'package:flutter/material.dart';

import '../services/voice_service.dart';
import '../theme/app_theme.dart';

class PayScreen extends StatefulWidget {
  const PayScreen({super.key, this.onNavigate});

  final void Function(int tabIndex)? onNavigate;

  @override
  State<PayScreen> createState() => _PayScreenState();
}

class _PayScreenState extends State<PayScreen> {
  final _recipientController = TextEditingController();
  final _amountController = TextEditingController();
  final _noteController = TextEditingController();
  final _voiceService = VoiceService();

  static const _quickAmounts = ['100', '250', '500', '1000'];

  bool _isListening = false;
  bool _wakePhraseEnabled = false;
  String _voiceStatus = 'Tap to speak who and how much you want to pay.';

  @override
  void dispose() {
    _voiceService.dispose();
    _recipientController.dispose();
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _activateGreeting() async {
    setState(() => _voiceStatus = VoiceService.greeting);
    await _voiceService.speak(VoiceService.greeting);
  }

  Future<void> _toggleWakePhrase(bool enabled) async {
    setState(() => _wakePhraseEnabled = enabled);
    if (!enabled) {
      await _voiceService.stopListening();
      if (mounted) {
        setState(() {
          _isListening = false;
          _voiceStatus = 'Wake phrase paused. Use Tap to Speak anytime.';
        });
      }
      return;
    }

    setState(() => _voiceStatus = 'Say "Hey PayVoice" to start...');
    final error = await _voiceService.startListening(
      onResult: (recognizedText, isFinal) async {
        if (!mounted || !_wakePhraseEnabled) return;
        if (_voiceService.containsWakePhrase(recognizedText)) {
          await _voiceService.stopListening();
          if (!mounted) return;
          setState(() {
            _isListening = false;
            _wakePhraseEnabled = false;
          });
          await _activateGreeting();
        }
      },
      onError: (errorMessage) {
        if (!mounted) return;
        setState(() {
          _wakePhraseEnabled = false;
          _isListening = false;
          _voiceStatus = 'Wake phrase unavailable: $errorMessage. Use Tap to Speak.';
        });
      },
      onStatus: (status) {
        if (!mounted) return;
        if (status == 'done' || status == 'notListening') {
          setState(() => _isListening = false);
        }
      },
    );

    if (error != null && mounted) {
      setState(() {
        _wakePhraseEnabled = false;
        _isListening = false;
        _voiceStatus = '$error Use Tap to Speak instead.';
      });
    }
  }

  void _handleConversationTurn(String recognizedText) {
    final lower = recognizedText.toLowerCase().trim();
    if (lower.contains('pin')) {
      const msg = 'For your safety, never speak or enter your UPI PIN inside PayVoice. '
          'Your authorized UPI app will handle PIN entry securely.';
      setState(() => _voiceStatus = msg);
      _voiceService.speak(msg);
      return;
    }
    if (lower.contains('cancel') || lower.contains('never mind')) {
      setState(() {
        _recipientController.clear();
        _amountController.clear();
        _voiceStatus = 'Payment cancelled. Tap to Speak to start again.';
      });
      _voiceService.speak('Okay, payment cancelled.');
      return;
    }

    const explicitConfirmPhrases = {
      'confirm',
      'confirm payment',
      'yes confirm',
      'yes proceed',
      'yes',
    };
    if (explicitConfirmPhrases.contains(lower) &&
        _recipientController.text.trim().isNotEmpty &&
        _amountController.text.trim().isNotEmpty) {
      _handlePay();
      return;
    }

    final parsed = _voiceService.parsePaymentCommand(recognizedText);
    if (parsed.intent == VoiceIntent.openHome) {
      setState(() => _voiceStatus = 'Opening Home.');
      _voiceService.speak('Opening Home.');
      widget.onNavigate?.call(0);
      return;
    }
    if (parsed.intent == VoiceIntent.openScanner) {
      setState(() => _voiceStatus = 'Opening scanner.');
      _voiceService.speak('Opening scanner.');
      widget.onNavigate?.call(1);
      return;
    }
    if (parsed.intent == VoiceIntent.openHistory) {
      setState(() => _voiceStatus = 'Opening transaction history.');
      _voiceService.speak('Opening transaction history.');
      widget.onNavigate?.call(3);
      return;
    }
    if (parsed.intent == VoiceIntent.openSettings) {
      setState(() => _voiceStatus = 'Opening settings.');
      _voiceService.speak('Opening settings.');
      widget.onNavigate?.call(4);
      return;
    }
    if (parsed.intent == VoiceIntent.checkBalance) {
      const msg = 'Your available balance is 24,850 rupees.';
      setState(() => _voiceStatus = msg);
      _voiceService.speak(msg);
      return;
    }
    if (parsed.intent == VoiceIntent.help) {
      const msg = 'You can say open scanner, show transaction history, go home, open settings, or pay 500 to Arjun.';
      setState(() => _voiceStatus = msg);
      _voiceService.speak(msg);
      return;
    }
    String? validAmount;
    if (parsed.amount != null) {
      final numValue = double.tryParse(parsed.amount!);
      if (numValue == null || !numValue.isFinite || numValue <= 0) {
        const msg = 'Please provide a valid amount greater than zero.';
        setState(() => _voiceStatus = msg);
        _voiceService.speak(msg);
        return;
      }
      if (numValue > 100000) {
        const msg = 'Amount exceeds the 1,00,000 rupee UPI limit. Please say a lower amount.';
        setState(() => _voiceStatus = msg);
        _voiceService.speak(msg);
        return;
      }
      validAmount = parsed.amount!;
    }
    setState(() {
      if (validAmount != null) _amountController.text = validAmount;
      if (parsed.recipient != null) _recipientController.text = parsed.recipient!;
    });

    final recipient = _recipientController.text.trim();
    final amount = _amountController.text.trim();

    if (recipient.isEmpty && amount.isEmpty) {
      const prompt = 'Who would you like to pay, and how much?';
      setState(() => _voiceStatus = prompt);
      _voiceService.speak(prompt);
    } else if (recipient.isEmpty) {
      final prompt = 'Who would you like to send $amount rupees to?';
      setState(() => _voiceStatus = prompt);
      _voiceService.speak(prompt);
    } else if (amount.isEmpty) {
      final prompt = 'How much would you like to pay $recipient?';
      setState(() => _voiceStatus = prompt);
      _voiceService.speak(prompt);
    } else {
      final prompt = 'Ready to pay $amount rupees to $recipient. Say confirm to proceed or cancel to stop.';
      setState(() => _voiceStatus = prompt);
      _voiceService.speak(prompt);
    }
  }

  Future<void> _toggleVoiceAssistant() async {
    if (_isListening) {
      await _voiceService.stopListening();
      if (mounted) {
        setState(() {
          _isListening = false;
          _voiceStatus = 'Voice listening stopped.';
        });
      }
      return;
    }

    setState(() {
      _wakePhraseEnabled = false;
      _isListening = true;
      _voiceStatus = 'Listening for up to 60 seconds. Speak freely—I will not interrupt.';
    });

    final error = await _voiceService.startListening(
      onResult: (recognizedText, isFinal) {
        if (!mounted) return;
        setState(() => _voiceStatus = recognizedText.isEmpty ? 'Listening...' : '"$recognizedText"');
        if (isFinal && recognizedText.trim().isNotEmpty) {
          setState(() => _isListening = false);
          _handleConversationTurn(recognizedText);
        }
      },
      onError: (errorMessage) {
        if (!mounted) return;
        setState(() {
          _isListening = false;
          _voiceStatus = 'Voice error: $errorMessage';
        });
        _voiceService.speak('Sorry, there was a speech error. Please try again.');
      },
      onStatus: (status) {
        if (!mounted) return;
        if (status == 'done' || status == 'notListening') {
          setState(() => _isListening = false);
        }
      },
    );

    if (error != null && mounted) {
      setState(() {
        _isListening = false;
        _voiceStatus = error;
      });
      await _voiceService.speak(error);
    }
  }

  Future<void> _handlePay() async {
    final recipient = _recipientController.text.trim();
    final amountStr = _amountController.text.trim();
    final amountVal = double.tryParse(amountStr);
    if (recipient.isEmpty || amountStr.isEmpty) {
      const message = 'Please enter both recipient UPI ID and amount.';
      _voiceService.speak(message);
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text(message)));
      return;
    }
    if (amountVal == null || !amountVal.isFinite || amountVal <= 0) {
      const message = 'Please enter a valid amount greater than zero.';
      _voiceService.speak(message);
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text(message)));
      return;
    }
    if (amountVal > 100000) {
      const message = 'Amount exceeds the 1,00,000 rupee UPI limit.';
      _voiceService.speak(message);
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text(message)));
      return;
    }

    final summary = 'You are about to pay $amountStr rupees to $recipient. '
        'Please confirm, correct the details, or cancel.';
    _voiceService.speak(summary);

    final action = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: const Text('Confirm Payment Details'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Recipient: $recipient', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            Text('Amount: ₹$amountStr', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
            const SizedBox(height: 12),
            const Text('Check both details carefully before proceeding.'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, 'cancel'),
            child: const Text('Cancel Payment'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, 'edit'),
            child: const Text('Correct'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, 'confirm'),
            child: const Text('Confirm'),
          ),
        ],
      ),
    );

    if (!mounted) return;
    if (action == 'cancel') {
      setState(() {
        _recipientController.clear();
        _amountController.clear();
        _noteController.clear();
        _voiceStatus = 'Payment cancelled.';
      });
      _voiceService.speak('Payment cancelled.');
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Payment cancelled.')));
    } else if (action == 'confirm') {
      final doneMsg = 'Payment details confirmed: ₹$amountStr to $recipient (demo UI).';
      _voiceService.speak(doneMsg);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(doneMsg)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Send Money')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        children: [
          Card(
            child: SwitchListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              secondary: const Icon(Icons.hearing, color: AppTheme.primary),
              title: const Text(
                'Wake Phrase ("Hey PayVoice")',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              subtitle: const Text('Say "Hey PayVoice" to hear: "Hi, how can I help you?"'),
              value: _wakePhraseEnabled,
              onChanged: _toggleWakePhrase,
            ),
          ),
          const SizedBox(height: 12),
          Semantics(
            button: true,
            label: _isListening ? 'Stop voice listening' : 'Tap to speak',
            child: Card(
              color: (_isListening ? AppTheme.accent : AppTheme.primary).withAlpha(24),
              child: ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                leading: CircleAvatar(
                  backgroundColor: _isListening ? AppTheme.accent : AppTheme.primary,
                  child: Icon(_isListening ? Icons.mic : Icons.mic_none, color: Colors.white),
                ),
                title: Text(
                  _isListening ? 'Listening...' : 'Tap to Speak',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: Text(_voiceStatus),
                trailing: Icon(_isListening ? Icons.stop_circle_outlined : Icons.chevron_right),
                onTap: _toggleVoiceAssistant,
              ),
            ),
          ),
          const SizedBox(height: 20),
          Text('Recipient', style: theme.textTheme.labelLarge),
          const SizedBox(height: 8),
          TextField(
            controller: _recipientController,
            decoration: const InputDecoration(
              hintText: 'Enter UPI ID or phone number',
              prefixIcon: Icon(Icons.person_outline),
            ),
          ),
          const SizedBox(height: 18),
          Text('Amount (₹)', style: theme.textTheme.labelLarge),
          const SizedBox(height: 8),
          TextField(
            controller: _amountController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(
              hintText: '0.00',
              prefixIcon: Icon(Icons.currency_rupee),
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            children: _quickAmounts
                .map(
                  (amt) => ActionChip(
                    label: Text('₹$amt'),
                    onPressed: () => setState(() => _amountController.text = amt),
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: 18),
          Text('Note (optional)', style: theme.textTheme.labelLarge),
          const SizedBox(height: 8),
          TextField(
            controller: _noteController,
            decoration: const InputDecoration(
              hintText: 'Add a short message',
              prefixIcon: Icon(Icons.edit_note),
            ),
          ),
          const SizedBox(height: 24),
          SizedBox(
            height: 52,
            child: FilledButton.icon(
              onPressed: _handlePay,
              style: FilledButton.styleFrom(
                backgroundColor: AppTheme.primary,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              icon: const Icon(Icons.lock_outline),
              label: const Text(
                'Proceed to Pay',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
