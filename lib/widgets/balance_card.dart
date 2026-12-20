import 'package:flutter/material.dart';

import '../core/constants/app_currencies.dart';
import '../core/constants/app_strings.dart';
import '../core/theme/app_theme.dart';
import '../core/utils/formatters.dart';
import '../models/monthly_summary_model.dart';
import 'stat_mini_card.dart';

class BalanceCard extends StatelessWidget {
  const BalanceCard({
    super.key,
    required this.summary,
    required this.currency,
    required this.onEditOpeningBalance,
    this.lowBalanceThresholdPercent = 20,
    this.showMiniCards = true,
  });

  final MonthlySummaryModel summary;
  final AppCurrency currency;
  final VoidCallback onEditOpeningBalance;
  final int lowBalanceThresholdPercent;
  final bool showMiniCards;

  @override
  Widget build(BuildContext context) {
    final available = summary.availableBalance;
    final isNegative = available < 0;
    final isLow = !isNegative &&
        summary.totalFunds > 0 &&
        summary.remainingRatio <= (lowBalanceThresholdPercent / 100);

    final List<Color> gradientColors;
    if (isNegative) {
      gradientColors = const [Color(0xFF881337), Color(0xFFE11D48)];
    } else if (isLow) {
      gradientColors = const [Color(0xFF9A3412), Color(0xFFEA580C)];
    } else {
      gradientColors = const [AppTheme.accentDeep, AppTheme.accent];
    }

    final statusText = isNegative
        ? 'تم تجاوز ميزانية الشهر'
        : isLow
            ? 'تنبيه: الرصيد المتبقي منخفض'
            : 'تم صرف ${AppFormatters.formatPercent(summary.spentRatio)} من إجمالي المتاح';

    return Column(
      children: [
        // Hero card: الرصيد المتبقي
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: gradientColors,
              begin: AlignmentDirectional.topStart,
              end: AlignmentDirectional.bottomEnd,
            ),
            borderRadius: BorderRadius.circular(26),
            boxShadow: [
              BoxShadow(
                color: gradientColors.last.withValues(alpha: 0.28),
                blurRadius: 24,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.account_balance_wallet_rounded,
                      color: Colors.white,
                      size: 19,
                    ),
                  ),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Text(
                      AppStrings.remainingBalance,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      currency.name,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: AlignmentDirectional.centerStart,
                child: Text(
                  AppFormatters.formatCurrency(available, currency),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 38,
                    fontWeight: FontWeight.w700,
                    height: 1.15,
                    letterSpacing: -0.5,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: LinearProgressIndicator(
                  value: summary.spentRatio,
                  minHeight: 7,
                  backgroundColor: Colors.black.withValues(alpha: 0.22),
                  valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Flexible(
                    child: Text(
                      statusText,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.92),
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  Text(
                    AppFormatters.formatPercent(summary.spentRatio),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        if (showMiniCards) ...[
          const SizedBox(height: 12),
          LayoutBuilder(
            builder: (context, constraints) {
              // Responsive: 3 columns on normal Android phones, wraps cleanly on very narrow screens.
              if (constraints.maxWidth < 300) {
                return Column(
                  children: [
                    StatMiniCard(
                      label: AppStrings.monthStartBalance,
                      value: AppFormatters.formatCurrency(
                        summary.openingBalance,
                        currency,
                      ),
                      icon: Icons.flag_rounded,
                      accentColor: AppTheme.accentSoft,
                      onTap: onEditOpeningBalance,
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: StatMiniCard(
                            label: AppStrings.additions,
                            value: AppFormatters.formatCurrency(
                              summary.totalIncome,
                              currency,
                            ),
                            icon: Icons.arrow_downward_rounded,
                            accentColor: AppTheme.additionColor,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: StatMiniCard(
                            label: AppStrings.totalExpenses,
                            value: AppFormatters.formatCurrency(
                              summary.totalExpenses,
                              currency,
                            ),
                            icon: Icons.arrow_upward_rounded,
                            accentColor: AppTheme.expenseColor,
                          ),
                        ),
                      ],
                    ),
                  ],
                );
              }

              return Row(
                children: [
                  Expanded(
                    child: StatMiniCard(
                      label: AppStrings.monthStartBalance,
                      value: AppFormatters.formatCurrency(
                        summary.openingBalance,
                        currency,
                      ),
                      icon: Icons.flag_rounded,
                      accentColor: AppTheme.accentSoft,
                      onTap: onEditOpeningBalance,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: StatMiniCard(
                      label: AppStrings.additions,
                      value: AppFormatters.formatCurrency(
                        summary.totalIncome,
                        currency,
                      ),
                      icon: Icons.arrow_downward_rounded,
                      accentColor: AppTheme.additionColor,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: StatMiniCard(
                      label: AppStrings.totalExpenses,
                      value: AppFormatters.formatCurrency(
                        summary.totalExpenses,
                        currency,
                      ),
                      icon: Icons.arrow_upward_rounded,
                      accentColor: AppTheme.expenseColor,
                    ),
                  ),
                ],
              );
            },
          ),
        ],
      ],
    );
  }
}
