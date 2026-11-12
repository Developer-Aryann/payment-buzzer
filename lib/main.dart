import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:payment_tracker_app/Services/preferences_service.dart';
import 'package:payment_tracker_app/Services/sms_tracker_service.dart';
import 'package:payment_tracker_app/Services/voice_service.dart';
import 'package:payment_tracker_app/screens/splash_screen.dart';
import 'package:payment_tracker_app/theme/app_theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Set preferred orientations & system overlay
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  // Eagerly initialize tracker channel listener and soundbox voice service
  SmsTrackerService().init();
  VoiceService().init();

  final savedThemeMode = await PreferencesService().getThemeMode();

  runApp(PaymentTrackerApp(initialThemeMode: savedThemeMode));
}

class PaymentTrackerApp extends StatefulWidget {
  final ThemeMode initialThemeMode;

  const PaymentTrackerApp({
    super.key,
    this.initialThemeMode = ThemeMode.system,
  });

  @override
  State<PaymentTrackerApp> createState() => _PaymentTrackerAppState();
}

class _PaymentTrackerAppState extends State<PaymentTrackerApp> {
  late ThemeMode _themeMode;

  @override
  void initState() {
    super.initState();
    _themeMode = widget.initialThemeMode;
  }

  void _toggleTheme() {
    setState(() {
      if (_themeMode == ThemeMode.dark) {
        _themeMode = ThemeMode.light;
      } else if (_themeMode == ThemeMode.light) {
        _themeMode = ThemeMode.dark;
      } else {
        final brightness =
            WidgetsBinding.instance.platformDispatcher.platformBrightness;
        _themeMode =
            brightness == Brightness.dark ? ThemeMode.light : ThemeMode.dark;
      }
      PreferencesService().saveThemeMode(_themeMode);
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Payment Tracker',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme(),
      darkTheme: AppTheme.darkTheme(),
      themeMode: _themeMode,
      home: SplashScreen(
        onToggleTheme: _toggleTheme,
        currentThemeMode: _themeMode,
      ),
    );
  }
}
