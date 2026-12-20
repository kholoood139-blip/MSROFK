import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'database/app_database.dart';
import 'providers/budget_provider.dart';
import 'providers/settings_provider.dart';
import 'services/notification_service.dart';
import 'services/preferences_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await initializeDateFormatting('ar');
  await AppDatabase.instance.database;

  final sharedPreferences = await SharedPreferences.getInstance();
  final preferencesService = PreferencesService(sharedPreferences);

  await NotificationService.instance.initialize();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) => SettingsProvider(
            preferencesService: preferencesService,
          ),
        ),
        ChangeNotifierProvider(
          create: (_) => BudgetProvider()
            ..initialize(
              currency: preferencesService.getCurrency(),
              scheduleNotifications:
                  preferencesService.getNotificationsEnabled() &&
                      preferencesService.getMonthEndAlertEnabled(),
            ),
        ),
      ],
      child: const MasrofkApp(),
    ),
  );
}
