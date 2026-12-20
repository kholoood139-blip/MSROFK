import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/constants/app_strings.dart';
import '../core/theme/app_theme.dart';
import '../core/utils/app_snackbar.dart';
import '../core/utils/formatters.dart';
import '../models/monthly_budget_model.dart';
import '../models/monthly_summary_model.dart';
import '../models/transaction_model.dart';
import '../providers/budget_provider.dart';
import '../providers/settings_provider.dart';
import '../widgets/balance_card.dart';
import '../widgets/confirm_delete_dialog.dart';
import '../widgets/edit_opening_balance_dialog.dart';
import '../widgets/stat_mini_card.dart';
import '../widgets/state_views.dart';
import '../widgets/transaction_details_sheet.dart';
import '../widgets/transaction_tile.dart';
import 'add_expense_screen.dart';
import 'add_income_screen.dart';

class MonthDetailsScreen extends StatefulWidget {
  const MonthDetailsScreen({
    super.key,
    required this.month,
  });

  final MonthlyBudgetModel month;

  static Future<void> open(
    BuildContext context, {
    required MonthlyBudgetModel month,
  }) {
    return Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => MonthDetailsScreen(month: month),
      ),
    );
  }

  @override
  State<MonthDetailsScreen> createState() => _MonthDetailsScreenState();
}

class _MonthDetailsScreenState extends State<MonthDetailsScreen> {
  MonthlySummaryModel? _summary;
  List<TransactionModel> _transactions = [];
  bool _isLoading = true;
  TransactionFilter _filter = TransactionFilter.all;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final monthId = widget.month.id;
    if (monthId == null) return;
    setState(() => _isLoading = true);

