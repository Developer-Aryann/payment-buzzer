import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:payment_tracker_app/Models/payment.dart';
import 'package:payment_tracker_app/Services/preferences_service.dart';

class VoiceService {
  static final VoiceService _instance = VoiceService._internal();
  factory VoiceService() => _instance;
  VoiceService._internal();

  FlutterTts? _flutterTts;
  bool _isInitialized = false;

  Future<void> init() async {
    if (_isInitialized && _flutterTts != null) return;
    try {
      if (_flutterTts == null) {
        _flutterTts = FlutterTts();

        _flutterTts!.setStartHandler(() {
          debugPrint('VoiceService: TTS Started speaking');
        });
        _flutterTts!.setCompletionHandler(() {
          debugPrint('VoiceService: TTS Completed speaking');
        });
        _flutterTts!.setErrorHandler((dynamic msg) {
          debugPrint('VoiceService: TTS Error: $msg');
        });
      }

      if (!kIsWeb && (Platform.isAndroid || Platform.isIOS)) {
        await _flutterTts!.setVolume(1.0);
        await _flutterTts!.setSpeechRate(0.5);
        await _flutterTts!.setPitch(1.0);
        // Avoid awaitSpeakCompletion on Android to prevent method channel blocking/hanging
        await _flutterTts!.awaitSpeakCompletion(false);

        if (Platform.isAndroid) {
          // 0 = QUEUE_FLUSH: immediately interrupt any prior audio and speak
          await _flutterTts!.setQueueMode(0);
          await _flutterTts!.setSilence(0);
        }

        final language = await PreferencesService().getVoiceLanguage();
        await _applyLanguage(language);
      }
      _isInitialized = true;
    } catch (e) {
      debugPrint('VoiceService initialization warning: $e');
    }
  }

  /// Safely configures language with reliable fallbacks for all devices and emulators
  Future<void> _applyLanguage(String language) async {
    if (_flutterTts == null) return;
    try {
      // 1. Try exact requested language (e.g. 'en-IN' or 'hi-IN')
      final dynamic exactRes = await _flutterTts!.setLanguage(language);
      if (exactRes == 1 || exactRes == true) return;

      // 2. Try base language (e.g. 'en' or 'hi')
      final base = language.split('-').first.toLowerCase();
      final dynamic baseRes = await _flutterTts!.setLanguage(base);
      if (baseRes == 1 || baseRes == true) return;

      // 3. Fallback to en-US (available on all Android devices & emulators)
      await _flutterTts!.setLanguage('en-US');
    } catch (_) {
      try {
        await _flutterTts!.setLanguage('en-US');
      } catch (_) {}
    }
  }

  /// Formats amount in readable speech words
  String _formatAmountForSpeech(double amount, {String currencySymbol = '₹'}) {
    final intPart = amount.toInt();
    final decimalPart = ((amount - intPart) * 100).round();

    final currencyName = (currencySymbol == '₹')
        ? 'rupees'
        : (currencySymbol == '\$')
            ? 'dollars'
            : (currencySymbol == '€')
                ? 'euros'
                : (currencySymbol == '£')
                    ? 'pounds'
                    : 'rupees';

    if (decimalPart > 0) {
      return '$intPart $currencyName and $decimalPart paise';
    } else {
      return '$intPart $currencyName';
    }
  }

  /// Generates the soundbox voice announcement phrase
  /// e.g. "You have received 500 rupees from Rahul Sharma in your Google Pay account"
  /// or "Aapko apne Google Pay account mein Rahul Sharma se 500 rupees prapt hue"
  String buildAnnouncementText({
    required double amount,
    required String source,
    required String payer,
    String currencySymbol = '₹',
    String language = 'en-IN',
  }) {
    final amountWords =
        _formatAmountForSpeech(amount, currencySymbol: currencySymbol);

    final cleanSource = source.trim().isEmpty ? 'account' : source.trim();
    final cleanPayer = payer.trim();
    final hasPayer = cleanPayer.isNotEmpty &&
        cleanPayer.toLowerCase() != 'customer' &&
        cleanPayer.toLowerCase() != 'walk-in customer' &&
        cleanPayer.toLowerCase() != 'unknown';

    if (language.startsWith('hi')) {
      // Hindi Soundbox announcement
      if (hasPayer) {
        return 'Aapko apne $cleanSource account mein $cleanPayer se $amountWords prapt hue';
      } else {
        return 'Aapko apne $cleanSource account mein $amountWords prapt hue';
      }
    } else {
      // English Soundbox announcement
      if (hasPayer) {
        return 'You have received $amountWords from $cleanPayer in your $cleanSource account';
      } else {
        return 'You have received $amountWords in your $cleanSource account';
      }
    }
  }

  /// Speaks out the payment announcement in real-time
  Future<bool> announcePayment(
    Payment payment, {
    String currencySymbol = '₹',
  }) async {
    final isEnabled = await PreferencesService().isVoiceAlertEnabled();
    if (!isEnabled) return false;

    await init();
    if (_flutterTts == null) return false;

    try {
      final language = await PreferencesService().getVoiceLanguage();
      await _applyLanguage(language);

      final speechText = buildAnnouncementText(
        amount: payment.amount,
        source: payment.source,
        payer: payment.payer,
        currencySymbol: currencySymbol,
        language: language,
      );

      await _flutterTts!.setVolume(1.0);
      final dynamic result = await _flutterTts!.speak(speechText, focus: true);
      return result == 1 || result == true;
    } catch (e) {
      debugPrint('Voice announcement error: $e');
      return false;
    }
  }

  /// Convert custom text directly to audio via inbuilt TTS
  Future<bool> speakText(String text, {String? customLanguage}) async {
    await init();
    if (_flutterTts == null) return false;
    try {
      final lang = customLanguage ?? await PreferencesService().getVoiceLanguage();
      await _applyLanguage(lang);

      await _flutterTts!.setVolume(1.0);
      final dynamic result = await _flutterTts!.speak(text, focus: true);
      return result == 1 || result == true;
    } catch (e) {
      debugPrint('Speak text error: $e');
      return false;
    }
  }

  /// Test speak a sample soundbox message
  Future<bool> testVoiceAnnouncement({
    String? customLanguage,
    String currencySymbol = '₹',
    String source = 'Google Pay',
    String payer = 'Rahul Sharma',
    double amount = 500.0,
  }) async {
    await init();
    if (_flutterTts == null) return false;

    try {
      final lang =
          customLanguage ?? await PreferencesService().getVoiceLanguage();
      await _applyLanguage(lang);

      final speechText = buildAnnouncementText(
        amount: amount,
        source: source,
        payer: payer,
        currencySymbol: currencySymbol,
        language: lang,
      );

      await _flutterTts!.setVolume(1.0);
      final dynamic result = await _flutterTts!.speak(speechText, focus: true);
      return result == 1 || result == true;
    } catch (e) {
      debugPrint('Test voice announcement error: $e');
      return false;
    }
  }

  Future<void> stop() async {
    if (_flutterTts != null) {
      try {
        await _flutterTts!.stop();
      } catch (_) {}
    }
  }
}
