import 'package:flutter/material.dart';

enum TransactionType {
  income,
  expense;

  String get dbValue => switch (this) {
        TransactionType.income => 'income',
        TransactionType.expense => 'expense',
      };

  static TransactionType fromDb(String value) {
    return value == 'income' || value == 'addition'
        ? TransactionType.income
        : TransactionType.expense;
  }

  String get arabicLabel => switch (this) {
        TransactionType.income => 'دخل',
        TransactionType.expense => 'مصروف',
      };
}

class CategoryModel {
  const CategoryModel({
    this.id,
    required this.name,
    required this.type,
    required this.iconCode,
    required this.colorValue,
    this.isDefault = true,
  });

  final int? id;
  final String name;
  final TransactionType type;
  final int iconCode;
  final int colorValue;
  final bool isDefault;

  /// Resolves a stored Material icon code point to a constant [IconData]
  /// instance so Flutter release icon tree-shaking works properly.
  static IconData iconFromCode(int codePoint) {
    return _iconMap[codePoint] ?? Icons.category_rounded;
  }

  static final Map<int, IconData> _iconMap = {
    // Expense category icons
    Icons.restaurant_rounded.codePoint: Icons.restaurant_rounded,
    Icons.directions_car_rounded.codePoint: Icons.directions_car_rounded,
    Icons.shopping_bag_rounded.codePoint: Icons.shopping_bag_rounded,
    Icons.receipt_long_rounded.codePoint: Icons.receipt_long_rounded,
    Icons.school_rounded.codePoint: Icons.school_rounded,
    Icons.local_hospital_rounded.codePoint: Icons.local_hospital_rounded,
    Icons.movie_rounded.codePoint: Icons.movie_rounded,
    Icons.home_rounded.codePoint: Icons.home_rounded,
    Icons.category_rounded.codePoint: Icons.category_rounded,
    // Income & savings icons
    Icons.trending_up_rounded.codePoint: Icons.trending_up_rounded,
    Icons.add_card_rounded.codePoint: Icons.add_card_rounded,
    Icons.card_giftcard_rounded.codePoint: Icons.card_giftcard_rounded,
    Icons.volunteer_activism_rounded.codePoint:
        Icons.volunteer_activism_rounded,
    Icons.replay_rounded.codePoint: Icons.replay_rounded,
    Icons.account_balance_wallet_rounded.codePoint:
        Icons.account_balance_wallet_rounded,
    Icons.savings_rounded.codePoint: Icons.savings_rounded,
    Icons.label_rounded.codePoint: Icons.label_rounded,
  };

  IconData get icon => iconFromCode(iconCode);
  Color get color => Color(colorValue);

  Map<String, Object?> toMap() {
    return {
      if (id != null) 'id': id,
      'name': name,
      'type': type.dbValue,
      'iconCode': iconCode,
      'colorValue': colorValue,
      'isDefault': isDefault ? 1 : 0,
    };
  }

  factory CategoryModel.fromMap(Map<String, Object?> map) {
    return CategoryModel(
      id: map['id'] as int?,
      name: map['name'] as String,
      type: TransactionType.fromDb(map['type'] as String),
      iconCode: (map['iconCode'] ?? map['icon_code']) as int,
      colorValue: (map['colorValue'] ?? map['color_value']) as int,
      isDefault: ((map['isDefault'] ?? map['is_default']) as int? ?? 1) == 1,
    );
  }
}
