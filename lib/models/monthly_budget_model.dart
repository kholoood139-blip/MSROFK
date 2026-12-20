class MonthlyBudgetModel {
  const MonthlyBudgetModel({
    this.id,
    required this.year,
    required this.month,
    required this.startDate,
    required this.endDate,
    required this.openingBalance,
    this.totalAdded = 0,
    this.totalExpenses = 0,
    this.isClosed = false,
    required this.createdAt,
  });

  final int? id;
  final int year;
  final int month;
  final DateTime startDate;
  final DateTime endDate;
  final double openingBalance;
  final double totalAdded;
  final double totalExpenses;
  final bool isClosed;
  final DateTime createdAt;

  /// الرصيد المتاح المحسوب من: الرصيد الافتتاحي + إجمالي الدخل - إجمالي المصروفات
  double get availableBalance => openingBalance + totalAdded - totalExpenses;

  MonthlyBudgetModel copyWith({
    int? id,
    int? year,
    int? month,
    DateTime? startDate,
    DateTime? endDate,
    double? openingBalance,
    double? totalAdded,
    double? totalExpenses,
    bool? isClosed,
    DateTime? createdAt,
  }) {
    return MonthlyBudgetModel(
      id: id ?? this.id,
      year: year ?? this.year,
      month: month ?? this.month,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      openingBalance: openingBalance ?? this.openingBalance,
      totalAdded: totalAdded ?? this.totalAdded,
      totalExpenses: totalExpenses ?? this.totalExpenses,
      isClosed: isClosed ?? this.isClosed,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, Object?> toMap() {
    return {
      if (id != null) 'id': id,
      'year': year,
      'month': month,
      'startDate': startDate.toIso8601String(),
      'endDate': endDate.toIso8601String(),
      'openingBalance': openingBalance,
      'totalAdded': totalAdded,
      'totalExpenses': totalExpenses,
      'isClosed': isClosed ? 1 : 0,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  factory MonthlyBudgetModel.fromMap(Map<String, Object?> map) {
    return MonthlyBudgetModel(
      id: map['id'] as int?,
      year: map['year'] as int,
      month: map['month'] as int,
      startDate: DateTime.parse(map['startDate'] as String),
      endDate: DateTime.parse(map['endDate'] as String),
      openingBalance: (map['openingBalance'] as num).toDouble(),
      totalAdded: (map['totalAdded'] as num? ?? 0).toDouble(),
      totalExpenses: (map['totalExpenses'] as num? ?? 0).toDouble(),
      isClosed: (map['isClosed'] as int? ?? 0) == 1,
      createdAt: DateTime.parse(map['createdAt'] as String),
    );
  }
}
