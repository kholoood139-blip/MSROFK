import 'package:sqflite/sqflite.dart';

import '../database/app_database.dart';
import '../models/savings_plan_model.dart';

class SavingsRepository {
  SavingsRepository({AppDatabase? database})
      : _database = database ?? AppDatabase.instance;

  final AppDatabase _database;

  Future<SavingsPlanModel?> getPlanForMonth(int monthId) async {
    final db = await _database.database;
    final rows = await db.query(
      AppDatabase.tableSavingsPlans,
      where: 'monthId = ?',
      whereArgs: [monthId],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return SavingsPlanModel.fromMap(rows.first);
  }

  Future<SavingsPlanModel> upsertPlan({
    required int monthId,
    required double targetAmount,
    bool isSuggested = false,
  }) async {
    if (targetAmount.isNaN || targetAmount.isInfinite || targetAmount < 0) {
      throw ArgumentError('هدف الادخار يجب أن يكون صفرًا أو أكبر');
    }

    final db = await _database.database;
    final now = DateTime.now();
    final existing = await getPlanForMonth(monthId);

    if (existing != null && existing.id != null) {
      await db.update(
        AppDatabase.tableSavingsPlans,
        {
          'targetAmount': targetAmount,
          'isSuggested': isSuggested ? 1 : 0,
          'updatedAt': now.toIso8601String(),
        },
        where: 'id = ?',
        whereArgs: [existing.id],
      );
      return SavingsPlanModel(
        id: existing.id,
        monthId: monthId,
        targetAmount: targetAmount,
        isSuggested: isSuggested,
        updatedAt: now,
      );
    }

    final model = SavingsPlanModel(
      monthId: monthId,
      targetAmount: targetAmount,
      isSuggested: isSuggested,
      updatedAt: now,
    );
    final id = await db.insert(
      AppDatabase.tableSavingsPlans,
      model.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    return SavingsPlanModel(
      id: id,
      monthId: monthId,
      targetAmount: targetAmount,
      isSuggested: isSuggested,
      updatedAt: now,
    );
  }

  Future<List<SavingsEntryModel>> getEntriesForMonth(int monthId) async {
    final db = await _database.database;
    final rows = await db.query(
      AppDatabase.tableSavingsEntries,
      where: 'monthId = ?',
      whereArgs: [monthId],
      orderBy: 'date DESC, id DESC',
    );
    return rows.map(SavingsEntryModel.fromMap).toList();
  }

  /// Records a savings deposit in `savings_entries`.
  /// ONLY deducts from the month's available balance if [deductFromBalance] is true,
  /// in which case it creates a real linked expense transaction atomically.
  Future<SavingsEntryModel> addEntry({
    required int monthId,
    required double amount,
    String? note,
    required DateTime date,
    required bool deductFromBalance,
  }) async {
    if (amount.isNaN || amount.isInfinite || amount <= 0) {
      throw ArgumentError('مبلغ الادخار يجب أن يكون أكبر من صفر');
    }

    final db = await _database.database;
    final cleanNote = note?.trim();
    final now = DateTime.now();

    return db.transaction((txn) async {
      int? linkedTransactionId;
      if (deductFromBalance) {
        linkedTransactionId = await txn.insert(
          AppDatabase.tableTransactions,
          {
            'monthId': monthId,
            'type': 'expense',
            'amount': amount,
            'category': 'ادخار',
            'description': (cleanNote == null || cleanNote.isEmpty)
                ? 'إيداع في خطة الادخار'
                : cleanNote,
            'date': date.toIso8601String(),
            'createdAt': now.toIso8601String(),
          },
        );
        await AppDatabase.recalculateMonthTotals(txn, monthId);
      }

      final entry = SavingsEntryModel(
        monthId: monthId,
        amount: amount,
        note: (cleanNote == null || cleanNote.isEmpty) ? null : cleanNote,
        date: date,
        transactionId: linkedTransactionId,
        deductedFromBalance: deductFromBalance,
        createdAt: now,
      );

      final id = await txn.insert(
        AppDatabase.tableSavingsEntries,
        entry.toMap(),
      );

      return SavingsEntryModel(
        id: id,
        monthId: monthId,
        amount: amount,
        note: entry.note,
        date: date,
        transactionId: linkedTransactionId,
        deductedFromBalance: deductFromBalance,
        createdAt: now,
      );
    });
  }

  /// Deletes a savings deposit. If it was recorded as an actual deducted
  /// transaction, removes the linked transaction and recalculates month totals.
  Future<void> deleteEntry(int entryId) async {
    final db = await _database.database;
    await db.transaction((txn) async {
      final rows = await txn.query(
        AppDatabase.tableSavingsEntries,
        where: 'id = ?',
        whereArgs: [entryId],
        limit: 1,
      );
      if (rows.isEmpty) return;
      final entry = SavingsEntryModel.fromMap(rows.first);

      await txn.delete(
        AppDatabase.tableSavingsEntries,
        where: 'id = ?',
        whereArgs: [entryId],
      );

      if (entry.deductedFromBalance && entry.transactionId != null) {
        await txn.delete(
          AppDatabase.tableTransactions,
          where: 'id = ?',
          whereArgs: [entry.transactionId],
        );
        await AppDatabase.recalculateMonthTotals(txn, entry.monthId);
      }
    });
  }

  /// Dynamically builds the complete savings summary from SQLite.
  Future<SavingsSummaryModel> getSavingsSummary(int monthId) async {
    final db = await _database.database;

    final monthRows = await db.query(
      AppDatabase.tableMonths,
      columns: ['openingBalance', 'year', 'month'],
      where: 'id = ?',
      whereArgs: [monthId],
      limit: 1,
    );
    if (monthRows.isEmpty) return SavingsSummaryModel.empty;

    final openingBalance =
        (monthRows.first['openingBalance'] as num).toDouble();
    final year = monthRows.first['year'] as int;
    final month = monthRows.first['month'] as int;

    // Real income & expense sums strictly from transactions
    final txSums = await db.rawQuery('''
      SELECT
        COALESCE(SUM(CASE WHEN type = 'income' THEN amount ELSE 0 END), 0) AS totalIncome,
        COALESCE(SUM(CASE WHEN type = 'expense' THEN amount ELSE 0 END), 0) AS totalExpenses
      FROM ${AppDatabase.tableTransactions}
      WHERE monthId = ?
    ''', [monthId]);

    final totalIncome = (txSums.first['totalIncome'] as num).toDouble();
    final totalExpenses = (txSums.first['totalExpenses'] as num).toDouble();
    final monthlyIncome = openingBalance + totalIncome;
    final remainingBalance = monthlyIncome - totalExpenses;

    // Real saved amount strictly from savings_entries
    final savedRows = await db.rawQuery('''
      SELECT COALESCE(SUM(amount), 0) AS savedTotal
      FROM ${AppDatabase.tableSavingsEntries}
      WHERE monthId = ?
    ''', [monthId]);
    final savedAmount = (savedRows.first['savedTotal'] as num).toDouble();

    final plan = await getPlanForMonth(monthId);
    final entries = await getEntriesForMonth(monthId);

    // Historical average monthly expenses from previous months in SQLite
    final histRows = await db.rawQuery('''
      SELECT
        m.id,
        m.openingBalance +
          COALESCE(SUM(CASE WHEN t.type = 'income' THEN t.amount ELSE 0 END), 0) AS mIncome,
        COALESCE(SUM(CASE WHEN t.type = 'expense' THEN t.amount ELSE 0 END), 0) AS mExpenses
      FROM ${AppDatabase.tableMonths} m
      LEFT JOIN ${AppDatabase.tableTransactions} t ON t.monthId = m.id
      WHERE m.year < ? OR (m.year = ? AND m.month < ?)
      GROUP BY m.id
    ''', [year, year, month]);

    double historicalAvgExpenses = 0;
    double historicalAvgSurplus = 0;
    final hasHistorical = histRows.isNotEmpty;

    if (hasHistorical) {
      double sumExp = 0;
      double sumSurplus = 0;
      for (final row in histRows) {
        final inc = (row['mIncome'] as num).toDouble();
        final exp = (row['mExpenses'] as num).toDouble();
        sumExp += exp;
        sumSurplus += (inc - exp);
      }
      historicalAvgExpenses = sumExp / histRows.length;
      historicalAvgSurplus = sumSurplus / histRows.length;
    }

    // Local offline suggested goal (when user has not set a manual target)
    final suggestedTarget = _calculateSuggestedGoal(
      monthlyIncome: monthlyIncome,
      remainingBalance: remainingBalance,
      hasHistorical: hasHistorical,
      historicalAvgSurplus: historicalAvgSurplus,
    );

    return SavingsSummaryModel(
      monthlyIncome: monthlyIncome,
      totalExpenses: totalExpenses,
      remainingBalance: remainingBalance,
      targetAmount: plan?.targetAmount ?? 0,
      savedAmount: savedAmount,
      hasManualGoal: plan != null && plan.targetAmount > 0,
      isUsingSuggestedGoal: plan?.isSuggested ?? false,
      suggestedTarget: suggestedTarget,
      historicalAverageExpenses: historicalAvgExpenses,
      hasHistoricalAverage: hasHistorical && historicalAvgExpenses > 0,
      entries: entries,
    );
  }

  double _calculateSuggestedGoal({
    required double monthlyIncome,
    required double remainingBalance,
    required bool hasHistorical,
    required double historicalAvgSurplus,
  }) {
    if (monthlyIncome <= 0) return 0;

    double raw = monthlyIncome * 0.15;
    if (hasHistorical && historicalAvgSurplus > 0) {
      // Blend 15% of current income with 50% of historical surplus for realism.
      raw = (raw + (historicalAvgSurplus * 0.5)) / 2;
    }
    if (remainingBalance > 0 && raw > remainingBalance) {
      raw = remainingBalance * 0.6;
    }
    if (raw <= 0) return 0;

    // Round cleanly for readability.
    if (raw >= 5000) {
      return (raw / 500).round() * 500.0;
    }
    if (raw >= 1000) {
      return (raw / 100).round() * 100.0;
    }
    return raw.roundToDouble();
  }
}
