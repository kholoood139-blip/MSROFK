import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:masrofk/core/constants/app_currencies.dart';
import 'package:masrofk/core/constants/app_strings.dart';
import 'package:masrofk/core/theme/app_theme.dart';
import 'package:masrofk/database/app_database.dart';
import 'package:masrofk/models/category_model.dart';
import 'package:masrofk/models/month_end_summary_model.dart';
import 'package:masrofk/models/monthly_budget_model.dart';
import 'package:masrofk/models/monthly_summary_model.dart';
import 'package:masrofk/models/transaction_model.dart';
import 'package:masrofk/providers/budget_provider.dart';
import 'package:masrofk/providers/settings_provider.dart';
import 'package:masrofk/repositories/budget_repository.dart';
import 'package:masrofk/repositories/savings_repository.dart';
import 'package:masrofk/repositories/transaction_repository.dart';
import 'package:masrofk/screens/main_shell.dart';
import 'package:masrofk/services/preferences_service.dart';
import 'package:masrofk/widgets/balance_card.dart';
import 'package:masrofk/widgets/empty_budget_view.dart';
import 'package:masrofk/widgets/month_ended_dialog.dart';
import 'package:masrofk/widgets/quick_add_sheet.dart';
import 'package:masrofk/widgets/state_views.dart';
import 'package:masrofk/widgets/transaction_details_sheet.dart';
import 'package:masrofk/widgets/transaction_tile.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

