import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/constants/app_strings.dart';
import '../core/theme/app_theme.dart';
import '../core/utils/formatters.dart';
import '../models/transaction_model.dart';
import '../providers/budget_provider.dart';
import '../providers/settings_provider.dart';
import '../widgets/balance_card.dart';
import '../widgets/edit_opening_balance_dialog.dart';
import '../widgets/empty_budget_view.dart';
import '../widgets/start_month_dialog.dart';
import '../widgets/state_views.dart';
import '../widgets/transaction_tile.dart';
import 'add_expense_screen.dart';
import 'month_details_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({
    super.key,
    required this.onOpenSettings,
    required this.onViewTransactionDetails,
    required this.onEditTransaction,
    required this.onDeleteTransaction,
  });

  final VoidCallback onOpenSettings;
  final void Function(TransactionModel transaction) onViewTransactionDetails;
  final void Function(TransactionModel transaction) onEditTransaction;
  final Future<void> Function(TransactionModel transaction) onDeleteTransaction;

  @override
  Widget build(BuildContext context) {
    final budgetProvider = context.watch<BudgetProvider>();
    final settings = context.watch<SettingsProvider>();
    final colorScheme = Theme.of(context).colorScheme;
    final activeMonth = budgetProvider.activeMonth;

    return Scaffold(
      body: SafeArea(
        child: budgetProvider.isLoading
            ? const LoadingStateView(message: 'جاري تحميل بيانات ميزانيتك...')
            : budgetProvider.errorMessage != null && activeMonth == null
                ? ErrorStateView(
                    message: budgetProvider.errorMessage!,
                    onRetry: () => budgetProvider.initialize(
                      currency: settings.currency,
                      scheduleNotifications: settings.notificationsEnabled &&
                          settings.monthEndAlertEnabled,
                    ),
                  )
                : Column(
                children: [
                  // Dashboard top bar: "مصروفك" + الشهر الحالي + زر الإعدادات
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                    child: Row(
                      children: [
                        Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [AppTheme.accentDeep, AppTheme.accent],
                              begin: AlignmentDirectional.topStart,
                              end: AlignmentDirectional.bottomEnd,
                            ),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: const Icon(
                            Icons.account_balance_wallet_rounded,
                            color: Colors.white,
                            size: 22,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                AppStrings.appName,
                                style: Theme.of(context)
                                    .textTheme
                                    .titleLarge
                                    ?.copyWith(
                                      fontWeight: FontWeight.w700,
                                      height: 1.1,
                                    ),
                              ),
                              InkWell(
                                borderRadius: BorderRadius.circular(8),
                                onTap: () {
                                  StartMonthDialog.show(
                                    context,
                                    initialYear: budgetProvider.selectedYear,
                                    initialMonth: budgetProvider.selectedMonth,
                                  );
                                },
                                child: Padding(
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 2),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        AppFormatters.formatMonthYear(
                                          budgetProvider.selectedYear,
                                          budgetProvider.selectedMonth,
                                        ),
                                        style: const TextStyle(
                                          color: AppTheme.accentSoft,
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      const SizedBox(width: 2),
                                      const Icon(
                                        Icons.keyboard_arrow_down_rounded,
                                        size: 16,
                                        color: AppTheme.accentSoft,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton.filledTonal(
                          tooltip: AppStrings.navSettings,
                          style: IconButton.styleFrom(
                            backgroundColor: colorScheme.surface,
                            side: BorderSide(color: colorScheme.outlineVariant),
                          ),
                          onPressed: onOpenSettings,
                          icon: const Icon(Icons.settings_outlined),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: activeMonth == null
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
                        : AnimatedSwitcher(
                            duration: const Duration(milliseconds: 220),
                            child: ListView(
                              key: ValueKey(activeMonth.id),
                              padding:
                                  const EdgeInsets.fromLTRB(16, 8, 16, 100),
                              children: [
                                BalanceCard(
                                  summary: budgetProvider.summary,
                                  currency: settings.currency,
                                  lowBalanceThresholdPercent:
                                      settings.lowBalanceThresholdPercent,
                                  onEditOpeningBalance: () {
                                    EditOpeningBalanceDialog.show(
                                      context,
                                      currentBalance:
                                          activeMonth.openingBalance,
                                    );
                                  },
                                ),
                                const SizedBox(height: 22),
                                Row(
                                  children: [
                                    Expanded(
                                      child: Row(
                                        children: [
                                          Flexible(
                                            child: Text(
                                              AppStrings.monthTransactionsTitle,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: Theme.of(context)
                                                  .textTheme
                                                  .titleMedium
                                                  ?.copyWith(
                                                    fontWeight: FontWeight.w700,
                                                  ),
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          if (budgetProvider
                                              .transactions.isNotEmpty)
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                horizontal: 8,
                                                vertical: 2,
                                              ),
                                              decoration: BoxDecoration(
                                                color: colorScheme.surface,
                                                borderRadius:
                                                    BorderRadius.circular(12),
                                                border: Border.all(
                                                  color: colorScheme
                                                      .outlineVariant,
                                                ),
                                              ),
                                              child: Text(
                                                '${budgetProvider.transactions.length}',
                                                style: TextStyle(
                                                  fontSize: 11,
                                                  fontWeight: FontWeight.w700,
                                                  color: colorScheme
                                                      .onSurfaceVariant,
                                                ),
                                              ),
                                            ),
                                        ],
                                      ),
                                    ),
                                    if (budgetProvider.transactions.isNotEmpty)
                                      TextButton(
                                        onPressed: () {
                                          MonthDetailsScreen.open(
                                            context,
                                            month: activeMonth,
                                          );
                                        },
                                        child: const Text(AppStrings.viewAll),
                                      ),
                                  ],
                                ),
                                const SizedBox(height: 10),
                                if (budgetProvider.recentTransactions.isEmpty)
                                  EmptyStateCard(
                                    icon: Icons.receipt_long_outlined,
                                    title: 'لا توجد مصروفات حتى الآن',
                                    subtitle: 'ابدأ بتسجيل أول مصروف لك.',
                                    actionLabel: AppStrings.addExpense,
                                    onAction: () =>
                                        AddExpenseScreen.open(context),
                                  )
                                else
                                  ...budgetProvider.recentTransactions.map(
                                    (tx) => Padding(
                                      padding:
                                          const EdgeInsets.only(bottom: 10),
                                      child: TransactionTile(
                                        transaction: tx,
                                        currency: settings.currency,
                                        onTap: () =>
                                            onViewTransactionDetails(tx),
                                        onEdit: () => onEditTransaction(tx),
                                        onDelete: () => onDeleteTransaction(tx),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                  ),
                ],
              ),
      ),
    );
  }
}
