import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:payment_tracker_app/Models/user_profile.dart';

class PreferencesService {
  static final PreferencesService _instance = PreferencesService._internal();
  factory PreferencesService() => _instance;
  PreferencesService._internal();

  static const String _keyProfile = 'user_profile';
  static const String _keyThemeMode = 'app_theme_mode';
  static const String _keyPermissionsChecked = 'permissions_checked';
  static const String _keyVoiceAlertEnabled = 'voice_alert_enabled';
  static const String _keyVoiceLanguage = 'voice_language';
  static const String _keyOnboardingCompleted = 'onboarding_completed';

  SharedPreferences? _cachedPrefs;

  Future<SharedPreferences> _getPrefs() async {
    _cachedPrefs ??= await SharedPreferences.getInstance();
    return _cachedPrefs!;
  }

  Future<UserProfile> getProfile() async {
    final prefs = await _getPrefs();
    final jsonStr = prefs.getString(_keyProfile);
    if (jsonStr == null || jsonStr.isEmpty) {
      return const UserProfile();
    }
    try {
      final map = jsonDecode(jsonStr) as Map<String, dynamic>;
      return UserProfile.fromMap(map);
    } catch (_) {
      return const UserProfile();
    }
  }

  Future<void> saveProfile(UserProfile profile) async {
    final prefs = await _getPrefs();
    await prefs.setString(_keyProfile, jsonEncode(profile.toMap()));
  }

  Future<bool> hasCompletedOnboarding() async {
    final prefs = await _getPrefs();
    final flag = prefs.getBool(_keyOnboardingCompleted) ?? false;
    final profile = await getProfile();
    return flag && profile.isConfigured;
  }

  Future<void> setOnboardingCompleted(bool completed) async {
    final prefs = await _getPrefs();
    await prefs.setBool(_keyOnboardingCompleted, completed);
  }

  Future<ThemeMode> getThemeMode() async {
    final prefs = await _getPrefs();
    final val = prefs.getString(_keyThemeMode);
    if (val == 'dark') return ThemeMode.dark;
    if (val == 'light') return ThemeMode.light;
    return ThemeMode.system;
  }

  Future<void> saveThemeMode(ThemeMode mode) async {
    final prefs = await _getPrefs();
    String val = 'system';
    if (mode == ThemeMode.dark) val = 'dark';
    if (mode == ThemeMode.light) val = 'light';
    await prefs.setString(_keyThemeMode, val);
  }

  Future<bool> hasCheckedPermissions() async {
    final prefs = await _getPrefs();
    return prefs.getBool(_keyPermissionsChecked) ?? false;
  }

  Future<void> setPermissionsChecked(bool checked) async {
    final prefs = await _getPrefs();
    await prefs.setBool(_keyPermissionsChecked, checked);
  }

  /// Voice Alert (Soundbox) settings
  Future<bool> isVoiceAlertEnabled() async {
    final prefs = await _getPrefs();
    return prefs.getBool(_keyVoiceAlertEnabled) ?? true; // Default ON
  }

  Future<void> setVoiceAlertEnabled(bool enabled) async {
    final prefs = await _getPrefs();
    await prefs.setBool(_keyVoiceAlertEnabled, enabled);
  }

  Future<String> getVoiceLanguage() async {
    final prefs = await _getPrefs();
    return prefs.getString(_keyVoiceLanguage) ?? 'en-IN'; // Default Indian English
  }

  Future<void> setVoiceLanguage(String lang) async {
    final prefs = await _getPrefs();
    await prefs.setString(_keyVoiceLanguage, lang);
  }
}