Widget _wrapDarkRtl(Widget child) {
  return MaterialApp(
    locale: const Locale('ar'),
    supportedLocales: const [Locale('ar')],
    localizationsDelegates: const [
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    theme: AppTheme.darkTheme(),
    home: Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(body: child),
    ),
  );
}

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  testWidgets(
      'BalanceCard renders remaining balance and 3 mini cards without overflow',
      (tester) async {
    const summary = MonthlySummaryModel(
      openingBalance: 50000,
      totalIncome: 10000,
      totalExpenses: 5000,
      categoryTotals: [],
    );

    await tester.pumpWidget(
      _wrapDarkRtl(
        Padding(
          padding: const EdgeInsets.all(16),
          child: BalanceCard(
            summary: summary,
            currency: AppCurrency.defaultCurrency,
            onEditOpeningBalance: () {},
          ),
        ),
      ),
    );

    expect(find.text(AppStrings.remainingBalance), findsOneWidget);
    expect(find.text(AppStrings.monthStartBalance), findsOneWidget);
    expect(find.text(AppStrings.additions), findsOneWidget);
    expect(find.text(AppStrings.totalExpenses), findsOneWidget);
    expect(find.text('55,000 ر.ي'), findsOneWidget);
    expect(find.text('50,000 ر.ي'), findsOneWidget);
    expect(find.text('10,000 ر.ي'), findsOneWidget);
    expect(find.text('5,000 ر.ي'), findsOneWidget);
  });

  testWidgets('EmptyBudgetView triggers start month callback', (tester) async {
    var tapped = false;
    await tester.pumpWidget(
      _wrapDarkRtl(
        EmptyBudgetView(
          year: 2026,
          month: 12,
          onStartMonth: () => tapped = true,
        ),
      ),
    );

    expect(find.text(AppStrings.noBudgetTitle), findsOneWidget);
    await tester.tap(find.text(AppStrings.startNewMonth));
    await tester.pump();
    expect(tapped, isTrue);
  });

  testWidgets('TransactionTile displays edit, delete, category and amount',
      (tester) async {
    var edited = false;
    var deleted = false;
    final tx = TransactionModel(
      id: 1,
      monthId: 1,
      type: TransactionType.expense,
      amount: 5000,
      category: 'الطعام',
      description: 'غداء عمل',
      date: DateTime(2026, 12, 20),
      createdAt: DateTime(2026, 12, 20, 14, 30),
    );

    await tester.pumpWidget(
      _wrapDarkRtl(
        Padding(
          padding: const EdgeInsets.all(16),
          child: TransactionTile(
            transaction: tx,
            currency: AppCurrency.defaultCurrency,
            onTap: () {},
            onEdit: () => edited = true,
            onDelete: () => deleted = true,
          ),
        ),
      ),
    );

    expect(find.text('الطعام'), findsOneWidget);
    expect(find.text('غداء عمل'), findsOneWidget);
    expect(find.text('-5,000 ر.ي'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.edit_outlined));
    await tester.tap(find.byIcon(Icons.delete_outline_rounded));
    expect(edited, isTrue);
    expect(deleted, isTrue);
  });

  testWidgets('TransactionDetailsSheet shows fallback description',
      (tester) async {
    final tx = TransactionModel(
      id: 1,
      monthId: 1,
      type: TransactionType.expense,
      amount: 5000,
      category: 'الطعام',
      description: null,
      date: DateTime(2026, 12, 20),
      createdAt: DateTime(2026, 12, 20, 14, 30),
    );

    await tester.pumpWidget(
      _wrapDarkRtl(
        SingleChildScrollView(
          child: TransactionDetailsSheet(
            transaction: tx,
            currency: AppCurrency.defaultCurrency,
            onEdit: () {},
            onDelete: () {},
          ),
        ),
      ),
    );

    expect(find.text(AppStrings.transactionDetails), findsOneWidget);
    expect(find.text('مصروف'), findsOneWidget);
    expect(find.text(AppStrings.noDescription), findsOneWidget);
  });

  testWidgets('QuickAddSheet offers add expense and add amount options',
      (tester) async {
    var expenseTapped = false;
    var incomeTapped = false;

    await tester.pumpWidget(
      _wrapDarkRtl(
        QuickAddSheet(
          onAddExpense: () => expenseTapped = true,
          onAddIncome: () => incomeTapped = true,
        ),
      ),
    );

    expect(find.text(AppStrings.addExpense), findsOneWidget);
    expect(find.text(AppStrings.addAmount), findsOneWidget);

    await tester.tap(find.text(AppStrings.addExpense));
    expect(expenseTapped, isTrue);
    expect(incomeTapped, isFalse);
  });

  testWidgets('MonthEndedDialog displays January summary and both actions',
      (tester) async {
    final jan = MonthlyBudgetModel(
      id: 1,
      year: 2026,
      month: 1,
      startDate: DateTime(2026, 1, 1),
      endDate: DateTime(2026, 1, 31),
      openingBalance: 50000,
      totalAdded: 10000,
      totalExpenses: 30000,
      isClosed: true,
      createdAt: DateTime(2026, 1, 1),
    );
    const cat = CategoryModel(
      id: 1,
      name: 'الطعام',
      type: TransactionType.expense,
      iconCode: 0xe532,
      colorValue: 0xFFE11D48,
    );
    final ended = MonthEndSummaryModel(
      month: jan,
      summary: const MonthlySummaryModel(
        openingBalance: 50000,
        totalIncome: 10000,
        totalExpenses: 30000,
        categoryTotals: [
          CategoryExpenseTotal(
            category: cat,
            total: 25000,
            percentage: 25000 / 30000,
            count: 2,
          ),
        ],
      ),
      expenseCount: 3,
      incomeCount: 1,
    );

    await tester.pumpWidget(
      _wrapDarkRtl(
        MonthEndedDialog(
          endedSummary: ended,
          currency: AppCurrency.defaultCurrency,
        ),
      ),
    );

    expect(find.text('انتهى شهر يناير'), findsOneWidget);
    expect(find.text('50,000 ر.ي'), findsOneWidget);
    expect(find.text('10,000 ر.ي'), findsOneWidget);
    expect(find.text('30,000 ر.ي'), findsNWidgets(2));
    expect(find.text('3'), findsOneWidget);
    expect(find.textContaining('الطعام'), findsOneWidget);
    expect(find.text(AppStrings.viewMonthDetails), findsOneWidget);
    expect(find.text(AppStrings.startTheNewMonth), findsOneWidget);
  });

  testWidgets('EmptyStateCard and ErrorStateView handle actions properly',
      (tester) async {
    var addTapped = false;
    var retryTapped = false;

    await tester.pumpWidget(
      _wrapDarkRtl(
        Column(
          children: [
            EmptyStateCard(
              icon: Icons.receipt_long_outlined,
              title: 'لا توجد مصروفات حتى الآن',
              subtitle: 'ابدأ بتسجيل أول مصروف لك.',
              actionLabel: AppStrings.addExpense,
              onAction: () => addTapped = true,
            ),
            ErrorStateView(
              message: 'تعذر تحميل البيانات',
              onRetry: () => retryTapped = true,
            ),
          ],
        ),
      ),
    );

    expect(find.text('لا توجد مصروفات حتى الآن'), findsOneWidget);
    expect(find.text('ابدأ بتسجيل أول مصروف لك.'), findsOneWidget);
    await tester.tap(find.text(AppStrings.addExpense));
    await tester.tap(find.text('إعادة المحاولة'));
    expect(addTapped, isTrue);
    expect(retryTapped, isTrue);
  });

  test('SettingsProvider prevents duplicate monthly alerts (anti-spam)',
      () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final settings = SettingsProvider(
      preferencesService: PreferencesService(prefs),
    );

    expect(settings.canSendHighSpendingAlert(2026, 12), isTrue);
    await settings.markHighSpendingAlertSent(2026, 12);
    expect(settings.canSendHighSpendingAlert(2026, 12), isFalse);
    expect(settings.canSendHighSpendingAlert(2027, 1), isTrue);

    expect(settings.canSendSavingsGoalAlert(2026, 12), isTrue);
    await settings.markSavingsGoalAlertSent(2026, 12);
    expect(settings.canSendSavingsGoalAlert(2026, 12), isFalse);
  });

  testWidgets('MainShell navigates all tabs cleanly across phone sizes',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    late Database db;
    late BudgetProvider budgetProvider;

    await tester.runAsync(() async {
      db = await databaseFactory.openDatabase(
        inMemoryDatabasePath,
        options: OpenDatabaseOptions(
          version: 3,
          onConfigure: (database) async {
            await database.execute('PRAGMA foreign_keys = ON');
          },
          onCreate: AppDatabase.createSchemaAndSeed,
        ),
      );
      AppDatabase.instance.setDatabaseForTesting(db);

      final now = DateTime.now();
      final budgetRepo = BudgetRepository();
      final txRepo = TransactionRepository();
      final savingsRepo = SavingsRepository();
      final prevDate = DateTime(now.year, now.month - 1);
      final prevMonth = await budgetRepo.createMonth(
        year: prevDate.year,
        month: prevDate.month,
        openingBalance: 50000,
      );
      await budgetRepo.setMonthClosed(month: prevMonth, isClosed: true);
      await txRepo.insertTransaction(
        monthId: prevMonth.id!,
        type: TransactionType.expense,
        amount: 10000,
        category: 'الطعام',
        date: prevDate,
      );

      final month = await budgetRepo.createMonth(
        year: now.year,
        month: now.month,
        openingBalance: 100000,
      );
      await savingsRepo.upsertPlan(monthId: month.id!, targetAmount: 10000);
      await txRepo.insertTransaction(
        monthId: month.id!,
        type: TransactionType.income,
        amount: 20000,
        category: 'علاوة',
        description: 'مكافأة',
        date: now,
      );
      await txRepo.insertTransaction(
        monthId: month.id!,
        type: TransactionType.expense,
        amount: 15000,
        category: 'الطعام',
        description: 'مشتريات',
        date: now,
      );

      budgetProvider = BudgetProvider();
      await budgetProvider.initialize(scheduleNotifications: false);
    });

    try {
      final settingsProvider = SettingsProvider(
        preferencesService: PreferencesService(prefs),
      );

      // Test compact Android screen (320x640)
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider.value(value: settingsProvider),
            ChangeNotifierProvider.value(value: budgetProvider),
          ],
          child: MaterialApp(
            locale: const Locale('ar'),
            supportedLocales: const [Locale('ar')],
            localizationsDelegates: const [
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            theme: AppTheme.darkTheme(),
            builder: (context, child) => Directionality(
              textDirection: TextDirection.rtl,
              child: child ?? const SizedBox.shrink(),
            ),
            home: const MainShell(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Dashboard shows remaining balance (100,000 + 20,000 - 15,000 = 105,000)
      expect(find.text('105,000 ر.ي'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text(AppStrings.monthTransactionsTitle),
        120,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text(AppStrings.monthTransactionsTitle), findsOneWidget);

      // Open FAB quick add menu
      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();
      expect(find.text(AppStrings.addExpense), findsOneWidget);
      expect(find.text(AppStrings.addAmount), findsOneWidget);

      // Open Add Expense screen
      await tester.tap(find.text(AppStrings.addExpense));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('حفظ المصروف'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('حفظ المصروف'), findsOneWidget);
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();

      // Navigate to Statistics tab
      await tester.tap(find.text(AppStrings.navStats));
      await tester.pumpAndSettle();
      expect(find.text('متوسط المصروف اليومي'), findsOneWidget);
      expect(find.text('عدد العمليات'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('أكثر تصنيف تم الإنفاق عليه'),
        150,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('أكثر تصنيف تم الإنفاق عليه'), findsOneWidget);

      // Navigate to Savings Plan tab ("خطة ادخاري")
      await tester.tap(find.text(AppStrings.navSavings));
      await tester.pumpAndSettle();
      expect(find.text(AppStrings.savingsPlanTitle), findsOneWidget);
      expect(find.text('هدفك هذا الشهر: 10,000 ر.ي'), findsOneWidget);
      expect(
        find.text(AppStrings.savingsSpendingAboveAverageAlert),
        findsOneWidget,
      );

      // Navigate to Months History tab (shows both current and previous month)
      await tester.tap(find.text(AppStrings.navMonthsShort));
      await tester.pumpAndSettle();
      expect(find.text('بداية الشهر'), findsNWidgets(2));
      expect(find.text('المبلغ المتبقي'), findsNWidgets(2));

      // Navigate to Settings tab
      await tester.tap(find.text(AppStrings.navSettings));
      await tester.pumpAndSettle();
      expect(find.text(AppStrings.settingsCurrency), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text(AppStrings.deleteAllData),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text(AppStrings.settingsAi), findsOneWidget);
      expect(find.text(AppStrings.deleteAllData), findsOneWidget);

      // Verify large tablet screen (1024x1366) renders without overflow
      tester.view.physicalSize = const Size(1024, 1366);
      await tester.tap(find.text(AppStrings.navHome));
      await tester.pumpAndSettle();
      expect(find.text('105,000 ر.ي'), findsOneWidget);
      await tester.tap(find.text(AppStrings.navStats));
      await tester.pumpAndSettle();
      expect(find.text('متوسط المصروف اليومي'), findsOneWidget);
    } finally {
      await tester.runAsync(() async {
        await db.close();
        AppDatabase.instance.setDatabaseForTesting(null);
      });
    }
  });
}
