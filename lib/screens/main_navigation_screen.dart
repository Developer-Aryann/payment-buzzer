import 'package:flutter/material.dart';
import 'package:payment_tracker_app/screens/dashboard_tab.dart';
import 'package:payment_tracker_app/screens/analytics_tab.dart';
import 'package:payment_tracker_app/screens/profile_tab.dart';
import 'package:payment_tracker_app/theme/app_theme.dart';

class MainNavigationScreen extends StatefulWidget {
  final VoidCallback onToggleTheme;
  final ThemeMode currentThemeMode;

  const MainNavigationScreen({
    super.key,
    required this.onToggleTheme,
    required this.currentThemeMode,
  });

  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen> {
  int _currentIndex = 0;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: [
          DashboardTab(
            key: const PageStorageKey('dashboard_tab'),
            onToggleTheme: widget.onToggleTheme,
            currentThemeMode: widget.currentThemeMode,
          ),
          const AnalyticsTab(
            key: PageStorageKey('analytics_tab'),
          ),
          ProfileTab(
            key: const PageStorageKey('profile_tab'),
            onToggleTheme: widget.onToggleTheme,
            currentThemeMode: widget.currentThemeMode,
          ),
        ],
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF0F172A) : Colors.white,
          border: Border(
            top: BorderSide(
              color: isDark ? const Color(0xFF1E293B) : const Color(0xFFE2E8F0),
              width: 1,
            ),
          ),
        ),
        child: NavigationBar(
          selectedIndex: _currentIndex,
          backgroundColor: Colors.transparent,
          indicatorColor: AppTheme.primaryGreen.withValues(alpha: 0.15),
          elevation: 0,
          onDestinationSelected: (index) {
            setState(() => _currentIndex = index);
          },
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.receipt_long_outlined),
              selectedIcon: Icon(Icons.receipt_long_rounded, color: AppTheme.primaryGreen),
              label: 'Transactions',
            ),
            NavigationDestination(
              icon: Icon(Icons.analytics_outlined),
              selectedIcon: Icon(Icons.analytics_rounded, color: AppTheme.primaryGreen),
              label: 'Analytics',
            ),
            NavigationDestination(
              icon: Icon(Icons.person_outline_rounded),
              selectedIcon: Icon(Icons.person_rounded, color: AppTheme.primaryGreen),
              label: 'Profile',
            ),
          ],
        ),
      ),
    );
  }
}