    final provider = context.read<BudgetProvider>();
    final summary = await provider.getMonthSummary(monthId);
    final txs = await provider.getMonthTransactions(monthId);
    if (!mounted) return;
    setState(() {
      _summary = summary;
      _transactions = txs;
      _isLoading = false;
    });
  }

  List<TransactionModel> get _filteredTransactions {
    return switch (_filter) {
      TransactionFilter.all => _transactions,
      TransactionFilter.expense =>
        _transactions.where((t) => t.isExpense).toList(),
      TransactionFilter.income =>
        _transactions.where((t) => t.isIncome).toList(),
    };
  }

  Future<void> _editTransaction(TransactionModel tx) async {
    final bool? changed;
    if (tx.isIncome) {
      changed = await AddIncomeScreen.open(context, existingTransaction: tx);
    } else {
      changed = await AddExpenseScreen.open(context, existingTransaction: tx);
    }
    if (changed == true && mounted) {
      await _loadData();
    }
  }

  Future<void> _deleteTransaction(TransactionModel tx) async {
    if (tx.id == null) return;
    final confirmed = await ConfirmDeleteDialog.show(context);
    if (!confirmed || !mounted) return;
    final deleted =
        await context.read<BudgetProvider>().deleteTransaction(tx.id!);
    if (deleted && mounted) {
      await _loadData();
      if (!mounted) return;
      AppSnackBar.showSuccess(
        context,
        'تم حذف العملية بنجاح وتحديث الرصيد المتبقي',
      );
    } else if (!deleted && mounted) {
      AppSnackBar.showError(
        context,
        context.read<BudgetProvider>().errorMessage ?? 'تعذر حذف العملية',
      );
    }
  }

  Future<void> _deleteThisMonth() async {
    final monthId = widget.month.id;
    if (monthId == null) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: AppTheme.expenseColor),
            SizedBox(width: 8),
            Expanded(child: Text(AppStrings.deleteThisMonthData)),
          ],
        ),
        content: const Text(AppStrings.deleteMonthConfirmMessage),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text(AppStrings.cancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppTheme.expenseColor,
            ),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text(AppStrings.delete),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;
    final deleted = await context.read<BudgetProvider>().deleteMonth(monthId);
    if (!mounted) return;

    if (deleted) {
      AppSnackBar.showSuccess(context, 'تم حذف بيانات هذا الشهر بنجاح');
      Navigator.of(context).pop();
    } else {
      AppSnackBar.showError(
        context,
        context.read<BudgetProvider>().errorMessage ?? 'تعذر حذف بيانات الشهر',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final budgetProvider = context.watch<BudgetProvider>();
    final settings = context.watch<SettingsProvider>();
    final currency = settings.currency;
    final colorScheme = Theme.of(context).colorScheme;
    final isActive = budgetProvider.activeMonth?.id == widget.month.id;
    final summary = _summary ?? MonthlySummaryModel.empty;
    final expenseCount = _transactions.where((t) => t.isExpense).length;
    final incomeCount = _transactions.where((t) => t.isIncome).length;
    final items = _filteredTransactions;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          AppFormatters.formatMonthYear(widget.month.year, widget.month.month),
        ),
        actions: [
          if (!isActive)
            TextButton(
              onPressed: () async {
                await budgetProvider.selectMonth(
                  widget.month.year,
                  widget.month.month,
                );
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('تم تعيين هذا الشهر كالشهر النشط'),
                  ),
                );
              },
              child: const Text('تفعيل'),
            ),
          IconButton(
            tooltip: AppStrings.deleteThisMonthData,
            onPressed: _deleteThisMonth,
            icon: const Icon(
              Icons.delete_outline_rounded,
              color: AppTheme.expenseColor,
            ),
          ),
        ],
      ),
      body: _isLoading
          ? const LoadingStateView(message: 'جاري تحميل تفاصيل الشهر...')
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 36),
              children: [
                if (widget.month.isClosed) ...[
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    margin: const EdgeInsets.only(bottom: 12),
                    decoration: BoxDecoration(
                      color: colorScheme.surface,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: colorScheme.outlineVariant),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.lock_clock_rounded,
                          size: 18,
                          color: AppTheme.accentSoft,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'دورة شهر منتهية — محفوظة في سجل الأشهر السابقة',
                            style: TextStyle(
                              fontSize: 12,
                              color: colorScheme.onSurfaceVariant,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                BalanceCard(
                  summary: summary,
                  currency: currency,
                  lowBalanceThresholdPercent:
                      settings.lowBalanceThresholdPercent,
                  onEditOpeningBalance: () async {
                    final changed = await EditOpeningBalanceDialog.show(
                      context,
                      currentBalance: summary.openingBalance,
                    );
                    if (changed == true && mounted) {
                      await _loadData();
                    }
                  },
                ),
                const SizedBox(height: 14),

                // Stats snapshot: أين ذهب المال + عدد العمليات
                Row(
                  children: [
                    Expanded(
                      child: StatMiniCard(
                        label: 'عدد عمليات المصروف',
                        value: '$expenseCount',
                        icon: Icons.arrow_upward_rounded,
                        accentColor: AppTheme.expenseColor,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: StatMiniCard(
                        label: 'عدد الإضافات',
                        value: '$incomeCount',
                        icon: Icons.arrow_downward_rounded,
                        accentColor: AppTheme.additionColor,
                      ),
                    ),
                  ],
                ),
                if (summary.categoryTotals.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'أين ذهب المال؟',
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 14),
                          SizedBox(
                            height: 180,
                            child: PieChart(
                              PieChartData(
                                sectionsSpace: 2,
                                centerSpaceRadius: 42,
                                sections: summary.categoryTotals
                                    .map(
                                      (item) => PieChartSectionData(
                                        color: item.category.color,
                                        value: item.total,
                                        radius: 44,
                                        title: item.percentage >= 0.1
                                            ? AppFormatters.formatPercent(
                                                item.percentage,
                                              )
                                            : '',
                                        titleStyle: const TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700,
                                          color: Colors.white,
                                        ),
                                      ),
                                    )
                                    .toList(),
                              ),
                            ),
                          ),
                          const SizedBox(height: 14),
                          ...summary.categoryTotals.map(
                            (item) => Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: Row(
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
                                  Expanded(
                                    child: Text(
                                      '${item.category.name} (${item.count})',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w600,
                                        fontSize: 13,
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
                                  Text(
                                    AppFormatters.formatPercent(
                                      item.percentage,
                                    ),
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      color: colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 18),
                Text(
                  'جميع عمليات الشهر',
                  style: Theme.of(context)
                      .textTheme
                      .titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 10),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      ChoiceChip(
                        label: const Text(AppStrings.filterAll),
                        selected: _filter == TransactionFilter.all,
                        onSelected: (_) =>
                            setState(() => _filter = TransactionFilter.all),
                      ),
                      const SizedBox(width: 8),
                      ChoiceChip(
                        label: const Text(AppStrings.filterExpenses),
                        selected: _filter == TransactionFilter.expense,
                        onSelected: (_) =>
                            setState(() => _filter = TransactionFilter.expense),
                      ),
                      const SizedBox(width: 8),
                      ChoiceChip(
                        label: const Text(AppStrings.filterIncome),
                        selected: _filter == TransactionFilter.income,
                        onSelected: (_) =>
                            setState(() => _filter = TransactionFilter.income),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                if (items.isEmpty)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(28),
                      child: Center(
                        child: Text(
                          AppStrings.noTransactionsYet,
                          style: TextStyle(color: colorScheme.onSurfaceVariant),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                  )
                else
                  ...items.map(
                    (tx) => Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: TransactionTile(
                        transaction: tx,
                        currency: currency,
                        onTap: () {
                          TransactionDetailsSheet.show(
                            context,
                            transaction: tx,
                            currency: currency,
                            onEdit: () => _editTransaction(tx),
                            onDelete: () => _deleteTransaction(tx),
                          );
                        },
                        onEdit: () => _editTransaction(tx),
                        onDelete: () => _deleteTransaction(tx),
                      ),
                    ),
                  ),
                const SizedBox(height: 20),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppTheme.expenseColor,
                    side: BorderSide(
                      color: AppTheme.expenseColor.withValues(alpha: 0.6),
                    ),
                  ),
                  onPressed: _deleteThisMonth,
                  icon: const Icon(Icons.delete_outline_rounded),
                  label: const Text(AppStrings.deleteThisMonthData),
                ),
              ],
            ),
    );
  }
}
