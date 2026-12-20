import 'monthly_budget_model.dart';
import 'monthly_summary_model.dart';

class MonthEndSummaryModel {
  const MonthEndSummaryModel({
    required this.month,
    required this.summary,
    required this.expenseCount,
    required this.incomeCount,
  });

  final MonthlyBudgetModel month;
  final MonthlySummaryModel summary;
  final int expenseCount;
  final int incomeCount;

  CategoryExpenseTotal? get topExpenseCategory =>
      summary.categoryTotals.isNotEmpty ? summary.categoryTotals.first : null;

  int get totalOperationsCount => expenseCount + incomeCount;
}
