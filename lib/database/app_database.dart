import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../models/category_model.dart';

class AppDatabase {
  AppDatabase._();

  static final AppDatabase instance = AppDatabase._();

  static const String _dbName = 'masrofk.db';
  static const int _dbVersion = 3;

  static const String tableMonths = 'months';
  static const String tableTransactions = 'transactions';
  static const String tableCategories = 'categories';
  static const String tableSavingsPlans = 'savings_plans';
  static const String tableSavingsEntries = 'savings_entries';

  Database? _database;

  Future<Database> get database async {
    final existing = _database;
    if (existing != null && existing.isOpen) {
      return existing;
    }
    _database = await _openDatabase();
    return _database!;
  }

  /// Allows injecting a test database (in-memory or temp file).
  @visibleForTesting
  void setDatabaseForTesting(Database? db) {
    _database = db;
  }

  Future<Database> _openDatabase() async {
    final dbPath = await getDatabasesPath();
    final fullPath = p.join(dbPath, _dbName);

    return openDatabase(
      fullPath,
      version: _dbVersion,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: createSchemaAndSeed,
      onUpgrade: upgradeSchema,
    );
  }

  /// Creates the normalized v2 schema:
  /// - months(id, year, month, startDate, endDate, openingBalance, totalAdded, totalExpenses, isClosed, createdAt)
  /// - transactions(id, monthId, type, amount, category, description, date, createdAt) with FK -> months(id)
  /// - categories(id, name, type, iconCode, colorValue, isDefault) for expandable categories
  static Future<void> createSchemaAndSeed(Database db, int version) async {
    await db.execute('''
      CREATE TABLE $tableMonths (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        year INTEGER NOT NULL,
        month INTEGER NOT NULL,
        startDate TEXT NOT NULL,
        endDate TEXT NOT NULL,
        openingBalance REAL NOT NULL DEFAULT 0,
        totalAdded REAL NOT NULL DEFAULT 0,
        totalExpenses REAL NOT NULL DEFAULT 0,
        isClosed INTEGER NOT NULL DEFAULT 0,
        createdAt TEXT NOT NULL,
        UNIQUE(year, month)
      )
    ''');

    await db.execute('''
      CREATE TABLE $tableCategories (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        type TEXT NOT NULL CHECK(type IN ('income', 'expense')),
        iconCode INTEGER NOT NULL,
        colorValue INTEGER NOT NULL,
        isDefault INTEGER NOT NULL DEFAULT 1,
        UNIQUE(name, type)
      )
    ''');

    await db.execute('''
      CREATE TABLE $tableTransactions (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        monthId INTEGER NOT NULL,
        type TEXT NOT NULL CHECK(type IN ('income', 'expense')),
        amount REAL NOT NULL CHECK(amount > 0),
        category TEXT NOT NULL,
        description TEXT,
        date TEXT NOT NULL,
        createdAt TEXT NOT NULL,
        FOREIGN KEY (monthId) REFERENCES $tableMonths (id) ON DELETE CASCADE
      )
    ''');

    await db.execute(
      'CREATE INDEX idx_transactions_month ON $tableTransactions (monthId)',
    );
    await db.execute(
      'CREATE INDEX idx_transactions_date ON $tableTransactions (date DESC)',
    );
    await db.execute(
      'CREATE INDEX idx_transactions_type ON $tableTransactions (type)',
    );

    await createSavingsTables(db);
    await seedDefaultCategories(db);
  }

