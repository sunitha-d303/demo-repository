import 'package:flutter/material.dart';

import '../services/voice_service.dart';
import '../theme/app_theme.dart';

enum _RecordType { verified, pending, mock }

class _HistoryRecord {
  const _HistoryRecord({
    required this.name,
    required this.date,
    required this.amount,
    required this.isCredit,
    required this.status,
    required this.referenceId,
  });

  final String name;
  final String date;
  final String amount;
  final bool isCredit;
  final _RecordType status;
  final String referenceId;

  String get statusLabel => switch (status) {
        _RecordType.verified => 'Verified',
        _RecordType.pending => 'Pending',
        _RecordType.mock => 'Mock / Demo',
      };
}

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  final VoiceService _voiceService = VoiceService();
  String _filter = 'All';

  static const _transactions = [
    _HistoryRecord(
      name: 'Fresh Mart Grocery',
      date: 'Today, 10:42 AM',
      amount: '-₹640.00',
      isCredit: false,
      status: _RecordType.verified,
      referenceId: 'UPI2026123101',
    ),
    _HistoryRecord(
      name: 'Arjun Kumar',
      date: 'Yesterday, 6:15 PM',
      amount: '+₹1,500.00',
      isCredit: true,
      status: _RecordType.verified,
      referenceId: 'UPI2026123045',
    ),
    _HistoryRecord(
      name: 'City Power Bill',
      date: 'Dec 29, 2:30 PM',
      amount: '-₹1,220.00',
      isCredit: false,
      status: _RecordType.pending,
      referenceId: 'UPI2026122912',
    ),
    _HistoryRecord(
      name: 'Demo Merchant',
      date: 'Dec 28, 4:10 PM',
      amount: '-₹100.00',
      isCredit: false,
      status: _RecordType.mock,
      referenceId: 'MOCK-1766918400',
    ),
    _HistoryRecord(
      name: 'Meera Nair',
      date: 'Dec 27, 11:05 AM',
      amount: '+₹800.00',
      isCredit: true,
      status: _RecordType.verified,
      referenceId: 'UPI2026122709',
    ),
  ];

  @override
  void dispose() {
    _voiceService.dispose();
    super.dispose();
  }

  void _readRecordAloud(_HistoryRecord tx) {
    final direction = tx.isCredit ? 'received from' : 'paid to';
    final msg = '${tx.statusLabel} transaction. ${tx.amount} $direction ${tx.name} on ${tx.date}. '
        'Reference ${tx.referenceId}.';
    _voiceService.speak(msg);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  Color _badgeColor(_RecordType status) => switch (status) {
        _RecordType.verified => AppTheme.success,
        _RecordType.pending => Colors.orange.shade800,
        _RecordType.mock => Colors.blueGrey,
      };

  @override
  Widget build(BuildContext context) {
    final items = _transactions.where((tx) {
      if (_filter == 'Paid') return !tx.isCredit;
      if (_filter == 'Received') return tx.isCredit;
      if (_filter == 'Pending') return tx.status == _RecordType.pending;
      if (_filter == 'Mock') return tx.status == _RecordType.mock;
      return true;
    }).toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Transaction History')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: ['All', 'Paid', 'Received', 'Pending', 'Mock']
                .map(
                  (label) => ChoiceChip(
                    label: Text(label),
                    selected: _filter == label,
                    onSelected: (_) => setState(() => _filter = label),
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: 16),
          for (final tx in items) ...[
            Semantics(
              button: true,
              label: '${tx.statusLabel} ${tx.amount} ${tx.name} ${tx.date}. Tap to hear details.',
              child: Card(
                child: ListTile(
                  onTap: () => _readRecordAloud(tx),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  leading: CircleAvatar(
                    backgroundColor: (tx.isCredit ? AppTheme.success : AppTheme.danger).withAlpha(24),
                    child: Icon(
                      tx.isCredit ? Icons.arrow_downward : Icons.arrow_upward,
                      color: tx.isCredit ? AppTheme.success : AppTheme.danger,
                      size: 20,
                    ),
                  ),
                  title: Text(tx.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${tx.date} • ${tx.referenceId}', style: const TextStyle(fontSize: 12)),
                      const SizedBox(height: 4),
                      Text(
                        tx.statusLabel,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: _badgeColor(tx.status),
                        ),
                      ),
                    ],
                  ),
                  trailing: Text(
                    tx.amount,
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                      color: tx.isCredit ? AppTheme.success : AppTheme.danger,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
          ],
        ],
      ),
    );
  }
}
