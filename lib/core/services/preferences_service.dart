import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class PreferencesService {
  PreferencesService(this._prefs);
  final SharedPreferences _prefs;

  static const _kOnboardingDone = 'onboarding_done';
  static const _kThemeMode = 'theme_mode';
  static const _kAccent = 'accent_theme';
  static const _kReducedMotion = 'reduced_motion';
  static const _kDefaultTargetAttendance = 'default_target_attendance';
  static const _kDefaultTaskPriority = 'default_task_priority';
  static const _kCalendarStartDay = 'calendar_start_day'; // 1=Mon, 7=Sun
  static const _kUse24Hour = 'use_24_hour';
  static const _kNotificationsEnabled = 'notifications_enabled';
  static const _kDashboardCards = 'dashboard_cards_visible';
  static const _kAdminPin = 'admin_local_pin';
  static const _kBundledSeeded = 'bundled_content_seeded_v1';
  static const _kLocaleCode = 'locale_code';

  bool get onboardingDone => _prefs.getBool(_kOnboardingDone) ?? false;
  Future<void> setOnboardingDone(bool val) =>
      _prefs.setBool(_kOnboardingDone, val);

  ThemeMode get themeMode {
    final val = _prefs.getString(_kThemeMode);
    return switch (val) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    };
  }

  Future<void> setThemeMode(ThemeMode mode) =>
      _prefs.setString(_kThemeMode, mode.name);

  String get accentKey => _prefs.getString(_kAccent) ?? 'teal';
  Future<void> setAccentKey(String key) => _prefs.setString(_kAccent, key);

  bool get reducedMotion => _prefs.getBool(_kReducedMotion) ?? false;
  Future<void> setReducedMotion(bool val) =>
      _prefs.setBool(_kReducedMotion, val);

  double get defaultTargetAttendance =>
      _prefs.getDouble(_kDefaultTargetAttendance) ?? 75.0;
  Future<void> setDefaultTargetAttendance(double val) =>
      _prefs.setDouble(_kDefaultTargetAttendance, val);

  String get defaultTaskPriority =>
      _prefs.getString(_kDefaultTaskPriority) ?? 'medium';
  Future<void> setDefaultTaskPriority(String val) =>
      _prefs.setString(_kDefaultTaskPriority, val);

  int get calendarStartDay => _prefs.getInt(_kCalendarStartDay) ?? 1;
  Future<void> setCalendarStartDay(int val) =>
      _prefs.setInt(_kCalendarStartDay, val);

  bool get use24Hour => _prefs.getBool(_kUse24Hour) ?? false;
  Future<void> setUse24Hour(bool val) => _prefs.setBool(_kUse24Hour, val);

  bool get notificationsEnabled =>
      _prefs.getBool(_kNotificationsEnabled) ?? true;
  Future<void> setNotificationsEnabled(bool val) =>
      _prefs.setBool(_kNotificationsEnabled, val);

  List<String> get visibleDashboardCards =>
      _prefs.getStringList(_kDashboardCards) ??
      const [
        'progress',
        'next_class',
        'timetable',
        'attendance',
        'tasks',
        'exams',
        'study',
        'goals',
      ];

  Future<void> setVisibleDashboardCards(List<String> cards) =>
      _prefs.setStringList(_kDashboardCards, cards);

  /// Local content-management PIN for Admin Question Manager (not server auth).
  String get adminLocalPin => _prefs.getString(_kAdminPin) ?? '1234';
  Future<void> setAdminLocalPin(String pin) =>
      _prefs.setString(_kAdminPin, pin);

  bool get bundledSeeded => _prefs.getBool(_kBundledSeeded) ?? false;
  Future<void> setBundledSeeded(bool val) =>
      _prefs.setBool(_kBundledSeeded, val);

  String get localeCode => _prefs.getString(_kLocaleCode) ?? 'en';
  Future<void> setLocaleCode(String code) =>
      _prefs.setString(_kLocaleCode, code);
}
