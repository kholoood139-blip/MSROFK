import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

import '../core/utils/formatters.dart';

class NotificationService {
  NotificationService._();

  static final NotificationService instance = NotificationService._();

  static const int _dailyReminderId = 1001;
  static const int _highSpendingAlertId = 1002;
  static const int _testNotificationId = 1003;
  static const int _savingsGoalReachedId = 1004;
  static const int _monthEndScheduledId = 2001;
  static const int _monthEndedImmediateId = 2002;

  static const String _reminderChannelId = 'masrofk_daily_reminder';
  static const String _reminderChannelName = 'تذكير يومي اختياري';
  static const String _reminderChannelDesc =
      'تذكير يومي هادئ لتسجيل المصروفات عند تفعيله من الإعدادات';

  static const String _alertsChannelId = 'masrofk_budget_alerts';
  static const String _alertsChannelName = 'تنبيهات الميزانية والادخار';
  static const String _alertsChannelDesc =
      'تنبيهات مهمة وغير متكررة عند انتهاء الشهر أو ارتفاع الإنفاق أو تحقيق هدف الادخار';

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  bool _initialized = false;

  Future<void> initialize() async {
    if (_initialized) return;

    tz.initializeTimeZones();

    const androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    const initSettings = InitializationSettings(android: androidSettings);

    try {
      await _plugin.initialize(settings: initSettings);
      _initialized = true;
    } catch (error) {
      debugPrint('NotificationService initialize error: $error');
    }
  }

  Future<bool> requestPermissions() async {
    if (!_initialized) {
      await initialize();
    }
    try {
      final androidImpl = _plugin
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>();
      final granted = await androidImpl?.requestNotificationsPermission();
      return granted ?? true;
    } catch (error) {
      debugPrint('NotificationService requestPermissions error: $error');
      return false;
    }
  }