  static Future<void> createSavingsTables(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS $tableSavingsPlans (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        monthId INTEGER NOT NULL UNIQUE,
        targetAmount REAL NOT NULL CHECK(targetAmount >= 0),
        isSuggested INTEGER NOT NULL DEFAULT 0,
        updatedAt TEXT NOT NULL,
        FOREIGN KEY (monthId) REFERENCES $tableMonths (id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS $tableSavingsEntries (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        monthId INTEGER NOT NULL,
        amount REAL NOT NULL CHECK(amount > 0),
        note TEXT,
        date TEXT NOT NULL,
        transactionId INTEGER,
        deductedFromBalance INTEGER NOT NULL DEFAULT 0,
        createdAt TEXT NOT NULL,
        FOREIGN KEY (monthId) REFERENCES $tableMonths (id) ON DELETE CASCADE,
        FOREIGN KEY (transactionId) REFERENCES $tableTransactions (id) ON DELETE SET NULL
      )
    ''');

    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_savings_entries_month ON $tableSavingsEntries (monthId)',
    );
  }

  /// Safely upgrades existing v1 or v2 databases to v3 while preserving user records.
  static Future<void> upgradeSchema(
    Database db,
    int oldVersion,
    int newVersion,
  ) async {
    if (oldVersion < 2) {
      await db.execute('PRAGMA foreign_keys = OFF');
      try {
        final tables = await db.rawQuery(
          "SELECT name FROM sqlite_master WHERE type = 'table'",
        );
        final tableNames = tables.map((r) => r['name'] as String).toSet();

        if (tableNames.contains('monthly_budgets')) {
          await db.execute(
            'ALTER TABLE monthly_budgets RENAME TO _v1_monthly_budgets',
          );
        }
        if (tableNames.contains('transactions')) {
          await db.execute(
            'ALTER TABLE transactions RENAME TO _v1_transactions',
          );
        }
        if (tableNames.contains('categories')) {
          await db.execute(
            'ALTER TABLE categories RENAME TO _v1_categories',
          );
        }

        await createSchemaAndSeed(db, newVersion);

        if (tableNames.contains('monthly_budgets')) {
          final oldBudgets = await db.query('_v1_monthly_budgets');
          for (final b in oldBudgets) {
            final year = b['year'] as int;
            final month = b['month'] as int;
            final startDate = DateTime(year, month, 1);
            final endDate = DateTime(year, month + 1, 0, 23, 59, 59);
            await db.insert(tableMonths, {
              'id': b['id'],
              'year': year,
              'month': month,
              'startDate': startDate.toIso8601String(),
              'endDate': endDate.toIso8601String(),
              'openingBalance': (b['opening_balance'] as num).toDouble(),
              'totalAdded': 0.0,
              'totalExpenses': 0.0,
              'isClosed': 0,
              'createdAt': b['created_at'] as String,
            });
          }
        }

        if (tableNames.contains('transactions') &&
            tableNames.contains('categories')) {
          final oldCats = await db.query('_v1_categories');
          final catNameById = <int, String>{
            for (final c in oldCats) c['id'] as int: c['name'] as String,
          };

          final oldTxs = await db.query('_v1_transactions');
          for (final t in oldTxs) {
            final oldType = t['type'] as String;
            final newType = oldType == 'addition' ? 'income' : 'expense';
            final oldCatName =
                catNameById[t['category_id'] as int] ?? 'أخرى';
            final title = (t['title'] as String?)?.trim() ?? '';
            final note = (t['note'] as String?)?.trim() ?? '';
            final description = [title, note]
                .where((s) => s.isNotEmpty)
                .join(' - ');
            final amount = (t['amount'] as num).toDouble();
            if (amount <= 0) continue;

            await db.insert(tableTransactions, {
              'id': t['id'],
              'monthId': t['budget_id'],
              'type': newType,
              'amount': amount,
              'category': oldCatName,
              'description': description.isEmpty ? null : description,
              'date': t['transaction_date'] as String,
              'createdAt': t['created_at'] as String,
            });
          }

          // Recalculate synced totals in months from migrated transactions
          final monthRows = await db.query(tableMonths, columns: ['id']);
          for (final row in monthRows) {
            final monthId = row['id'] as int;
            await recalculateMonthTotals(db, monthId);
          }
        }

        await db.execute('DROP TABLE IF EXISTS _v1_transactions');
        await db.execute('DROP TABLE IF EXISTS _v1_monthly_budgets');
        await db.execute('DROP TABLE IF EXISTS _v1_categories');
      } finally {
        await db.execute('PRAGMA foreign_keys = ON');
      }
    }

    if (oldVersion < 3) {
      await createSavingsTables(db);
    }
  }

  /// Syncs cached totals (`totalAdded`, `totalExpenses`) on the `months` row
  /// strictly from `SUM(amount)` inside `transactions`.
  static Future<void> recalculateMonthTotals(
    DatabaseExecutor executor,
    int monthId,
  ) async {
    final rows = await executor.rawQuery('''
      SELECT
        COALESCE(SUM(CASE WHEN type = 'income' THEN amount ELSE 0 END), 0) AS totalIncome,
        COALESCE(SUM(CASE WHEN type = 'expense' THEN amount ELSE 0 END), 0) AS totalExpenses
      FROM $tableTransactions
      WHERE monthId = ?
    ''', [monthId]);

    final totalAdded = rows.isEmpty
        ? 0.0
        : (rows.first['totalIncome'] as num).toDouble();
    final totalExpenses = rows.isEmpty
        ? 0.0
        : (rows.first['totalExpenses'] as num).toDouble();

    await executor.update(
      tableMonths,
      {
        'totalAdded': totalAdded,
        'totalExpenses': totalExpenses,
      },
      where: 'id = ?',
      whereArgs: [monthId],
    );
  }

  static Future<void> seedDefaultCategories(Database db) async {
    final batch = db.batch();
    for (final category in defaultCategories()) {
      batch.insert(
        tableCategories,
        category.toMap(),
        conflictAlgorithm: ConflictAlgorithm.ignore,
      );
    }
    await batch.commit(noResult: true);
  }

  /// Default expandable categories.
  static List<CategoryModel> defaultCategories() {
    return [
      // Expense categories (exact requested list)
      CategoryModel(
        name: 'الطعام',
        type: TransactionType.expense,
        iconCode: Icons.restaurant_rounded.codePoint,
        colorValue: const Color(0xFFE11D48).toARGB32(),
      ),
      CategoryModel(
        name: 'المواصلات',
        type: TransactionType.expense,
        iconCode: Icons.directions_car_rounded.codePoint,
        colorValue: const Color(0xFF0284C7).toARGB32(),
      ),
      CategoryModel(
        name: 'التسوق',
        type: TransactionType.expense,
        iconCode: Icons.shopping_bag_rounded.codePoint,
        colorValue: const Color(0xFFDB2777).toARGB32(),
      ),
      CategoryModel(
        name: 'الفواتير',
        type: TransactionType.expense,
        iconCode: Icons.receipt_long_rounded.codePoint,
        colorValue: const Color(0xFFD97706).toARGB32(),
      ),
      CategoryModel(
        name: 'التعليم',
        type: TransactionType.expense,
        iconCode: Icons.school_rounded.codePoint,
        colorValue: const Color(0xFF4F46E5).toARGB32(),
      ),
      CategoryModel(
        name: 'الصحة',
        type: TransactionType.expense,
        iconCode: Icons.local_hospital_rounded.codePoint,
        colorValue: const Color(0xFFDC2626).toARGB32(),
      ),
      CategoryModel(
        name: 'الترفيه',
        type: TransactionType.expense,
        iconCode: Icons.movie_rounded.codePoint,
        colorValue: const Color(0xFF9333EA).toARGB32(),
      ),
      CategoryModel(
        name: 'المنزل',
        type: TransactionType.expense,
        iconCode: Icons.home_rounded.codePoint,
        colorValue: const Color(0xFF0D9488).toARGB32(),
      ),
      CategoryModel(
        name: 'أخرى',
        type: TransactionType.expense,
        iconCode: Icons.category_rounded.codePoint,
        colorValue: const Color(0xFF64748B).toARGB32(),
      ),
      // Income categories
      CategoryModel(
        name: 'علاوة',
        type: TransactionType.income,
        iconCode: Icons.trending_up_rounded.codePoint,
        colorValue: const Color(0xFF15803D).toARGB32(),
      ),
      CategoryModel(
        name: 'دخل إضافي',
        type: TransactionType.income,
        iconCode: Icons.add_card_rounded.codePoint,
        colorValue: const Color(0xFF0F766E).toARGB32(),
      ),
      CategoryModel(
        name: 'مكافأة',
        type: TransactionType.income,
        iconCode: Icons.card_giftcard_rounded.codePoint,
        colorValue: const Color(0xFF059669).toARGB32(),
      ),
      CategoryModel(
        name: 'هدية',
        type: TransactionType.income,
        iconCode: Icons.volunteer_activism_rounded.codePoint,
        colorValue: const Color(0xFF0D9488).toARGB32(),
      ),
      CategoryModel(
        name: 'استرداد مبلغ',
        type: TransactionType.income,
        iconCode: Icons.replay_rounded.codePoint,
        colorValue: const Color(0xFF0284C7).toARGB32(),
      ),
      CategoryModel(
        name: 'أخرى',
        type: TransactionType.income,
        iconCode: Icons.account_balance_wallet_rounded.codePoint,
        colorValue: const Color(0xFF475569).toARGB32(),
      ),
    ];
  }

  Future<void> close() async {
    final db = _database;
    if (db != null && db.isOpen) {
      await db.close();
      _database = null;
    }
  }
}
