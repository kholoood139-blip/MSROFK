import 'package:flutter/material.dart';

import '../database/app_database.dart';
import '../models/category_model.dart';
import '../models/monthly_summary_model.dart';
import '../models/transaction_model.dart';

class TransactionRepository {
  TransactionRepository({AppDatabase? database})
      : _database = database ?? AppDatabase.instance;

  final AppDatabase _database;

  Future<List<TransactionModel>> getTransactionsByMonth(
    int monthId, {
    TransactionType? type,
  }) async {
    final db = await _database.database;
    final typeFilter = type != null ? 'AND t.type = ?' : '';
    final args = <Object?>[
      monthId,
      if (type != null) type.dbValue,
    ];

    final rows = await db.rawQuery('''
      SELECT
        t.id,
        t.monthId,
        t.type,
        t.amount,
        t.category,
        t.description,
        t.date,
        t.createdAt,
        c.id AS cat_id,
        c.iconCode AS cat_iconCode,
        c.colorValue AS cat_colorValue,
        c.isDefault AS cat_isDefault
      FROM ${AppDatabase.tableTransactions} t
      LEFT JOIN ${AppDatabase.tableCategories} c
        ON c.name = t.category AND c.type = t.type
      WHERE t.monthId = ? $typeFilter
      ORDER BY t.date DESC, t.id DESC
    ''', args);

    return rows.map((row) {
      final typeVal = TransactionType.fromDb(row['type'] as String);
      final categoryName = row['category'] as String;
      final meta = CategoryModel(
        id: row['cat_id'] as int?,
        name: categoryName,
        type: typeVal,
        iconCode: (row['cat_iconCode'] as int?) ??
            (categoryName == 'ادخار'
                ? Icons.savings_rounded.codePoint
                : (typeVal == TransactionType.income
                    ? Icons.trending_up_rounded.codePoint
                    : Icons.category_rounded.codePoint)),
        colorValue: (row['cat_colorValue'] as int?) ??
            (categoryName == 'ادخار'
                ? const Color(0xFF10B981).toARGB32()
                : (typeVal == TransactionType.income
                    ? const Color(0xFF15803D).toARGB32()
                    : const Color(0xFF64748B).toARGB32())),
        isDefault: ((row['cat_isDefault'] as int?) ?? 1) == 1,
      );
      return TransactionModel.fromMap(row, categoryMeta: meta);
    }).toList();
  }

  Future<TransactionModel> insertTransaction({
    required int monthId,
    required TransactionType type,
    required double amount,
    required String category,
    String? description,
    required DateTime date,
  }) async {
    final effectiveCategory =
        category.trim().isEmpty && type == TransactionType.income
            ? 'أخرى'
            : category.trim();

    TransactionModel.validate(
      type: type,
      amount: amount,
      category: effectiveCategory,
      date: date,
    );

    final db = await _database.database;
    final cleanDesc = description?.trim();
    final model = TransactionModel(
      monthId: monthId,
      type: type,
      amount: amount,
      category: effectiveCategory,
      description:
          (cleanDesc == null || cleanDesc.isEmpty) ? null : cleanDesc,
      date: date,
      createdAt: DateTime.now(),
    );

    final id = await db.transaction((txn) async {
      final insertedId =
          await txn.insert(AppDatabase.tableTransactions, model.toMap());
      await AppDatabase.recalculateMonthTotals(txn, monthId);
      return insertedId;
    });

    return model.copyWith(id: id);
  }

  Future<void> updateTransaction(TransactionModel transaction) async {
    if (transaction.id == null) {
      throw ArgumentError('معرّف العملية مطلوب للتعديل');
    }

    final effectiveCategory = transaction.category.trim().isEmpty &&
            transaction.type == TransactionType.income
        ? 'أخرى'
        : transaction.category.trim();

    TransactionModel.validate(
      type: transaction.type,
      amount: transaction.amount,
      category: effectiveCategory,
      date: transaction.date,
    );

    final db = await _database.database;
    final cleanDesc = transaction.description?.trim();
    final updated = transaction.copyWith(
      category: effectiveCategory,
      description:
          (cleanDesc == null || cleanDesc.isEmpty) ? null : cleanDesc,
    );

    await db.transaction((txn) async {
      await txn.update(
        AppDatabase.tableTransactions,
        updated.toMap(),
        where: 'id = ?',
        whereArgs: [transaction.id],
      );
      await AppDatabase.recalculateMonthTotals(txn, transaction.monthId);
    });
  }

