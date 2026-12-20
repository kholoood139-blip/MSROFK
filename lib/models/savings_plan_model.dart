class SavingsPlanModel {
  const SavingsPlanModel({
    this.id,
    required this.monthId,
    required this.targetAmount,
    this.isSuggested = false,
    required this.updatedAt,
  });

  final int? id;
  final int monthId;
  final double targetAmount;
  final bool isSuggested;
  final DateTime updatedAt;

  Map<String, Object?> toMap() {
    return {
      if (id != null) 'id': id,
      'monthId': monthId,
      'targetAmount': targetAmount,
      'isSuggested': isSuggested ? 1 : 0,
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  factory SavingsPlanModel.fromMap(Map<String, Object?> map) {
    return SavingsPlanModel(
      id: map['id'] as int?,
      monthId: map['monthId'] as int,
      targetAmount: (map['targetAmount'] as num).toDouble(),
      isSuggested: (map['isSuggested'] as int? ?? 0) == 1,
      updatedAt: DateTime.parse(map['updatedAt'] as String),
    );
  }
}

class SavingsEntryModel {
  const SavingsEntryModel({
    this.id,
    required this.monthId,
    required this.amount,
    this.note,
    required this.date,
    this.transactionId,
    this.deductedFromBalance = false,
    required this.createdAt,
  });

  final int? id;
  final int monthId;
  final double amount;
  final String? note;
  final DateTime date;
  final int? transactionId;
  final bool deductedFromBalance;
  final DateTime createdAt;

  Map<String, Object?> toMap() {
    final cleanNote = note?.trim();
    return {
      if (id != null) 'id': id,
      'monthId': monthId,
      'amount': amount,
      'note': (cleanNote == null || cleanNote.isEmpty) ? null : cleanNote,
      'date': date.toIso8601String(),
      'transactionId': transactionId,
      'deductedFromBalance': deductedFromBalance ? 1 : 0,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  factory SavingsEntryModel.fromMap(Map<String, Object?> map) {
    return SavingsEntryModel(
      id: map['id'] as int?,
      monthId: map['monthId'] as int,
      amount: (map['amount'] as num).toDouble(),
      note: map['note'] as String?,
      date: DateTime.parse(map['date'] as String),
      transactionId: map['transactionId'] as int?,
      deductedFromBalance: (map['deductedFromBalance'] as int? ?? 0) == 1,
      createdAt: DateTime.parse(map['createdAt'] as String),
    );
  }
}

class SavingsSummaryModel {
  const SavingsSummaryModel({
    required this.monthlyIncome,
    required this.totalExpenses,
    required this.remainingBalance,
    required this.targetAmount,
    required this.savedAmount,
    required this.hasManualGoal,
    required this.isUsingSuggestedGoal,
    required this.suggestedTarget,
    required this.historicalAverageExpenses,
    required this.hasHistoricalAverage,
    required this.entries,
  });

  /// إجمالي الدخل المتاح للشهر = الرصيد الافتتاحي + إجمالي الإضافات
  final double monthlyIncome;

  /// إجمالي المصروفات المسجلة للشهر
  final double totalExpenses;

  /// الرصيد المتبقي = الدخل الشهري - المصروفات (منفصل عن المدخر)
  final double remainingBalance;

  /// هدف الادخار الشهري (0 إذا لم يُحدد)
  final double targetAmount;

  /// المبلغ المدخر فعليًا من جدول `savings_entries` فقط
  final double savedAmount;

  /// هل قام المستخدم بتحديد هدف يدوي/معتمد لهذا الشهر؟
  final bool hasManualGoal;

  /// هل الهدف الحالي معتمد من الاقتراح الذكي المحلي؟
  final bool isUsingSuggestedGoal;

  /// الهدف المقترح محليًا بناءً على بيانات الشهر/الأشهر السابقة
  final double suggestedTarget;

  /// متوسط المصروفات الشهري من الأشهر السابقة (إن وُجدت)
  final double historicalAverageExpenses;

  final bool hasHistoricalAverage;

  final List<SavingsEntryModel> entries;

  /// نسبة تحقيق هدف الادخار (0..1 للعرض في ProgressBar)
  double get goalProgress {
    if (targetAmount <= 0) return 0;
    return (savedAmount / targetAmount).clamp(0.0, 1.0);
  }

  /// النسبة الفعلية لتحقيق الهدف (قد تتجاوز 1.0)
  double get rawGoalRatio {
    if (targetAmount <= 0) return 0;
    return savedAmount / targetAmount;
  }

  /// نسبة الادخار من الدخل الشهري
  double get savingsRateOfIncome {
    if (monthlyIncome <= 0) return 0;
    return (savedAmount / monthlyIncome).clamp(0.0, 1.0);
  }

  /// المتبقي لتحقيق الهدف
  double get remainingToGoal {
    final diff = targetAmount - savedAmount;
    return diff > 0 ? diff : 0;
  }

  /// هل تحقق الهدف بالكامل؟
  bool get isGoalReached => targetAmount > 0 && savedAmount >= targetAmount;

  /// هل تجاوزت المصروفات الحد المناسب (متوسط الأشهر السابقة، أو الحد المسموح بعد طرح الهدف)؟
  bool get isSpendingAboveAverage {
    if (totalExpenses <= 0) return false;
    if (hasHistoricalAverage && historicalAverageExpenses > 0) {
      return totalExpenses > historicalAverageExpenses;
    }
    if (targetAmount > 0 && monthlyIncome > targetAmount) {
      final safeLimit = monthlyIncome - targetAmount;
      return totalExpenses > safeLimit;
    }
    return false;
  }

  static const SavingsSummaryModel empty = SavingsSummaryModel(
    monthlyIncome: 0,
    totalExpenses: 0,
    remainingBalance: 0,
    targetAmount: 0,
    savedAmount: 0,
    hasManualGoal: false,
    isUsingSuggestedGoal: false,
    suggestedTarget: 0,
    historicalAverageExpenses: 0,
    hasHistoricalAverage: false,
    entries: [],
  );
}
