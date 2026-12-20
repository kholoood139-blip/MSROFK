import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:masrofk/core/constants/app_currencies.dart';
import 'package:masrofk/core/utils/formatters.dart';
import 'package:masrofk/database/app_database.dart';
import 'package:masrofk/models/category_model.dart';
import 'package:masrofk/providers/budget_provider.dart';
import 'package:masrofk/repositories/budget_repository.dart';
import 'package:masrofk/repositories/category_repository.dart';
import 'package:masrofk/repositories/savings_repository.dart';
import 'package:masrofk/repositories/transaction_repository.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  late Database db;
  late BudgetRepository budgetRepo;
  late CategoryRepository categoryRepo;
  late TransactionRepository txRepo;
  late SavingsRepository savingsRepo;

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  setUp(() async {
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
    budgetRepo = BudgetRepository();
    categoryRepo = CategoryRepository();
    txRepo = TransactionRepository();
    savingsRepo = SavingsRepository();
  });

  tearDown(() async {
    if (db.isOpen) {
      await db.close();
    }
    AppDatabase.instance.setDatabaseForTesting(null);
  });

  group('SQLite schema, categories, and core budget flow', () {
    test('creates months and transactions tables with required columns', () async {
      final monthCols = (await db.rawQuery('PRAGMA table_info(months)'))
          .map((r) => r['name'] as String)
          .toSet();
      expect(
        monthCols,
        containsAll([
          'id',
          'year',
          'month',
          'startDate',
          'endDate',
          'openingBalance',
          'totalAdded',
          'totalExpenses',
          'isClosed',
          'createdAt',
        ]),
      );

      final txCols = (await db.rawQuery('PRAGMA table_info(transactions)'))
          .map((r) => r['name'] as String)
          .toSet();
      expect(
        txCols,
        containsAll([
          'id',
          'monthId',
          'type',
          'amount',
          'category',
          'description',
          'date',
          'createdAt',
        ]),
      );

      final fks = await db.rawQuery('PRAGMA foreign_key_list(transactions)');
      expect(fks, isNotEmpty);
      expect(fks.first['table'], 'months');
      expect(fks.first['from'], 'monthId');
    });

    test('seeds all 9 default expense categories and supports expanding them',
        () async {
      final expenses =
          await categoryRepo.getCategories(type: TransactionType.expense);
      final names = expenses.map((c) => c.name).toList();

      expect(
        names,
        containsAll([
          'الطعام',
          'المواصلات',
          'التسوق',
          'الفواتير',
          'التعليم',
          'الصحة',
          'الترفيه',
          'المنزل',
          'أخرى',
        ]),
      );
      expect(expenses.length, 9);

      // Expandable custom category
      final custom = await categoryRepo.addCategory(
        name: 'اشتراكات',
        type: TransactionType.expense,
      );
      expect(custom.id, isNotNull);
      expect(custom.isDefault, isFalse);

      final updated =
          await categoryRepo.getCategories(type: TransactionType.expense);
      expect(updated.any((c) => c.name == 'اشتراكات'), isTrue);
    });

    test(
      'full workflow: start month (50k) -> add income (10k => 60k) -> add expense (5k => 55k) -> edit expense -> delete expense',
      () async {
        // 1. Add month with 50,000 opening balance
        final month = await budgetRepo.createMonth(
          year: 2026,
          month: 12,
          openingBalance: 50000,
        );
        final monthId = month.id!;

        var summary = await txRepo.getMonthlySummary(monthId: monthId);
        expect(summary.openingBalance, 50000);
        expect(summary.totalIncome, 0);
        expect(summary.totalExpenses, 0);
        expect(summary.availableBalance, 50000);

        // 2. Add income (bonus) 10,000 => 60,000 (openingBalance MUST stay 50,000)
        await txRepo.insertTransaction(
          monthId: monthId,
          type: TransactionType.income,
          amount: 10000,
          category: 'علاوة',
          description: 'علاوة شهرية',
          date: DateTime(2026, 12, 3),
        );

        summary = await txRepo.getMonthlySummary(monthId: monthId);
        expect(summary.openingBalance, 50000);
        expect(summary.totalIncome, 10000);
        expect(summary.totalExpenses, 0);
        expect(summary.availableBalance, 60000);

        var monthRow = await budgetRepo.getMonthById(monthId);
        expect(monthRow!.openingBalance, 50000);
        expect(monthRow.totalAdded, 10000);
        expect(monthRow.totalExpenses, 0);

        // 3. Add expense 5,000 (with optional description omitted) => 55,000
        final expense = await txRepo.insertTransaction(
          monthId: monthId,
          type: TransactionType.expense,
          amount: 5000,
          category: 'الطعام',
          description: '',
          date: DateTime(2026, 12, 4),
        );
        expect(expense.description, isNull);

        summary = await txRepo.getMonthlySummary(monthId: monthId);
        expect(summary.totalExpenses, 5000);
        expect(summary.availableBalance, 55000);

        monthRow = await budgetRepo.getMonthById(monthId);
        expect(monthRow!.totalExpenses, 5000);

        // 4. Edit expense from 5,000 to 12,000 => 48,000
        await txRepo.updateTransaction(
          expense.copyWith(
            amount: 12000,
            category: 'التسوق',
            description: 'شراء مستلزمات',
          ),
        );

        summary = await txRepo.getMonthlySummary(monthId: monthId);
        expect(summary.totalExpenses, 12000);
        expect(summary.availableBalance, 48000);
        expect(summary.categoryTotals.first.category.name, 'التسوق');

        monthRow = await budgetRepo.getMonthById(monthId);
        expect(monthRow!.totalExpenses, 12000);

        // 5. Delete expense => 60,000
        await txRepo.deleteTransaction(expense.id!);

        summary = await txRepo.getMonthlySummary(monthId: monthId);
        expect(summary.totalIncome, 10000);
        expect(summary.totalExpenses, 0);
        expect(summary.availableBalance, 60000);

        monthRow = await budgetRepo.getMonthById(monthId);
        expect(monthRow!.totalAdded, 10000);
        expect(monthRow.totalExpenses, 0);
      },
    );

    test('enforces validation rules and foreign key integrity', () async {
      final month = await budgetRepo.createMonth(
        year: 2026,
        month: 11,
        openingBalance: 30000,
      );

      // Amount must be > 0
      await expectLater(
        () => txRepo.insertTransaction(
          monthId: month.id!,
          type: TransactionType.expense,
          amount: 0,
          category: 'الطعام',
          date: DateTime(2026, 11, 5),
        ),
        throwsArgumentError,
      );

      await expectLater(
        () => txRepo.insertTransaction(
          monthId: month.id!,
          type: TransactionType.income,
          amount: -500,
          category: 'علاوة',
          date: DateTime(2026, 11, 5),
        ),
        throwsArgumentError,
      );

      // Category is required for expense
      await expectLater(
        () => txRepo.insertTransaction(
          monthId: month.id!,
          type: TransactionType.expense,
          amount: 1000,
          category: '   ',
          date: DateTime(2026, 11, 5),
        ),
        throwsArgumentError,
      );

      // Foreign key prevents orphan transaction
      await expectLater(
        () => txRepo.insertTransaction(
          monthId: 999999,
          type: TransactionType.expense,
          amount: 1000,
          category: 'الطعام',
          date: DateTime(2026, 11, 5),
        ),
        throwsA(isA<DatabaseException>()),
      );
    });

    test('persists data across database close and reopen', () async {
      final tempDir = await Directory.systemTemp.createTemp('masrofk_test_');
      final dbPath = p.join(tempDir.path, 'masrofk_persist.db');
      Database? fileDb;

      try {
        // Session 1: write real records to disk
        fileDb = await databaseFactory.openDatabase(
          dbPath,
          options: OpenDatabaseOptions(
            version: 3,
            onConfigure: (database) async {
              await database.execute('PRAGMA foreign_keys = ON');
            },
            onCreate: AppDatabase.createSchemaAndSeed,
          ),
        );
        AppDatabase.instance.setDatabaseForTesting(fileDb);

        final month = await budgetRepo.createMonth(
          year: 2026,
          month: 10,
          openingBalance: 80000,
        );
        await txRepo.insertTransaction(
          monthId: month.id!,
          type: TransactionType.income,
          amount: 20000,
          category: 'مكافأة',
          description: 'مكافأة عمل',
          date: DateTime(2026, 10, 5),
        );
        await txRepo.insertTransaction(
          monthId: month.id!,
          type: TransactionType.expense,
          amount: 15000,
          category: 'الفواتير',
          description: 'كهرباء وماء',
          date: DateTime(2026, 10, 8),
        );

        await fileDb.close();
        AppDatabase.instance.setDatabaseForTesting(null);

        // Session 2: reopen the same SQLite file and verify persistence
        fileDb = await databaseFactory.openDatabase(
          dbPath,
          options: OpenDatabaseOptions(
            version: 3,
            onConfigure: (database) async {
              await database.execute('PRAGMA foreign_keys = ON');
            },
            onCreate: AppDatabase.createSchemaAndSeed,
          ),
        );
        AppDatabase.instance.setDatabaseForTesting(fileDb);

        final reloadedMonth = await budgetRepo.getMonthByYearMonth(2026, 10);
        expect(reloadedMonth, isNotNull);
        expect(reloadedMonth!.openingBalance, 80000);
        expect(reloadedMonth.totalAdded, 20000);
        expect(reloadedMonth.totalExpenses, 15000);

        final txs = await txRepo.getTransactionsByMonth(reloadedMonth.id!);
        expect(txs.length, 2);

        final summary =
            await txRepo.getMonthlySummary(monthId: reloadedMonth.id!);
        expect(summary.availableBalance, 85000);
      } finally {
        if (fileDb != null && fileDb.isOpen) {
          await fileDb.close();
        }
        AppDatabase.instance.setDatabaseForTesting(db);
        if (await tempDir.exists()) {
          await tempDir.delete(recursive: true);
        }
      }
    });
  });

  group('Month cycle: January -> End of January -> February', () {
    test(
      'detects ended January, generates full summary, preserves January when starting February, and supports deleting one month safely',
      () async {
        final provider = BudgetProvider(
          budgetRepository: budgetRepo,
          categoryRepository: categoryRepo,
          transactionRepository: txRepo,
        );

        // 1. Open app at start of January 2026 => no current month yet
        await provider.initialize(
          referenceDate: DateTime(2026, 1, 1),
          scheduleNotifications: false,
        );
        expect(provider.needsNewMonthSetup, isTrue);
        expect(provider.pendingEndedMonthSummary, isNull);
        expect(provider.activeMonth, isNull);

        // Start January 2026 with 50,000 opening balance
        final janCreated = await provider.startNewMonth(
          year: 2026,
          month: 1,
          openingBalance: 50000,
          scheduleNotifications: false,
        );
        expect(janCreated, isTrue);
        expect(provider.activeMonth!.isClosed, isFalse);

        // Record January transactions (1 income + 3 expenses)
        await provider.addTransaction(
          type: TransactionType.income,
          amount: 10000,
          category: 'علاوة',
          description: 'علاوة يناير',
          date: DateTime(2026, 1, 5),
          checkLowBalanceAlert: false,
          lowBalanceThresholdPercent: 20,
          currency: AppCurrency.defaultCurrency,
        );
        await provider.addTransaction(
          type: TransactionType.expense,
          amount: 15000,
          category: 'الطعام',
          description: 'مقاضي الأسبوع الأول',
          date: DateTime(2026, 1, 8),
          checkLowBalanceAlert: false,
          lowBalanceThresholdPercent: 20,
          currency: AppCurrency.defaultCurrency,
        );
        await provider.addTransaction(
          type: TransactionType.expense,
          amount: 5000,
          category: 'المواصلات',
          date: DateTime(2026, 1, 12),
          checkLowBalanceAlert: false,
          lowBalanceThresholdPercent: 20,
          currency: AppCurrency.defaultCurrency,
        );
        await provider.addTransaction(
          type: TransactionType.expense,
          amount: 10000,
          category: 'الطعام',
          description: 'مطعم',
          date: DateTime(2026, 1, 20),
          checkLowBalanceAlert: false,
          lowBalanceThresholdPercent: 20,
          currency: AppCurrency.defaultCurrency,
        );

        final janId = provider.activeMonth!.id!;
        expect(provider.summary.availableBalance, 30000);

        // 2. Reopen app at start of February 2026 => January is automatically ended!
        await provider.initialize(
          referenceDate: DateTime(2026, 2, 1),
          scheduleNotifications: false,
        );

        final ended = provider.pendingEndedMonthSummary;
        expect(ended, isNotNull);
        expect(ended!.month.year, 2026);
        expect(ended.month.month, 1);
        expect(ended.month.isClosed, isTrue);
        expect(ended.summary.openingBalance, 50000);
        expect(ended.summary.totalIncome, 10000);
        expect(ended.summary.totalExpenses, 30000);
        expect(ended.summary.availableBalance, 30000);
        expect(ended.expenseCount, 3);
        expect(ended.incomeCount, 1);
        expect(ended.topExpenseCategory!.category.name, 'الطعام');
        expect(ended.topExpenseCategory!.total, 25000);
        expect(provider.needsNewMonthSetup, isTrue);

        // Verify January is persisted as closed in SQLite
        final janRow = await budgetRepo.getMonthById(janId);
        expect(janRow!.isClosed, isTrue);

        // 3. Start February 2026 with 40,000 opening balance
        final febCreated = await provider.startNewMonth(
          year: 2026,
          month: 2,
          openingBalance: 40000,
          scheduleNotifications: false,
        );
        expect(febCreated, isTrue);
        expect(provider.activeMonth!.month, 2);
        expect(provider.activeMonth!.isClosed, isFalse);
        expect(provider.summary.openingBalance, 40000);
        expect(provider.summary.totalIncome, 0);
        expect(provider.summary.totalExpenses, 0);
        expect(provider.summary.availableBalance, 40000);

        // 4. Verify January data & ALL 4 transactions remain intact!
        expect(provider.allMonths.length, 2);
        final preservedJanTxs = await provider.getMonthTransactions(janId);
        expect(preservedJanTxs.length, 4);
        final preservedJanSummary = await provider.getMonthSummary(janId);
        expect(preservedJanSummary.totalExpenses, 30000);
        expect(preservedJanSummary.availableBalance, 30000);

        // 5. Switch between months (Feb -> Jan -> Feb)
        await provider.selectMonth(2026, 1);
        expect(provider.activeMonth!.id, janId);
        expect(provider.summary.totalExpenses, 30000);
        await provider.selectMonth(2026, 2);
        expect(provider.activeMonth!.month, 2);
        expect(provider.summary.availableBalance, 40000);

        // 6. Deleting January removes January only and keeps February intact
        final febId = provider.activeMonth!.id!;
        await provider.deleteMonth(janId);
        expect(provider.allMonths.length, 1);
        expect(provider.allMonths.first.id, febId);
        expect(await txRepo.getTransactionsByMonth(janId), isEmpty);
        expect(provider.activeMonth!.id, febId);

        // 7. Deleting all data clears months & transactions while keeping default categories
        final wiped = await provider.deleteAllData();
        expect(wiped, isTrue);
        expect(provider.allMonths, isEmpty);
        expect(provider.activeMonth, isNull);
        expect(provider.transactions, isEmpty);
        expect(provider.needsNewMonthSetup, isTrue);
        final catsAfterWipe =
            await categoryRepo.getCategories(type: TransactionType.expense);
        expect(catsAfterWipe.length, 9);
      },
    );
  });

  group('Savings plan (خطة ادخاري)', () {
    test(
      'tracks manual goal, independent savings vs deducted savings, and triggers above-average spending alert',
      () async {
        // Previous month (Jan 2026) spent 20,000
        final jan = await budgetRepo.createMonth(
          year: 2026,
          month: 1,
          openingBalance: 50000,
        );
        await txRepo.insertTransaction(
          monthId: jan.id!,
          type: TransactionType.expense,
          amount: 20000,
          category: 'الطعام',
          date: DateTime(2026, 1, 10),
        );

        // Current month (Feb 2026) starts with 60,000
        final feb = await budgetRepo.createMonth(
          year: 2026,
          month: 2,
          openingBalance: 60000,
        );

        // Before manual goal: suggests a realistic target based on data
        var summary = await savingsRepo.getSavingsSummary(feb.id!);
        expect(summary.hasManualGoal, isFalse);
        expect(summary.suggestedTarget, greaterThan(0));
        expect(summary.hasHistoricalAverage, isTrue);
        expect(summary.historicalAverageExpenses, 20000);

        // Set manual goal of 10,000
        await savingsRepo.upsertPlan(monthId: feb.id!, targetAmount: 10000);
        summary = await savingsRepo.getSavingsSummary(feb.id!);
        expect(summary.hasManualGoal, isTrue);
        expect(summary.targetAmount, 10000);
        expect(summary.savedAmount, 0);
        expect(summary.goalProgress, 0);

        // Independent savings deposit of 4,000 (MUST NOT deduct from balance!)
        await savingsRepo.addEntry(
          monthId: feb.id!,
          amount: 4000,
          note: 'مدخرات منفصلة',
          date: DateTime(2026, 2, 5),
          deductFromBalance: false,
        );

        summary = await savingsRepo.getSavingsSummary(feb.id!);
        expect(summary.savedAmount, 4000);
        expect(summary.goalProgress, closeTo(0.4, 0.001));
        expect(summary.remainingBalance, 60000); // Untouched!

        // Deducted savings deposit of 6,000 (creates linked transaction!)
        final deductedEntry = await savingsRepo.addEntry(
          monthId: feb.id!,
          amount: 6000,
          note: 'تحويل لصندوق الطوارئ',
          date: DateTime(2026, 2, 10),
          deductFromBalance: true,
        );

        summary = await savingsRepo.getSavingsSummary(feb.id!);
        expect(summary.savedAmount, 10000);
        expect(summary.goalProgress, 1.0);
        expect(summary.isGoalReached, isTrue);
        expect(summary.remainingBalance, 54000); // Deducted by 6,000!

        // Deleting deducted entry removes linked transaction and restores balance
        await savingsRepo.deleteEntry(deductedEntry.id!);
        summary = await savingsRepo.getSavingsSummary(feb.id!);
        expect(summary.savedAmount, 4000);
        expect(summary.remainingBalance, 60000);

        // Spend 25,000 (> Jan average of 20,000) => alert triggers!
        await txRepo.insertTransaction(
          monthId: feb.id!,
          type: TransactionType.expense,
          amount: 25000,
          category: 'الفواتير',
          date: DateTime(2026, 2, 15),
        );
        summary = await savingsRepo.getSavingsSummary(feb.id!);
        expect(summary.isSpendingAboveAverage, isTrue);
        expect(summary.remainingBalance, 35000);
      },
    );
  });

  group('Currency and amount formatting', () {
    test('defaults to Yemeni Rial', () {
      expect(AppCurrency.defaultCurrency.code, 'YER');
      expect(AppCurrency.fromCode(null).symbol, 'ر.ي');
      expect(
        AppFormatters.formatCurrency(55000, AppCurrency.defaultCurrency),
        '55,000 ر.ي',
      );
    });

    test('parses Eastern Arabic and standard numbers', () {
      expect(AppFormatters.parseAmount('٥٠٠٠٠'), 50000);
      expect(AppFormatters.parseAmount('10,000.50'), 10000.5);
      expect(AppFormatters.parseAmount(''), isNull);
    });
  });
}
