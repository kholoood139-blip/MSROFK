import 'package:flutter/material.dart';

import '../core/constants/app_currencies.dart';
import '../core/constants/app_strings.dart';
import '../core/theme/app_theme.dart';
import '../core/utils/formatters.dart';
import '../models/month_end_summary_model.dart';

enum MonthEndedAction {
  viewDetails,
  startNewMonth,
}

class MonthEndedDialog extends StatelessWidget {
  const MonthEndedDialog({
    super.key,
    required this.endedSummary,
    required this.currency,
  });

  final MonthEndSummaryModel endedSummary;
  final AppCurrency currency;

  static Future<MonthEndedAction?> show(
    BuildContext context, {
    required MonthEndSummaryModel endedSummary,
    required AppCurrency currency,
  }) {
    return showDialog<MonthEndedAction>(
      context: context,
      barrierDismissible: false,
      builder: (_) => MonthEndedDialog(
        endedSummary: endedSummary,
        currency: currency,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final monthName = AppFormatters.monthName(endedSummary.month.month);
    final summary = endedSummary.summary;
    final topCategory = endedSummary.topExpenseCategory;
    final colorScheme = Theme.of(context).colorScheme;

    return AlertDialog(
      title: Column(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: AppTheme.accent.withValues(alpha: 0.16),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.event_available_rounded,
              color: AppTheme.accent,
              size: 30,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'انتهى شهر $monthName',
            textAlign: TextAlign.center,
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 20),
          ),
          const SizedBox(height: 4),
          Text(
            'إليك ملخص ميزانيتك خلال ${AppFormatters.formatMonthYear(endedSummary.month.year, endedSummary.month.month)}',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w400,
              color: colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
      content: SingleChildScrollView(
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppTheme.darkSurface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: colorScheme.outlineVariant),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _SummaryMetricRow(
                label: AppStrings.monthStartBalance,
                value: AppFormatters.formatCurrency(
                  summary.openingBalance,
                  currency,
                ),
              ),
              const Divider(height: 16),
              _SummaryMetricRow(
                label: AppStrings.additions,
                value: AppFormatters.formatCurrency(
                  summary.totalIncome,
                  currency,
                ),
                valueColor: AppTheme.additionColor,
              ),
              const Divider(height: 16),
              _SummaryMetricRow(
                label: AppStrings.totalExpenses,
                value: AppFormatters.formatCurrency(
                  summary.totalExpenses,
                  currency,
                ),
                valueColor: AppTheme.expenseColor,
              ),
              const Divider(height: 16),
              _SummaryMetricRow(
                label: AppStrings.remainingBalance,
                value: AppFormatters.formatCurrency(
                  summary.availableBalance,
                  currency,
                ),
                valueColor: summary.availableBalance < 0
                    ? AppTheme.expenseColor
                    : AppTheme.accentSoft,
                isBold: true,
              ),
              const Divider(height: 16),
              _SummaryMetricRow(
                label: 'عدد عمليات المصروف',
                value: '${endedSummary.expenseCount}',
              ),
              const Divider(height: 16),
              _SummaryMetricRow(
                label: 'أكثر تصنيف تم الإنفاق عليه',
                value: topCategory != null
                    ? '${topCategory.category.name} (${AppFormatters.formatPercent(topCategory.percentage)})'
                    : 'لا توجد مصروفات',
              ),
            ],
          ),
        ),
      ),
      actionsAlignment: MainAxisAlignment.center,
      actions: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            FilledButton.icon(
              onPressed: () =>
                  Navigator.of(context).pop(MonthEndedAction.startNewMonth),
              icon: const Icon(Icons.add_circle_outline_rounded),
              label: const Text(AppStrings.startTheNewMonth),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: () =>
                  Navigator.of(context).pop(MonthEndedAction.viewDetails),
              icon: const Icon(Icons.visibility_outlined),
              label: const Text(AppStrings.viewMonthDetails),
            ),
          ],
        ),
      ],
    );
  }
}

class _SummaryMetricRow extends StatelessWidget {
  const _SummaryMetricRow({
    required this.label,
    required this.value,
    this.valueColor,
    this.isBold = false,
  });

  final String label;
  final String value;
  final Color? valueColor;
  final bool isBold;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12.5,
              color: colorScheme.onSurfaceVariant,
              fontWeight: isBold ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: isBold ? 14.5 : 13,
              fontWeight: FontWeight.w700,
              color: valueColor ?? colorScheme.onSurface,
            ),
          ),
        ),
      ],
    );
  }
}
