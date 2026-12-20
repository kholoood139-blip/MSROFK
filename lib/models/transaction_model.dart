import 'category_model.dart';

class TransactionModel {
  const TransactionModel({
    this.id,
    required this.monthId,
    required this.type,
    required this.amount,
    required this.category,
    this.description,
    required this.date,
    required this.createdAt,
    this.categoryMeta,
  });

  final int? id;
  final int monthId;
  final TransactionType type;
  final double amount;
  final String category;
  final String? description;
  final DateTime date;
  final DateTime createdAt;
  final CategoryModel? categoryMeta;

  bool get isIncome => type == TransactionType.income;
  bool get isExpense => type == TransactionType.expense;

  /// Title shown in lists: description if present, otherwise the category name.
  String get displayTitle {
    final trimmed = description?.trim() ?? '';
    if (trimmed.isNotEmpty) return trimmed;
    return category.trim().isNotEmpty ? category : type.arabicLabel;
  }

  /// Validates transaction rules before persisting to SQLite.
  static void validate({
    required TransactionType type,
    required double amount,
    required String category,
    required DateTime? date,
  }) {
    if (amount.isNaN || amount.isInfinite || amount <= 0) {
      throw ArgumentError('المبلغ يجب أن يكون أكبر من صفر');
    }
    if (type == TransactionType.expense && category.trim().isEmpty) {
      throw ArgumentError('التصنيف مطلوب للمصروف');
    }
    if (date == null) {
      throw ArgumentError('التاريخ مطلوب');
    }
  }

  TransactionModel copyWith({
    int? id,
    int? monthId,
    TransactionType? type,
    double? amount,
    String? category,
    Object? description = _sentinel,
    DateTime? date,
    DateTime? createdAt,
    CategoryModel? categoryMeta,
  }) {
    return TransactionModel(
      id: id ?? this.id,
      monthId: monthId ?? this.monthId,
      type: type ?? this.type,
      amount: amount ?? this.amount,
      category: category ?? this.category,
      description: identical(description, _sentinel)
          ? this.description
          : description as String?,
      date: date ?? this.date,
      createdAt: createdAt ?? this.createdAt,
      categoryMeta: categoryMeta ?? this.categoryMeta,
    );
  }

  Map<String, Object?> toMap() {
    final cleanDescription = description?.trim();
    return {
      if (id != null) 'id': id,
      'monthId': monthId,
      'type': type.dbValue,
      'amount': amount,
      'category': category.trim(),
      'description':
          (cleanDescription == null || cleanDescription.isEmpty)
              ? null
              : cleanDescription,
      'date': date.toIso8601String(),
      'createdAt': createdAt.toIso8601String(),
    };
  }

  factory TransactionModel.fromMap(
    Map<String, Object?> map, {
    CategoryModel? categoryMeta,
  }) {
    return TransactionModel(
      id: map['id'] as int?,
      monthId: map['monthId'] as int,
      type: TransactionType.fromDb(map['type'] as String),
      amount: (map['amount'] as num).toDouble(),
      category: map['category'] as String,
      description: map['description'] as String?,
      date: DateTime.parse(map['date'] as String),
      createdAt: DateTime.parse(map['createdAt'] as String),
      categoryMeta: categoryMeta,
    );
  }
}

const Object _sentinel = Object();