  Future<void> deleteTransaction(int id) async {
    final db = await _database.database;
    await db.transaction((txn) async {
      final rows = await txn.query(
        AppDatabase.tableTransactions,
        columns: ['monthId'],
        where: 'id = ?',
        whereArgs: [id],
        limit: 1,
      );
      if (rows.isEmpty) return;
      final monthId = rows.first['monthId'] as int;

      await txn.delete(
        AppDatabase.tableTransactions,
        where: 'id = ?',
        whereArgs: [id],
      );
      await AppDatabase.recalculateMonthTotals(txn, monthId);
    });
  }

  /// Dynamically calculates totals strictly from the `transactions` table
  /// and `months.openingBalance`:
  /// availableBalance = openingBalance + totalIncome - totalExpenses
  Future<MonthlySummaryModel> getMonthlySummary({
    required int monthId,
  }) async {
    final db = await _database.database;

    final monthRows = await db.query(
      AppDatabase.tableMonths,
      columns: ['openingBalance'],
      where: 'id = ?',
      whereArgs: [monthId],
      limit: 1,
    );
    final openingBalance = monthRows.isEmpty
        ? 0.0
        : (monthRows.first['openingBalance'] as num).toDouble();

    final totalsRows = await db.rawQuery('''
      SELECT
        type,
        COALESCE(SUM(amount), 0) AS total_amount
      FROM ${AppDatabase.tableTransactions}
      WHERE monthId = ?
      GROUP BY type
    ''', [monthId]);

    double totalIncome = 0;
    double totalExpenses = 0;
    for (final row in totalsRows) {
      final type = row['type'] as String;
      final sum = (row['total_amount'] as num).toDouble();
      if (type == TransactionType.income.dbValue) {
        totalIncome = sum;
      } else if (type == TransactionType.expense.dbValue) {
        totalExpenses = sum;
      }
    }

    final categoryRows = await db.rawQuery('''
      SELECT
        t.category AS name,
        COALESCE(SUM(t.amount), 0) AS total_amount,
        COUNT(t.id) AS tx_count,
        c.id AS cat_id,
        c.iconCode AS cat_iconCode,
        c.colorValue AS cat_colorValue,
        c.isDefault AS cat_isDefault
      FROM ${AppDatabase.tableTransactions} t
      LEFT JOIN ${AppDatabase.tableCategories} c
        ON c.name = t.category AND c.type = t.type
      WHERE t.monthId = ? AND t.type = ?
      GROUP BY t.category
      ORDER BY total_amount DESC
    ''', [monthId, TransactionType.expense.dbValue]);

    final categoryTotals = categoryRows.map((row) {
      final total = (row['total_amount'] as num).toDouble();
      final category = CategoryModel(
        id: row['cat_id'] as int?,
        name: row['name'] as String,
        type: TransactionType.expense,
        iconCode: (row['cat_iconCode'] as int?) ??
            Icons.category_rounded.codePoint,
        colorValue: (row['cat_colorValue'] as int?) ??
            const Color(0xFF64748B).toARGB32(),
        isDefault: ((row['cat_isDefault'] as int?) ?? 1) == 1,
      );
      return CategoryExpenseTotal(
        category: category,
        total: total,
        percentage: totalExpenses > 0 ? total / totalExpenses : 0,
        count: (row['tx_count'] as num).toInt(),
      );
    }).toList();

    return MonthlySummaryModel(
      openingBalance: openingBalance,
      totalIncome: totalIncome,
      totalExpenses: totalExpenses,
      categoryTotals: categoryTotals,
    );
  }
}
