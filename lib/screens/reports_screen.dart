import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/constants/app_strings.dart';
import '../core/theme/app_theme.dart';
import '../core/utils/formatters.dart';
import '../providers/budget_provider.dart';
import '../providers/settings_provider.dart';
import '../widgets/empty_budget_view.dart';
import '../widgets/start_month_dialog.dart';
import '../widgets/stat_mini_card.dart';
import '../widgets/state_views.dart';
import 'add_expense_screen.dart';

class ReportsScreen extends StatelessWidget {
  const ReportsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final budgetProvider = context.watch<BudgetProvider>();
    final settings = context.watch<SettingsProvider>();
    final currency = settings.currency;
    final summary = budgetProvider.summary;
    final colorScheme = Theme.of(context).colorScheme;
    final topCategory = budgetProvider.topExpenseCategory;
    final dailyAverage = budgetProvider.averageDailyExpense;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(AppStrings.navStats),
            Text(
              AppFormatters.formatMonthYear(
                budgetProvider.selectedYear,
                budgetProvider.selectedMonth,
              ),
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
      body: budgetProvider.isLoading
          ? const LoadingStateView(message: 'جاري تحميل الإحصائيات...')
          : budgetProvider.errorMessage != null &&
                  budgetProvider.activeMonth == null
              ? ErrorStateView(
                  message: budgetProvider.errorMessage!,
                  onRetry: () => budgetProvider.initialize(currency: currency),
                )
              : budgetProvider.activeMonth == null
              ? EmptyBudgetView(
                  year: budgetProvider.selectedYear,
                  month: budgetProvider.selectedMonth,
                  onStartMonth: () {
                    StartMonthDialog.show(
                      context,
                      initialYear: budgetProvider.selectedYear,
                      initialMonth: budgetProvider.selectedMonth,
                    );
                  },
                )
              : ListView(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                  children: [
                    // Primary total expenses highlight card
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFF231817), Color(0xFF2E1A18)],
                          begin: AlignmentDirectional.topStart,
                          end: AlignmentDirectional.bottomEnd,
                        ),
                        borderRadius: BorderRadius.circular(22),
                        border: Border.all(
                          color: AppTheme.accent.withValues(alpha: 0.35),
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 52,
                            height: 52,
                            decoration: BoxDecoration(
                              color: AppTheme.accent.withValues(alpha: 0.18),
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: const Icon(
                              Icons.insights_rounded,
                              color: AppTheme.accent,
                              size: 26,
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  AppStrings.totalExpenses,
                                  style: TextStyle(
                                    color: colorScheme.onSurfaceVariant,
                                    fontSize: 13,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                FittedBox(
                                  fit: BoxFit.scaleDown,
                                  alignment: AlignmentDirectional.centerStart,
                                  child: Text(
                                    AppFormatters.formatCurrency(
                                      summary.totalExpenses,
                                      currency,
                                    ),
                                    style: const TextStyle(
                                      color: AppTheme.expenseColor,
                                      fontSize: 28,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),

                    // KPI cards: متوسط المصروف اليومي + عدد العمليات
                    Row(
                      children: [
                        Expanded(
                          child: StatMiniCard(
                            label: 'متوسط المصروف اليومي',
                            value: AppFormatters.formatCurrency(
                              dailyAverage,
                              currency,
                            ),
                            icon: Icons.today_rounded,
                            accentColor: AppTheme.accentSoft,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: StatMiniCard(
                            label: 'عدد العمليات',
                            value: '${budgetProvider.totalOperationsCount}',
                            subtitle:
                                '${budgetProvider.expenseCount} مصروف • ${budgetProvider.incomeCount} دخل',
                            icon: Icons.receipt_long_rounded,
                            accentColor: AppTheme.additionColor,
                          ),
                        ),
                      ],
                    ),
                    if (topCategory != null) ...[
                      const SizedBox(height: 12),
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Row(
                            children: [
                              Container(
                                width: 46,
                                height: 46,
                                decoration: BoxDecoration(
                                  color: topCategory.category.color
                                      .withValues(alpha: 0.18),
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: Icon(
                                  topCategory.category.icon,
                                  color: topCategory.category.color,
                                  size: 24,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'أكثر تصنيف تم الإنفاق عليه',
                                      style: TextStyle(
                                        color: colorScheme.onSurfaceVariant,
                                        fontSize: 12,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      topCategory.category.name,
                                      style: const TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(
                                    AppFormatters.formatCurrency(
                                      topCategory.total,
                                      currency,
                                    ),
                                    style: const TextStyle(
                                      color: AppTheme.expenseColor,
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  Text(
                                    AppFormatters.formatPercent(
                                      topCategory.percentage,
                                    ),
                                    style: TextStyle(
                                      color: colorScheme.onSurfaceVariant,
                                      fontSize: 11.5,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),

                    // Pie chart: توزيع المصروفات حسب التصنيف
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'توزيع المصروفات حسب التصنيف',
                              style: Theme.of(context)
                                  .textTheme
                                  .titleMedium
                                  ?.copyWith(fontWeight: FontWeight.w700),
                            ),
                            const SizedBox(height: 16),
                            if (summary.categoryTotals.isEmpty)
                              EmptyStateCard(
                                icon: Icons.pie_chart_outline_rounded,
                                title: 'لا توجد مصروفات حتى الآن',
                                subtitle: 'ابدأ بتسجيل أول مصروف لك.',
                                actionLabel: AppStrings.addExpense,
                                onAction: () => AddExpenseScreen.open(context),
                              )
                            else ...[
                              SizedBox(
                                height: 220,
                                child: PieChart(
                                  PieChartData(
                                    sectionsSpace: 3,
                                    centerSpaceRadius: 54,
                                    sections: summary.categoryTotals
                                        .map(
                                          (item) => PieChartSectionData(
                                            color: item.category.color,
                                            value: item.total,
                                            radius: 54,
                                            title: item.percentage >= 0.08
                                                ? AppFormatters.formatPercent(
                                                    item.percentage,
                                                  )
                                                : '',
                                            titleStyle: const TextStyle(
                                              fontSize: 11.5,
                                              fontWeight: FontWeight.w700,
                                              color: Colors.white,
                                            ),
                                          ),
                                        )
                                        .toList(),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 18),
                              ...summary.categoryTotals.map(
                                (item) => Padding(
                                  padding: const EdgeInsets.only(bottom: 12),
                                  child: Column(
                                    children: [
                                      Row(
                                        children: [
                                          Container(
                                            width: 10,
                                            height: 10,
                                            decoration: BoxDecoration(
                                              color: item.category.color,
                                              shape: BoxShape.circle,
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          Icon(
                                            item.category.icon,
                                            size: 17,
                                            color: item.category.color,
                                          ),
                                          const SizedBox(width: 6),
                                          Expanded(
                                            child: Text(
                                              '${item.category.name} (${item.count})',
                                              style: const TextStyle(
                                                fontWeight: FontWeight.w600,
                                                fontSize: 13.5,
                                              ),
                                            ),
                                          ),
                                          Text(
                                            AppFormatters.formatCurrency(
                                              item.total,
                                              currency,
                                            ),
                                            style: const TextStyle(
                                              fontWeight: FontWeight.w700,
                                              fontSize: 13,
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          SizedBox(
                                            width: 36,
                                            child: Text(
                                              AppFormatters.formatPercent(
                                                item.percentage,
                                              ),
                                              textAlign: TextAlign.end,
                                              style: TextStyle(
                                                fontSize: 11.5,
                                                color: colorScheme
                                                    .onSurfaceVariant,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 6),
                                      ClipRRect(
                                        borderRadius: BorderRadius.circular(6),
                                        child: LinearProgressIndicator(
                                          value: item.percentage.clamp(0, 1),
                                          minHeight: 6,
                                          backgroundColor: item.category.color
                                              .withValues(alpha: 0.14),
                                          valueColor:
                                              AlwaysStoppedAnimation<Color>(
                                            item.category.color,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Bar chart comparing month metrics
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'مقارنة الميزانية الشهرية',
                              style: Theme.of(context)
                                  .textTheme
                                  .titleMedium
                                  ?.copyWith(fontWeight: FontWeight.w700),
                            ),
                            const SizedBox(height: 18),
                            SizedBox(
                              height: 220,
                              child: _BudgetComparisonBarChart(
                                openingBalance: summary.openingBalance,
                                totalIncome: summary.totalIncome,
                                totalExpenses: summary.totalExpenses,
                                availableBalance: summary.availableBalance
                                    .clamp(0, double.infinity),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
    );
  }
}

class _BudgetComparisonBarChart extends StatelessWidget {
  const _BudgetComparisonBarChart({
    required this.openingBalance,
    required this.totalIncome,
    required this.totalExpenses,
    required this.availableBalance,
  });

  final double openingBalance;
  final double totalIncome;
  final double totalExpenses;
  final double availableBalance;

  @override
  Widget build(BuildContext context) {
    final values = [
      openingBalance,
      totalIncome,
      totalExpenses,
      availableBalance,
    ];
    final maxValue = values.reduce((a, b) => a > b ? a : b);
    final topY = maxValue <= 0 ? 100.0 : maxValue * 1.2;
    final labelColor = Theme.of(context).colorScheme.onSurfaceVariant;

    const labels = ['البداية', 'الإضافات', 'المصروفات', 'المتبقي'];
    const colors = [
      Color(0xFF64748B),
      AppTheme.additionColor,
      AppTheme.expenseColor,
      AppTheme.accent,
    ];

    return BarChart(
      BarChartData(
        maxY: topY,
        alignment: BarChartAlignment.spaceAround,
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          getDrawingHorizontalLine: (value) => FlLine(
            color: labelColor.withValues(alpha: 0.14),
            strokeWidth: 1,
          ),
        ),
        borderData: FlBorderData(show: false),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          rightTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 48,
              getTitlesWidget: (value, meta) {
                if (value == meta.max) return const SizedBox.shrink();
                return Text(
                  AppFormatters.formatCompact(value),
                  style: TextStyle(fontSize: 10, color: labelColor),
                );
              },
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 30,
              getTitlesWidget: (value, meta) {
                final idx = value.toInt();
                if (idx < 0 || idx >= labels.length) {
                  return const SizedBox.shrink();
                }
                return Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    labels[idx],
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: labelColor,
                    ),
                  ),
                );
              },
            ),
          ),
        ),
        barGroups: List.generate(values.length, (i) {
          return BarChartGroupData(
            x: i,
            barRods: [
              BarChartRodData(
                toY: values[i],
                color: colors[i],
                width: 24,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(8),
                ),
              ),
            ],
          );
        }),
      ),
    );
  }
}
