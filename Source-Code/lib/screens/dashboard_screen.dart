import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({
    super.key,
    required this.onOpenScanner,
    required this.onOpenPayment,
    required this.onOpenHistory,
    required this.onOpenSettings,
  });

  final VoidCallback onOpenScanner;
  final VoidCallback onOpenPayment;
  final VoidCallback onOpenHistory;
  final VoidCallback onOpenSettings;

  void _showNotifications(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('No new notifications.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'PayVoice',
                      style: theme.textTheme.headlineMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.5,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Simple & accessible UPI payments',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton.filledTonal(
                onPressed: () => _showNotifications(context),
                tooltip: 'Notifications',
                icon: const Icon(Icons.notifications_outlined),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Semantics(
            label: 'Available balance 24,850 rupees. UPI ID sunitha at payvoice.',
            child: Container(
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [AppTheme.primary, AppTheme.accent],
                ),
                borderRadius: BorderRadius.circular(22),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'AVAILABLE BALANCE',
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.0,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    '₹24,850.00',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 32,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.5,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'UPI ID: sunitha@payvoice',
                    style: TextStyle(color: Colors.white70, fontSize: 13),
                  ),
                  const SizedBox(height: 18),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      FilledButton.icon(
                        onPressed: onOpenPayment,
                        style: FilledButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: AppTheme.primary,
                        ),
                        icon: const Icon(Icons.mic),
                        label: const Text('Pay by Voice'),
                      ),
                      OutlinedButton.icon(
                        onPressed: onOpenScanner,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          side: const BorderSide(color: Colors.white70),
                        ),
                        icon: const Icon(Icons.qr_code_scanner),
                        label: const Text('Scan QR'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 22),
          Text(
            'Quick Actions',
            style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(child: _QuickAction(icon: Icons.send, label: 'Send', onTap: onOpenPayment)),
              const SizedBox(width: 10),
              Expanded(child: _QuickAction(icon: Icons.qr_code_scanner, label: 'Scan', onTap: onOpenScanner)),
              const SizedBox(width: 10),
              Expanded(child: _QuickAction(icon: Icons.history, label: 'History', onTap: onOpenHistory)),
              const SizedBox(width: 10),
              Expanded(child: _QuickAction(icon: Icons.settings, label: 'Settings', onTap: onOpenSettings)),
            ],
          ),
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Recent Transactions',
                style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
              ),
              TextButton(onPressed: onOpenHistory, child: const Text('View all')),
            ],
          ),
          const SizedBox(height: 8),
          _TransactionTile(
            name: 'Fresh Mart Grocery',
            subtitle: 'Today, 10:42 AM • Paid via UPI',
            amount: '-₹640.00',
            isCredit: false,
            onTap: onOpenHistory,
          ),
          const SizedBox(height: 10),
          _TransactionTile(
            name: 'Arjun Kumar',
            subtitle: 'Yesterday, 6:15 PM • Received',
            amount: '+₹1,500.00',
            isCredit: true,
            onTap: onOpenHistory,
          ),
          const SizedBox(height: 10),
          _TransactionTile(
            name: 'City Power Bill',
            subtitle: 'Dec 29, 2:30 PM • AutoPay',
            amount: '-₹1,220.00',
            isCredit: false,
            onTap: onOpenHistory,
          ),
        ],
      ),
    );
  }
}

class _QuickAction extends StatelessWidget {
  const _QuickAction({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
      label: label,
      child: Card(
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 6),
            child: Column(
              children: [
                CircleAvatar(
                  radius: 20,
                  backgroundColor: colors.primaryContainer,
                  child: Icon(icon, size: 20, color: colors.onPrimaryContainer),
                ),
                const SizedBox(height: 8),
                Text(
                  label,
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TransactionTile extends StatelessWidget {
  const _TransactionTile({
    required this.name,
    required this.subtitle,
    required this.amount,
    required this.isCredit,
    required this.onTap,
  });

  final String name;
  final String subtitle;
  final String amount;
  final bool isCredit;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final accent = isCredit ? AppTheme.success : AppTheme.danger;
    return Card(
      child: ListTile(
        onTap: onTap,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        leading: CircleAvatar(
          backgroundColor: accent.withAlpha(24),
          child: Icon(
            isCredit ? Icons.arrow_downward : Icons.arrow_upward,
            color: accent,
            size: 20,
          ),
        ),
        title: Text(name, style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Text(subtitle, style: const TextStyle(fontSize: 12)),
        trailing: Text(
          amount,
          style: TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 15,
            color: accent,
          ),
        ),
      ),
    );
  }
}
