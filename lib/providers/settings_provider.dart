import 'package:flutter/material.dart';

import '../core/constants/app_currencies.dart';
import '../services/notification_service.dart';
import '../services/preferences_service.dart';

class SettingsProvider extends ChangeNotifier {
  SettingsProvider({
    required PreferencesService preferencesService,
    NotificationService? notificationService,
  })  : _prefs = preferencesService,
        _notifications = notificationService ?? NotificationService.instance {
    _loadFromPreferences();
  }

  final PreferencesService _prefs;
  final NotificationService _notifications;

  AppCurrency _currency = AppCurrency.defaultCurrency;
  ThemeMode _themeMode = ThemeMode.dark;
  bool _notificationsEnabled = true;
  bool _monthEndAlertEnabled = true;
  bool _dailyReminderEnabled = false;
  TimeOfDay _reminderTime = const TimeOfDay(hour: 21, minute: 0);
  bool _lowBalanceAlertEnabled = true;
  int _lowBalanceThresholdPercent = 20;
  bool _savingsGoalAlertEnabled = true;
  bool _aiFeaturesEnabled = false;

  AppCurrency get currency => _currency;
  ThemeMode get themeMode => _themeMode;
  bool get notificationsEnabled => _notificationsEnabled;
  bool get monthEndAlertEnabled => _monthEndAlertEnabled;
  bool get dailyReminderEnabled => _dailyReminderEnabled;
  TimeOfDay get reminderTime => _reminderTime;
  bool get lowBalanceAlertEnabled => _lowBalanceAlertEnabled;
  int get lowBalanceThresholdPercent => _lowBalanceThresholdPercent;
  bool get savingsGoalAlertEnabled => _savingsGoalAlertEnabled;
  bool get aiFeaturesEnabled => _aiFeaturesEnabled;

  void _loadFromPreferences() {
    _currency = _prefs.getCurrency();
    _themeMode = _prefs.getThemeMode();
    _notificationsEnabled = _prefs.getNotificationsEnabled();
    _monthEndAlertEnabled = _prefs.getMonthEndAlertEnabled();
    _dailyReminderEnabled = _prefs.getDailyReminderEnabled();
    _reminderTime = _prefs.getReminderTime();
    _lowBalanceAlertEnabled = _prefs.getLowBalanceAlertEnabled();
    _lowBalanceThresholdPercent = _prefs.getLowBalanceThresholdPercent();
    _savingsGoalAlertEnabled = _prefs.getSavingsGoalAlertEnabled();
    _aiFeaturesEnabled = _prefs.getAiFeaturesEnabled();
  }

  bool canSendHighSpendingAlert(int year, int month) {
    if (!_notificationsEnabled || !_lowBalanceAlertEnabled) return false;
    final key = '$year-${month.toString().padLeft(2, '0')}';
    return _prefs.getLastHighSpendingAlertMonth() != key;
  }

  Future<void> markHighSpendingAlertSent(int year, int month) async {
    final key = '$year-${month.toString().padLeft(2, '0')}';
    await _prefs.setLastHighSpendingAlertMonth(key);
  }

  bool canSendSavingsGoalAlert(int year, int month) {
    if (!_notificationsEnabled || !_savingsGoalAlertEnabled) return false;
    final key = '$year-${month.toString().padLeft(2, '0')}';
    return _prefs.getLastSavingsGoalAlertMonth() != key;
  }

  Future<void> markSavingsGoalAlertSent(int year, int month) async {
    final key = '$year-${month.toString().padLeft(2, '0')}';
    await _prefs.setLastSavingsGoalAlertMonth(key);
  }

  Future<void> setCurrency(AppCurrency currency) async {
    if (_currency.code == currency.code) return;
    _currency = currency;
    notifyListeners();
    await _prefs.setCurrencyCode(currency.code);
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    if (_themeMode == mode) return;
    _themeMode = mode;
    notifyListeners();
    await _prefs.setThemeMode(mode);
  }

  Future<void> setNotificationsEnabled(bool enabled) async {
    _notificationsEnabled = enabled;
    notifyListeners();
    await _prefs.setNotificationsEnabled(enabled);

    if (!enabled) {
      await _notifications.cancelDailyReminder();
      await _notifications.cancelMonthEndNotification();
    } else if (_dailyReminderEnabled) {
      await _notifications.scheduleDailyReminder(_reminderTime);
    }
  }

  Future<void> setMonthEndAlertEnabled(bool enabled) async {
    _monthEndAlertEnabled = enabled;
    notifyListeners();
    await _prefs.setMonthEndAlertEnabled(enabled);
    if (!enabled) {
      await _notifications.cancelMonthEndNotification();
    }
  }

  Future<void> setDailyReminderEnabled(bool enabled) async {
    _dailyReminderEnabled = enabled;
    notifyListeners();
    await _prefs.setDailyReminderEnabled(enabled);

    if (enabled && _notificationsEnabled) {
      await _notifications.scheduleDailyReminder(_reminderTime);
    } else {
      await _notifications.cancelDailyReminder();
    }
  }

  Future<void> setReminderTime(TimeOfDay time) async {
    _reminderTime = time;
    notifyListeners();
    await _prefs.setReminderTime(time);

    if (_dailyReminderEnabled && _notificationsEnabled) {
      await _notifications.scheduleDailyReminder(time);
    }
  }

  Future<void> setLowBalanceAlertEnabled(bool enabled) async {
    _lowBalanceAlertEnabled = enabled;
    notifyListeners();
    await _prefs.setLowBalanceAlertEnabled(enabled);
    if (enabled && _notificationsEnabled) {
      await _notifications.requestPermissions();
    }
  }

  Future<void> setLowBalanceThresholdPercent(int percent) async {
    final clamped = percent.clamp(5, 50);
    _lowBalanceThresholdPercent = clamped;
    notifyListeners();
    await _prefs.setLowBalanceThresholdPercent(clamped);
  }

  Future<void> setSavingsGoalAlertEnabled(bool enabled) async {
    _savingsGoalAlertEnabled = enabled;
    notifyListeners();
    await _prefs.setSavingsGoalAlertEnabled(enabled);
    if (enabled && _notificationsEnabled) {
      await _notifications.requestPermissions();
    }
  }

  Future<void> setAiFeaturesEnabled(bool enabled) async {
    _aiFeaturesEnabled = enabled;
    notifyListeners();
    await _prefs.setAiFeaturesEnabled(enabled);
  }

  Future<void> sendTestNotification() async {
    await _notifications.showTestNotification();
  }
}
