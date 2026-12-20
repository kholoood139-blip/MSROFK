import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/constants/app_currencies.dart';

class PreferencesService {
  PreferencesService(this._prefs);

  final SharedPreferences _prefs;

  static const String _keyCurrencyCode = 'currency_code';
  static const String _keyThemeMode = 'theme_mode';
  static const String _keyNotificationsEnabled = 'notifications_enabled';
  static const String _keyMonthEndAlertEnabled = 'month_end_alert_enabled';
  static const String _keyHighSpendingAlertEnabled =
      'high_spending_alert_enabled';
  static const String _keyLowBalanceThresholdPercent =
      'low_balance_threshold_percent';
  static const String _keySavingsGoalAlertEnabled =
      'savings_goal_alert_enabled';
  static const String _keyDailyReminderEnabled = 'daily_reminder_enabled';
  static const String _keyReminderHour = 'reminder_hour';
  static const String _keyReminderMinute = 'reminder_minute';
  static const String _keyAiFeaturesEnabled = 'ai_features_enabled';

  // Anti-spam guards: store `YYYY-MM` of last sent alert so each alert fires at most once per month.
  static const String _keyLastHighSpendingAlertMonth =
      'last_high_spending_alert_month';
  static const String _keyLastSavingsGoalAlertMonth =
      'last_savings_goal_alert_month';

  AppCurrency getCurrency() {
    final code = _prefs.getString(_keyCurrencyCode);
    return AppCurrency.fromCode(code);
  }

  Future<void> setCurrencyCode(String code) async {
    await _prefs.setString(_keyCurrencyCode, code);
  }

  /// Defaults to sleek Dark Mode.
  ThemeMode getThemeMode() {
    final raw = _prefs.getString(_keyThemeMode);
    return switch (raw) {
      'light' => ThemeMode.light,
      'system' => ThemeMode.system,
      _ => ThemeMode.dark,
    };
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    final value = switch (mode) {
      ThemeMode.light => 'light',
      ThemeMode.dark => 'dark',
      ThemeMode.system => 'system',
    };
    await _prefs.setString(_keyThemeMode, value);
  }

  bool getNotificationsEnabled() {
    return _prefs.getBool(_keyNotificationsEnabled) ?? true;
  }

  Future<void> setNotificationsEnabled(bool enabled) async {
    await _prefs.setBool(_keyNotificationsEnabled, enabled);
  }

  bool getMonthEndAlertEnabled() {
    return _prefs.getBool(_keyMonthEndAlertEnabled) ?? true;
  }

  Future<void> setMonthEndAlertEnabled(bool enabled) async {
    await _prefs.setBool(_keyMonthEndAlertEnabled, enabled);
  }

  bool getLowBalanceAlertEnabled() {
    return _prefs.getBool(_keyHighSpendingAlertEnabled) ?? true;
  }

  Future<void> setLowBalanceAlertEnabled(bool enabled) async {
    await _prefs.setBool(_keyHighSpendingAlertEnabled, enabled);
  }

  int getLowBalanceThresholdPercent() {
    return _prefs.getInt(_keyLowBalanceThresholdPercent) ?? 20;
  }

  Future<void> setLowBalanceThresholdPercent(int percent) async {
    await _prefs.setInt(_keyLowBalanceThresholdPercent, percent.clamp(5, 50));
  }

  bool getSavingsGoalAlertEnabled() {
    return _prefs.getBool(_keySavingsGoalAlertEnabled) ?? true;
  }

  Future<void> setSavingsGoalAlertEnabled(bool enabled) async {
    await _prefs.setBool(_keySavingsGoalAlertEnabled, enabled);
  }

  /// Optional non-intrusive daily reminder (OFF by default to avoid nagging).
  bool getDailyReminderEnabled() {
    return _prefs.getBool(_keyDailyReminderEnabled) ?? false;
  }

  Future<void> setDailyReminderEnabled(bool enabled) async {
    await _prefs.setBool(_keyDailyReminderEnabled, enabled);
  }

  TimeOfDay getReminderTime() {
    final hour = _prefs.getInt(_keyReminderHour) ?? 21;
    final minute = _prefs.getInt(_keyReminderMinute) ?? 0;
    return TimeOfDay(hour: hour, minute: minute);
  }

  Future<void> setReminderTime(TimeOfDay time) async {
    await _prefs.setInt(_keyReminderHour, time.hour);
    await _prefs.setInt(_keyReminderMinute, time.minute);
  }

  bool getAiFeaturesEnabled() {
    return _prefs.getBool(_keyAiFeaturesEnabled) ?? false;
  }

  Future<void> setAiFeaturesEnabled(bool enabled) async {
    await _prefs.setBool(_keyAiFeaturesEnabled, enabled);
  }

  String? getLastHighSpendingAlertMonth() {
    return _prefs.getString(_keyLastHighSpendingAlertMonth);
  }

  Future<void> setLastHighSpendingAlertMonth(String monthKey) async {
    await _prefs.setString(_keyLastHighSpendingAlertMonth, monthKey);
  }

  String? getLastSavingsGoalAlertMonth() {
    return _prefs.getString(_keyLastSavingsGoalAlertMonth);
  }

  Future<void> setLastSavingsGoalAlertMonth(String monthKey) async {
    await _prefs.setString(_keyLastSavingsGoalAlertMonth, monthKey);
  }
}
