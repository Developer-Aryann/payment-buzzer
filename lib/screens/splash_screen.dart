import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:payment_tracker_app/Services/database_service.dart';
import 'package:payment_tracker_app/Services/preferences_service.dart';
import 'package:payment_tracker_app/Services/sms_tracker_service.dart';
import 'package:payment_tracker_app/Services/voice_service.dart';
import 'package:payment_tracker_app/theme/app_theme.dart';
import 'package:payment_tracker_app/widgets/permission_sheet.dart';
import 'package:payment_tracker_app/screens/main_navigation_screen.dart';
import 'package:payment_tracker_app/screens/merchant_onboarding_screen.dart';

class SplashScreen extends StatefulWidget {
  final VoidCallback onToggleTheme;
  final ThemeMode currentThemeMode;

  const SplashScreen({
    super.key,
    required this.onToggleTheme,
    required this.currentThemeMode,
  });

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _animController;
  late Animation<double> _scaleAnimation;
  late Animation<double> _fadeAnimation;

  final String _statusText = 'Starting Payment Tracker...';

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );

    _scaleAnimation = CurvedAnimation(
      parent: _animController,
      curve: Curves.easeOutBack,
    );

    _fadeAnimation = CurvedAnimation(
      parent: _animController,
      curve: Curves.easeIn,
    );

    _animController.forward();
    _bootstrap();
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  Future<void> _bootstrap() async {
    final bootTasks = Future.wait([
      DatabaseService()
          .database
          .then((db) => DatabaseService().removeDemoPayments()),
      Permission.sms.isGranted,
      PreferencesService().hasCheckedPermissions(),
      Future.delayed(const Duration(milliseconds: 350)),
    ]);

    SmsTrackerService().init();
    VoiceService().init();

    final results = await bootTasks;
    final isSmsGranted = results[1] as bool;
    final hasChecked = results[2] as bool;

    if (!mounted) return;

    if (!isSmsGranted || !hasChecked) {
      // Show permission rationale bottom sheet
      await PermissionSheet.show(
        context,
        onComplete: _navigateToNextScreen,
      );
    } else {
      await _navigateToNextScreen();
    }
  }

  Future<void> _navigateToNextScreen() async {
    if (!mounted) return;
    final hasOnboarded = await PreferencesService().hasCompletedOnboarding();
    if (!mounted) return;

    if (!hasOnboarded) {
      Navigator.of(context).pushReplacement(
        PageRouteBuilder(
          transitionDuration: const Duration(milliseconds: 400),
          pageBuilder: (context, anim, secondaryAnim) => MerchantOnboardingScreen(
            onToggleTheme: widget.onToggleTheme,
            currentThemeMode: widget.currentThemeMode,
          ),
          transitionsBuilder: (context, anim, secondaryAnim, child) {
            return FadeTransition(opacity: anim, child: child);
          },
        ),
      );
    } else {
      Navigator.of(context).pushReplacement(
        PageRouteBuilder(
          transitionDuration: const Duration(milliseconds: 400),
          pageBuilder: (context, anim, secondaryAnim) => MainNavigationScreen(
            onToggleTheme: widget.onToggleTheme,
            currentThemeMode: widget.currentThemeMode,
          ),
          transitionsBuilder: (context, anim, secondaryAnim, child) {
            return FadeTransition(opacity: anim, child: child);
          },
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF090D16) : const Color(0xFFF8FAFC),
      body: SafeArea(
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Spacer(),

              // Logo Icon
              ScaleTransition(
                scale: _scaleAnimation,
                child: Container(
                  width: 90,
                  height: 90,
                  decoration: BoxDecoration(
                    color: const Color(0xFF047857),
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF059669).withValues(alpha: 0.35),
                        blurRadius: 24,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  child: const Center(
                    child: Icon(
                      Icons.account_balance_wallet_rounded,
                      color: Colors.white,
                      size: 46,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 24),

              // Title
              FadeTransition(
                opacity: _fadeAnimation,
                child: Column(
                  children: [
                    const Text(
                      'Payment Tracker',
                      style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.bold,
                        letterSpacing: -0.5,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Smart Merchant & Payment Ledger',
                      style: TextStyle(
                        fontSize: 13,
                        color: isDark ? Colors.white60 : Colors.black45,
                        letterSpacing: 0.2,
                      ),
                    ),
                  ],
                ),
              ),

              const Spacer(),

              // Status and loading indicator
              SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  valueColor: AlwaysStoppedAnimation<Color>(
                    AppTheme.primaryGreen,
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                _statusText,
                style: TextStyle(
                  fontSize: 12,
                  color: isDark ? Colors.white54 : Colors.black45,
                ),
              ),
              const SizedBox(height: 36),
            ],
          ),
        ),
      ),
    );
  }
}
