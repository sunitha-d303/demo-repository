import 'package:flutter/material.dart';

import 'screens/calculator_screen.dart';
import 'screens/dashboard_screen.dart';
import 'screens/guide_screen.dart';
import 'screens/history_screen.dart';
import 'screens/scanner_screen.dart';
import 'theme/app_theme.dart';

class PayVoiceApp extends StatefulWidget {
  const PayVoiceApp({super.key});

  @override
  State<PayVoiceApp> createState() => _PayVoiceAppState();
}

class _PayVoiceAppState extends State<PayVoiceApp> {
  final ThemeMode _themeMode = ThemeMode.system;
  int _selectedIndex = 0;

  void _goToTab(int index) {
    setState(() => _selectedIndex = index);
  }

  @override
  Widget build(BuildContext context) {
    final destinations = <Widget>[
      DashboardScreen(
        onOpenScanner: () => _goToTab(1),
        onOpenPayment: () => _goToTab(2),
        onOpenHistory: () => _goToTab(3),
        onOpenSettings: () => _goToTab(4),
      ),
      ScannerScreen(
        onScanSuccess: () => _goToTab(2),
        onEnterManually: () => _goToTab(2),
      ),
      PayScreen(onNavigate: _goToTab),
      const HistoryScreen(),
      const ProfileScreen(),
    ];

    return MaterialApp(
      title: 'PayVoice',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: _themeMode,
      home: Scaffold(
        body: IndexedStack(index: _selectedIndex, children: destinations),
        bottomNavigationBar: NavigationBar(
          selectedIndex: _selectedIndex,
          onDestinationSelected: _goToTab,
          labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home),
              label: 'Home',
              tooltip: 'Go to Home dashboard',
            ),
            NavigationDestination(
              icon: Icon(Icons.qr_code_scanner_outlined),
              selectedIcon: Icon(Icons.qr_code_scanner),
              label: 'Scanner',
              tooltip: 'Scan a UPI QR code',
            ),
            NavigationDestination(
              icon: Icon(Icons.send_outlined),
              selectedIcon: Icon(Icons.send),
              label: 'Payment',
              tooltip: 'Make a UPI payment',
            ),
            NavigationDestination(
              icon: Icon(Icons.receipt_long_outlined),
              selectedIcon: Icon(Icons.receipt_long),
              label: 'History',
              tooltip: 'View transaction history',
            ),
            NavigationDestination(
              icon: Icon(Icons.settings_outlined),
              selectedIcon: Icon(Icons.settings),
              label: 'Settings',
              tooltip: 'Open settings and profile',
            ),
          ],
        ),
      ),
    );
  }
}
