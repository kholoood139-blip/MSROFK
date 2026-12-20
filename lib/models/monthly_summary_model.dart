import 'category_model.dart';

class CategoryExpenseTotal {
  const CategoryExpenseTotal({
    required this.category,
    required this.total,
    required this.percentage,
    required this.count,
  });

  final CategoryModel category;
  final double total;
  final double percentage;
  final int count;
}

class MonthlySummaryModel {
  const MonthlySummaryModel({
    required this.openingBalance,
    required this.totalIncome,
    required this.totalExpenses,
    required this.categoryTotals,
  });

  final double openingBalance;
  final double totalIncome;
  final double totalExpenses;
  final List<CategoryExpenseTotal> categoryTotals;

  /// إجمالي المتاح = الرصيد الافتتاحي + إجمالي الدخل
  double get totalFunds => openingBalance + totalIncome;

  /// المعادلة الأساسية المحسوبة مباشرةً من قاعدة البيانات:
  /// availableBalance = openingBalance + totalIncome - totalExpenses
  double get availableBalance => openingBalance + totalIncome - totalExpenses;

  /// نسبة المصروفات إلى إجمالي المتاح (0..1 للعرض البصري)
  double get spentRatio {
    if (totalFunds <= 0) return totalExpenses > 0 ? 1.0 : 0.0;
    return (totalExpenses / totalFunds).clamp(0.0, 1.0);
  }

  /// نسبة المتبقي من إجمالي المتاح (قد تكون سالبة عند تجاوز الميزانية)
  double get remainingRatio {
    if (totalFunds <= 0) return 0.0;
    return availableBalance / totalFunds;
  }

  static const MonthlySummaryModel empty = MonthlySummaryModel(
    openingBalance: 0,
    totalIncome: 0,
    totalExpenses: 0,
    categoryTotals: [],
  );
}
