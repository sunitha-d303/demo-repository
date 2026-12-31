import 'package:flutter/material.dart';

import '../services/voice_service.dart';
import '../theme/app_theme.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final VoiceService _voiceService = VoiceService();
  bool _soundEnabled = true;
  bool _vibrationEnabled = true;

  @override
  void initState() {
    super.initState();
    _loadPreferences();
  }

  Future<void> _loadPreferences() async {
    final sound = await _voiceService.isSoundEnabled();
    final vibration = await _voiceService.isVibrationEnabled();
    if (!mounted) return;
    setState(() {
      _soundEnabled = sound;
      _vibrationEnabled = vibration;
    });
  }

  Future<void> _toggleSound(bool value) async {
    setState(() => _soundEnabled = value);
    await _voiceService.setSoundEnabled(value);
    if (value) {
      await _voiceService.speak('Voice alerts enabled.');
    }
  }

  Future<void> _toggleVibration(bool value) async {
    setState(() => _vibrationEnabled = value);
    await _voiceService.setVibrationEnabled(value);
    if (value) {
      await _voiceService.vibrate();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Profile & Settings')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  const CircleAvatar(
                    radius: 28,
                    backgroundColor: AppTheme.primary,
                    child: Text(
                      'S',
                      style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w700),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Sunitha',
                          style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 2),
                        const Text('sunitha@payvoice'),
                      ],
                    ),
                  ),
                  const Icon(Icons.qr_code, color: AppTheme.primary),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),
          Card(
            child: Column(
              children: [
                Semantics(
                  toggled: _soundEnabled,
                  label: 'Voice and sound feedback toggle',
                  child: SwitchListTile(
                    secondary: const Icon(Icons.volume_up_outlined),
                    title: const Text('Voice & Sound Feedback'),
                    subtitle: const Text('Read alerts and confirmations aloud'),
                    value: _soundEnabled,
                    onChanged: _toggleSound,
                  ),
                ),
                const Divider(height: 1),
                Semantics(
                  toggled: _vibrationEnabled,
                  label: 'Vibration feedback toggle',
                  child: SwitchListTile(
                    secondary: const Icon(Icons.vibration),
                    title: const Text('Vibration Feedback'),
                    subtitle: const Text('Gentle haptic feedback for key actions'),
                    value: _vibrationEnabled,
                    onChanged: _toggleVibration,
                  ),
                ),
                const Divider(height: 1),
                const ListTile(
                  leading: Icon(Icons.account_balance_outlined),
                  title: Text('Linked Bank Account'),
                  subtitle: Text('State Bank •••• 4821'),
                  trailing: Icon(Icons.chevron_right),
                ),
                const Divider(height: 1),
                const ListTile(
                  leading: Icon(Icons.security_outlined),
                  title: Text('Security & Privacy'),
                  subtitle: Text('UPI PIN is handled only by your authorized UPI app'),
                  trailing: Icon(Icons.chevron_right),
                ),
                const Divider(height: 1),
                const ListTile(
                  leading: Icon(Icons.help_outline),
                  title: Text('Help & Support'),
                  subtitle: Text('FAQs and dispute assistance'),
                  trailing: Icon(Icons.chevron_right),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
