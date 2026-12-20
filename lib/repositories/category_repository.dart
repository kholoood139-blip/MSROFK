import 'package:flutter/material.dart';
import 'package:sqflite/sqflite.dart';

import '../database/app_database.dart';
import '../models/category_model.dart';

class CategoryRepository {
  CategoryRepository({AppDatabase? database})
      : _database = database ?? AppDatabase.instance;

  final AppDatabase _database;

  Future<List<CategoryModel>> getCategories({TransactionType? type}) async {
    final db = await _database.database;
    final maps = await db.query(
      AppDatabase.tableCategories,
      where: type != null ? 'type = ?' : null,
      whereArgs: type != null ? [type.dbValue] : null,
      orderBy: 'id ASC',
    );
    return maps.map(CategoryModel.fromMap).toList();
  }

  /// Allows expanding categories dynamically in SQLite.
  Future<CategoryModel> addCategory({
    required String name,
    required TransactionType type,
    int? iconCode,
    int? colorValue,
  }) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      throw ArgumentError('اسم التصنيف مطلوب');
    }

    final db = await _database.database;
    final model = CategoryModel(
      name: trimmed,
      type: type,
      iconCode: iconCode ?? Icons.label_rounded.codePoint,
      colorValue: colorValue ?? const Color(0xFF0F766E).toARGB32(),
      isDefault: false,
    );

    final id = await db.insert(
      AppDatabase.tableCategories,
      model.toMap(),
      conflictAlgorithm: ConflictAlgorithm.abort,
    );
    return CategoryModel(
      id: id,
      name: model.name,
      type: model.type,
      iconCode: model.iconCode,
      colorValue: model.colorValue,
      isDefault: false,
    );
  }
}