  Future<void> scheduleDailyReminder(TimeOfDay time) async {
    if (!_initialized) {
      await initialize();
    }

    await requestPermissions();

    final now = tz.TZDateTime.now(tz.local);
    var scheduled = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      time.hour,
      time.minute,
    );
    if (!scheduled.isAfter(now)) {
      scheduled = scheduled.add(const Duration(days: 1));
    }

    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        _reminderChannelId,
        _reminderChannelName,
        channelDescription: _reminderChannelDesc,
        importance: Importance.defaultImportance,
        priority: Priority.defaultPriority,
      ),
    );

    try {
      await _plugin.cancel(id: _dailyReminderId);
      await _plugin.zonedSchedule(
        id: _dailyReminderId,
        title: 'تذكير مصروفك',
        body: 'إن كان لديك مصروف اليوم، يمكنك تسجيله بسرعة.',
        scheduledDate: scheduled,
        notificationDetails: details,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        matchDateTimeComponents: DateTimeComponents.time,
      );
    } catch (error) {
      debugPrint('NotificationService scheduleDailyReminder error: $error');
    }
  }

  Future<void> cancelDailyReminder() async {
    if (!_initialized) return;
    try {
      await _plugin.cancel(id: _dailyReminderId);
    } catch (error) {
      debugPrint('NotificationService cancelDailyReminder error: $error');
    }
  }

  /// Schedules a single local notification at the end of the given month.
  Future<void> scheduleMonthEndNotification({
    required int year,
    required int month,
  }) async {
    if (!_initialized) {
      await initialize();
    }

    final monthName = AppFormatters.monthName(month);
    final lastDay = DateTime(year, month + 1, 0).day;
    final now = tz.TZDateTime.now(tz.local);

    var scheduled = tz.TZDateTime(tz.local, year, month, lastDay, 20, 0);
    if (!scheduled.isAfter(now)) {
      final nextFirst = DateTime(year, month + 1, 1, 9, 0);
      scheduled = tz.TZDateTime(
        tz.local,
        nextFirst.year,
        nextFirst.month,
        nextFirst.day,
        nextFirst.hour,
        nextFirst.minute,
      );
      if (!scheduled.isAfter(now)) {
        return;
      }
    }

    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        _alertsChannelId,
        _alertsChannelName,
        channelDescription: _alertsChannelDesc,
        importance: Importance.defaultImportance,
        priority: Priority.defaultPriority,
      ),
    );

    try {
      await _plugin.cancel(id: _monthEndScheduledId);
      await _plugin.zonedSchedule(
        id: _monthEndScheduledId,
        title: 'مصروفك',
        body: 'انتهى شهر $monthName. اضغط لمشاهدة ملخص مصروفاتك.',
        scheduledDate: scheduled,
        notificationDetails: details,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      );
    } catch (error) {
      debugPrint(
        'NotificationService scheduleMonthEndNotification error: $error',
      );
    }
  }

  Future<void> cancelMonthEndNotification() async {
    if (!_initialized) return;
    try {
      await _plugin.cancel(id: _monthEndScheduledId);
    } catch (error) {
      debugPrint(
        'NotificationService cancelMonthEndNotification error: $error',
      );
    }
  }

  /// Displays a calm notification when a previous month ends.
  Future<void> showMonthEndedNotification({
    required String monthName,
    String? remainingFormatted,
  }) async {
    if (!_initialized) {
      await initialize();
    }

    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        _alertsChannelId,
        _alertsChannelName,
        channelDescription: _alertsChannelDesc,
        importance: Importance.defaultImportance,
        priority: Priority.defaultPriority,
      ),
    );

    try {
      await _plugin.show(
        id: _monthEndedImmediateId,
        title: 'مصروفك',
        body: 'انتهى شهر $monthName. اضغط لمشاهدة ملخص مصروفاتك.',
        notificationDetails: details,
      );
    } catch (error) {
      debugPrint(
        'NotificationService showMonthEndedNotification error: $error',
      );
    }
  }

  /// Fired once per month when spending reaches a high percentage of the budget.
  Future<void> showLowBalanceAlert({
    required String formattedBalance,
    required bool isNegative,
  }) async {
    if (!_initialized) {
      await initialize();
    }

    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        _alertsChannelId,
        _alertsChannelName,
        channelDescription: _alertsChannelDesc,
        importance: Importance.defaultImportance,
        priority: Priority.defaultPriority,
      ),
    );

    final body = isNegative
        ? 'تنبيه: تجاوزت ميزانية هذا الشهر. الرصيد المتبقي: $formattedBalance.'
        : 'تنبيه: استخدمت نسبة كبيرة من ميزانية هذا الشهر.';

    try {
      await _plugin.show(
        id: _highSpendingAlertId,
        title: 'مصروفك',
        body: body,
        notificationDetails: details,
      );
    } catch (error) {
      debugPrint('NotificationService showLowBalanceAlert error: $error');
    }
  }

  /// Fired once per month when the user reaches their monthly savings goal.
  Future<void> showSavingsGoalReachedNotification() async {
    if (!_initialized) {
      await initialize();
    }

    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        _alertsChannelId,
        _alertsChannelName,
        channelDescription: _alertsChannelDesc,
        importance: Importance.defaultImportance,
        priority: Priority.defaultPriority,
      ),
    );

    try {
      await _plugin.show(
        id: _savingsGoalReachedId,
        title: 'مصروفك',
        body: 'ممتاز! حققت هدف الادخار لهذا الشهر.',
        notificationDetails: details,
      );
    } catch (error) {
      debugPrint(
        'NotificationService showSavingsGoalReachedNotification error: $error',
      );
    }
  }

  Future<void> showTestNotification() async {
    if (!_initialized) {
      await initialize();
    }
    await requestPermissions();

    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        _alertsChannelId,
        _alertsChannelName,
        channelDescription: _alertsChannelDesc,
        importance: Importance.defaultImportance,
        priority: Priority.defaultPriority,
      ),
    );

    try {
      await _plugin.show(
        id: _testNotificationId,
        title: 'مصروفك',
        body: 'التنبيهات المحلية مفعّلة وتعمل بنجاح بدون إزعاج.',
        notificationDetails: details,
      );
    } catch (error) {
      debugPrint('NotificationService showTestNotification error: $error');
    }
  }
}
