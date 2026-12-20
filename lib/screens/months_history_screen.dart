import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/constants/app_strings.dart';
import '../core/theme/app_theme.dart';
import '../core/utils/formatters.dart';
import '../providers/budget_provider.dart';
import '../providers/settings_provider.dart';
import '../widgets/start_month_dialog.dart';
import '../widgets/state_views.dart';
import 'month_details_screen.dart';

class MonthsHistoryScreen extends StatelessWidget {
  const MonthsHistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final budgetProvider = context.watch<BudgetProvider>();
    final currency = context.watch<SettingsProvider>().currency;
    final colorScheme = Theme.of(context).colorScheme;
    final months = budgetProvider.allMonths;

    return Scaffold(
      appBar: AppBar(
        title: const Text(AppStrings.navMonthsHistory),
        actions: [
          IconButton(
            tooltip: AppStrings.startNewMonth,
            onPressed: () {
              StartMonthDialog.show(
                context,
                initialYear: budgetProvider.currentYear,
                initialMonth: budgetProvider.currentMonth,
              );
            },
            icon: const Icon(Icons.add_circle_outline_rounded),
          ),
        ],
      ),
      body: budgetProvider.isLoading
          ? const LoadingStateView(message: 'جاري تحميل سجل الأشهر...')
          : budgetProvider.errorMessage != null && months.isEmpty
              ? ErrorStateView(
                  message: budgetProvider.errorMessage!,
                  onRetry: () => budgetProvider.initialize(currency: currency),
                )
              : months.isEmpty
              ? Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(24),
                    child: Card(
                      child: Padding(
                        padding: const EdgeInsets.all(28),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 72,
                              height: 72,
                              decoration: BoxDecoration(
                                color: AppTheme.accent.withValues(alpha: 0.14),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.calendar_month_rounded,
                                size: 36,
                                color: AppTheme.accent,
                              ),
                            ),
                            const SizedBox(height: 16),
                            Text(
                              AppStrings.noMonthsHistoryYet,
                              style: Theme.of(context)
                                  .textTheme
                                  .titleMedium
                                  ?.copyWith(fontWeight: FontWeight.w700),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 18),
                            FilledButton.icon(
                              onPressed: () {
                                StartMonthDialog.show(
                                  context,
                                  initialYear: budgetProvider.currentYear,
                                  initialMonth: budgetProvider.currentMonth,
                                );
                              },
                              icon: const Icon(Icons.add_rounded),
                              label: const Text(AppStrings.startNewMonth),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                  itemCount: months.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final month = months[index];
                    final summary = budgetProvider.summaryForMonth(month);
                    final isCurrent =
                        budgetProvider.activeMonth?.id == month.id &&
                            !month.isClosed;
                    final remainingNegative = summary.availableBalance < 0;

                    return Card(
                      child: InkWell(
                        borderRadius: BorderRadius.circular(20),
                        onTap: () {
                          MonthDetailsScreen.open(context, month: month);
                        },
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(9),
                                    decoration: BoxDecoration(
                                      color: (isCurrent
                                              ? AppTheme.accent
                                              : colorScheme.onSurfaceVariant)
                                          .withValues(alpha: 0.14),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Icon(
                                      month.isClosed
                                          ? Icons.lock_clock_rounded
                                          : Icons.calendar_month_rounded,
                                      size: 20,
                                      color: isCurrent
                                          ? AppTheme.accent
                                          : colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      AppFormatters.formatMonthYear(
                                        month.year,
                                        month.month,
                                      ),
                                      style: const TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: isCurrent
                                          ? AppTheme.accent
                                              .withValues(alpha: 0.18)
                                          : colorScheme.surfaceContainerHighest,
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: Text(
                                      isCurrent ? 'الشهر الحالي' : 'منتهي',
                                      style: TextStyle(
                                        color: isCurrent
                                            ? AppTheme.accent
                                            : colorScheme.onSurfaceVariant,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  Icon(
                                    Icons.chevron_left_rounded,
                                    color: colorScheme.onSurfaceVariant,
                                  ),
                                ],
                              ),
                              const SizedBox(height: 14),
                              const Divider(height: 1),
                              const SizedBox(height: 12),
                              Row(
                                children: [
                                  Expanded(
                                    child: _MonthMetric(
                                      label: 'بداية الشهر',
                                      value: AppFormatters.formatCurrency(
                                        summary.openingBalance,
                                        currency,
                                      ),
                                      color: colorScheme.onSurface,
                                    ),
                                  ),
                                  Expanded(
                                    child: _MonthMetric(
                                      label: AppStrings.totalIncome,
                                      value: AppFormatters.formatCurrency(
                                        summary.totalIncome,
                                        currency,
                                      ),
                                      color: AppTheme.additionColor,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              Row(
                                children: [
                                  Expanded(
                                    child: _MonthMetric(
                                      label: AppStrings.totalExpenses,
                                      value: AppFormatters.formatCurrency(
                                        summary.totalExpenses,
                                        currency,
                                      ),
                                      color: AppTheme.expenseColor,
                                    ),
                                  ),
                                  Expanded(
                                    child: _MonthMetric(
                                      label: 'المبلغ المتبقي',
                                      value: AppFormatters.formatCurrency(
                                        summary.availableBalance,
                                        currency,
                                      ),
                                      color: remainingNegative
                                          ? AppTheme.expenseColor
                                          : AppTheme.accentSoft,
                                      isBold: true,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
    );
  }
}

class _MonthMetric extends StatelessWidget {
  const _MonthMetric({
    required this.label,
    required this.value,
    required this.color,
    this.isBold = false,
  });

  final String label;
  final String value;
  final Color color;
  final bool isBold;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 11,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 2),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: AlignmentDirectional.centerStart,
          child: Text(
            value,
            style: TextStyle(
              fontSize: isBold ? 15 : 13.5,
              fontWeight: isBold ? FontWeight.w700 : FontWeight.w600,
              color: color,
            ),
          ),
        ),
      ],
    );
  }
}
