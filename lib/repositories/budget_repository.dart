import 'package:sqflite/sqflite.dart';

import '../database/app_database.dart';
import '../models/monthly_budget_model.dart';

class BudgetRepository {
  BudgetRepository({AppDatabase? database})
      : _database = database ?? AppDatabase.instance;

  final AppDatabase _database;

  Future<List<MonthlyBudgetModel>> getAllMonths() async {
    final db = await _database.database;
    final maps = await db.query(
      AppDatabase.tableMonths,
      orderBy: 'year DESC, month DESC',
    );
    return maps.map(MonthlyBudgetModel.fromMap).toList();
  }

  Future<MonthlyBudgetModel?> getMonthByYearMonth(int year, int month) async {
    final db = await _database.database;
    final maps = await db.query(
      AppDatabase.tableMonths,
      where: 'year = ? AND month = ?',
      whereArgs: [year, month],
      limit: 1,
    );
    if (maps.isEmpty) return null;
    return MonthlyBudgetModel.fromMap(maps.first);
  }

  Future<MonthlyBudgetModel?> getMonthById(int id) async {
    final db = await _database.database;
    final maps = await db.query(
      AppDatabase.tableMonths,
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (maps.isEmpty) return null;
    return MonthlyBudgetModel.fromMap(maps.first);
  }

  Future<MonthlyBudgetModel> createMonth({
    required int year,
    required int month,
    required double openingBalance,
  }) async {
    if (openingBalance.isNaN || openingBalance.isInfinite || openingBalance < 0) {
      throw ArgumentError('الرصيد الافتتاحي يجب أن يكون صفرًا أو أكبر');
    }

    final db = await _database.database;
    final now = DateTime.now();
    final startDate = DateTime(year, month, 1);
    final endDate = DateTime(year, month + 1, 0, 23, 59, 59);

    final model = MonthlyBudgetModel(
      year: year,
      month: month,
      startDate: startDate,
      endDate: endDate,
      openingBalance: openingBalance,
      totalAdded: 0,
      totalExpenses: 0,
      isClosed: false,
      createdAt: now,
    );
    final id = await db.insert(
      AppDatabase.tableMonths,
      model.toMap(),
      conflictAlgorithm: ConflictAlgorithm.abort,
    );
    return model.copyWith(id: id);
  }

  Future<MonthlyBudgetModel> updateOpeningBalance({
    required MonthlyBudgetModel month,
    required double openingBalance,
  }) async {
    if (openingBalance.isNaN || openingBalance.isInfinite || openingBalance < 0) {
      throw ArgumentError('الرصيد الافتتاحي يجب أن يكون صفرًا أو أكبر');
    }

    final db = await _database.database;
    final updated = month.copyWith(openingBalance: openingBalance);
    await db.update(
      AppDatabase.tableMonths,
      {'openingBalance': openingBalance},
      where: 'id = ?',
      whereArgs: [month.id],
    );
    return updated;
  }

  /// Returns any still-open month strictly earlier than (currentYear, currentMonth),
  /// ordered most recent first.
  Future<List<MonthlyBudgetModel>> getOpenPreviousMonths({
    required int currentYear,
    required int currentMonth,
  }) async {
    final db = await _database.database;
    final maps = await db.query(
      AppDatabase.tableMonths,
      where: 'isClosed = 0 AND (year < ? OR (year = ? AND month < ?))',
      whereArgs: [currentYear, currentYear, currentMonth],
      orderBy: 'year DESC, month DESC',
    );
    return maps.map(MonthlyBudgetModel.fromMap).toList();
  }

  Future<MonthlyBudgetModel> setMonthClosed({
    required MonthlyBudgetModel month,
    required bool isClosed,
  }) async {
    final db = await _database.database;
    await db.update(
      AppDatabase.tableMonths,
      {'isClosed': isClosed ? 1 : 0},
      where: 'id = ?',
      whereArgs: [month.id],
    );
    return month.copyWith(isClosed: isClosed);
  }

  Future<void> deleteMonth(int monthId) async {
    final db = await _database.database;
    await db.delete(
      AppDatabase.tableMonths,
      where: 'id = ?',
      whereArgs: [monthId],
    );
  }

  /// Removes all user months and transactions while keeping default categories.
  Future<void> deleteAllData() async {
    final db = await _database.database;
    await db.transaction((txn) async {
      await txn.delete(AppDatabase.tableTransactions);
      await txn.delete(AppDatabase.tableMonths);
    });
  }
}
