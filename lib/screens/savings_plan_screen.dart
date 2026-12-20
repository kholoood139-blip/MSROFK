import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/constants/app_strings.dart';
import '../core/theme/app_theme.dart';
import '../core/utils/app_snackbar.dart';
import '../core/utils/formatters.dart';
import '../models/savings_plan_model.dart';
import '../providers/budget_provider.dart';
import '../providers/settings_provider.dart';
import '../widgets/empty_budget_view.dart';
import '../widgets/start_month_dialog.dart';
import '../widgets/stat_mini_card.dart';
import '../widgets/state_views.dart';

class SavingsPlanScreen extends StatelessWidget {
  const SavingsPlanScreen({super.key});

  Future<void> _showSetGoalDialog(
    BuildContext context, {
    required double currentTarget,
    required double suggestedTarget,
  }) async {
    final currency = context.read<SettingsProvider>().currency;
    final formKey = GlobalKey<FormState>();
    final controller = TextEditingController(
      text: currentTarget > 0
          ? (currentTarget == currentTarget.truncateToDouble()
              ? currentTarget.toStringAsFixed(0)
              : currentTarget.toString())
          : '',
    );

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text(AppStrings.savingsMonthlyGoal),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                controller: controller,
                autofocus: true,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(
                  labelText: 'هدف الادخار (${currency.symbol})',
                  hintText: 'مثال: 10000',
                  prefixIcon: const Icon(Icons.savings_outlined),
                ),
                validator: (value) {
                  final raw = value?.trim() ?? '';
                  if (raw.isEmpty) return 'يرجى إدخال قيمة الهدف';
                  final parsed = AppFormatters.parseAmount(raw);
                  if (parsed == null || parsed.isNaN || parsed.isInfinite) {
                    return 'يرجى إدخال رقم صحيح';
                  }
                  if (parsed < 0) return 'لا يمكن إدخال قيمة سالبة';
                  return null;
                },
              ),
              if (suggestedTarget > 0) ...[
                const SizedBox(height: 10),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: ActionChip(
                    avatar: const Icon(Icons.auto_awesome_outlined, size: 16),
                    label: Text(
                      'اقتراح: ${AppFormatters.formatCurrency(suggestedTarget, currency)}',
                      style: const TextStyle(fontSize: 11.5),
                    ),
                    onPressed: () {
                      controller.text =
                          suggestedTarget == suggestedTarget.truncateToDouble()
                              ? suggestedTarget.toStringAsFixed(0)
                              : suggestedTarget.toString();
                    },
                  ),
                ),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text(AppStrings.cancel),
          ),
          FilledButton(
            onPressed: () {
              if (!formKey.currentState!.validate()) return;
              Navigator.of(context).pop(true);
            },
            child: const Text(AppStrings.save),
          ),
        ],
      ),
    );

    final rawText = controller.text;
    controller.dispose();
    if (confirmed != true || !context.mounted) return;

    final parsed = AppFormatters.parseAmount(rawText);
    if (parsed == null || parsed < 0) return;

    final saved = await context.read<BudgetProvider>().setSavingsGoal(
          targetAmount: parsed,
          isSuggested: false,
        );
    if (!context.mounted) return;
    if (saved) {
      AppSnackBar.showSuccess(context, 'تم حفظ هدف الادخار بنجاح');
    } else {
      AppSnackBar.showError(
        context,
        context.read<BudgetProvider>().errorMessage ?? 'تعذر حفظ هدف الادخار',
      );
    }
  }

  Future<void> _showAddSavingsSheet(BuildContext context) async {
    await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => const _AddSavingsEntrySheet(),
    );
  }

  Future<void> _deleteEntry(
    BuildContext context,
    SavingsEntryModel entry,
  ) async {
    if (entry.id == null) return;
    final msg = entry.deductedFromBalance
        ? 'سيتم حذف عملية الادخار وإرجاع المبلغ إلى الرصيد المتبقي (حذف العملية المرتبطة).'
        : 'هل أنت متأكد من حذف هذا السجل من خطة الادخار؟';

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('حذف مبلغ مدخر'),
        content: Text(msg),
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

    if (confirmed != true || !context.mounted) return;
    final deleted =
        await context.read<BudgetProvider>().deleteSavingsEntry(entry.id!);
    if (!context.mounted) return;
    if (deleted) {
      AppSnackBar.showSuccess(context, 'تم حذف عملية الادخار بنجاح');
    } else {
      AppSnackBar.showError(
        context,
        context.read<BudgetProvider>().errorMessage ?? 'تعذر حذف عملية الادخار',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final budgetProvider = context.watch<BudgetProvider>();
    final currency = context.watch<SettingsProvider>().currency;
    final savings = budgetProvider.savingsSummary;
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(AppStrings.savingsPlanTitle),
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
        actions: [
          if (budgetProvider.activeMonth != null)
            IconButton(
              tooltip: 'تعديل هدف الادخار',
              onPressed: () => _showSetGoalDialog(
                context,
                currentTarget: savings.targetAmount,
                suggestedTarget: savings.suggestedTarget,
              ),
              icon: const Icon(Icons.flag_outlined),
            ),
        ],
      ),
      body: budgetProvider.isLoading
          ? const LoadingStateView(message: 'جاري تحميل خطة الادخار...')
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
                      initialYear: budgetProvider.currentYear,
                      initialMonth: budgetProvider.currentMonth,
                    );
                  },
                )
              : ListView(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                  children: [
                    // Spending alert when expenses exceed average / safe limit
                    if (savings.isSpendingAboveAverage) ...[
                      Container(
                        padding: const EdgeInsets.all(14),
                        margin: const EdgeInsets.only(bottom: 12),
                        decoration: BoxDecoration(
                          color: AppTheme.warningColor.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color:
                                AppTheme.warningColor.withValues(alpha: 0.45),
                          ),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.warning_amber_rounded,
                              color: AppTheme.warningColor,
                              size: 24,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                AppStrings.savingsSpendingAboveAverageAlert,
                                style: TextStyle(
                                  color: colorScheme.onSurface,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],

                    // Hero savings goal card
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFF0E2A22), Color(0xFF14533C)],
                          begin: AlignmentDirectional.topStart,
                          end: AlignmentDirectional.bottomEnd,
                        ),
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(
                          color: AppTheme.additionColor.withValues(alpha: 0.35),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(9),
                                decoration: BoxDecoration(
                                  color: AppTheme.additionColor
                                      .withValues(alpha: 0.22),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: const Icon(
                                  Icons.savings_rounded,
                                  color: AppTheme.additionColor,
                                  size: 22,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  savings.targetAmount > 0
                                      ? 'هدفك هذا الشهر: ${AppFormatters.formatCurrency(savings.targetAmount, currency)}'
                                      : 'لم تحدد هدف ادخار لهذا الشهر بعد',
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          Text(
                            AppStrings.savingsSavedSoFar,
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.78),
                              fontSize: 12,
                            ),
                          ),
                          const SizedBox(height: 2),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: AlignmentDirectional.centerStart,
                            child: Text(
                              AppFormatters.formatCurrency(
                                savings.savedAmount,
                                currency,
                              ),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 32,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          const SizedBox(height: 14),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: LinearProgressIndicator(
                              value: savings.goalProgress,
                              minHeight: 9,
                              backgroundColor:
                                  Colors.black.withValues(alpha: 0.28),
                              valueColor: const AlwaysStoppedAnimation<Color>(
                                AppTheme.additionColor,
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Flexible(
                                child: Text(
                                  savings.targetAmount > 0
                                      ? (savings.isGoalReached
                                          ? 'أحسنت! حققت هدف الادخار'
                                          : 'المتبقي للهدف: ${AppFormatters.formatCurrency(savings.remainingToGoal, currency)}')
                                      : 'حدد هدفًا لتتبع نسبة الإنجاز',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.88),
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                              Text(
                                AppFormatters.formatPercent(
                                  savings.rawGoalRatio,
                                ),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          Row(
                            children: [
                              Expanded(
                                child: FilledButton.icon(
                                  style: FilledButton.styleFrom(
                                    backgroundColor: AppTheme.additionColor,
                                    foregroundColor: Colors.white,
                                  ),
                                  onPressed: () =>
                                      _showAddSavingsSheet(context),
                                  icon: const Icon(Icons.add_rounded, size: 19),
                                  label: const Text('تسجيل ادخار'),
                                ),
                              ),
                              const SizedBox(width: 10),
                              OutlinedButton.icon(
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: Colors.white,
                                  side: BorderSide(
                                    color: Colors.white.withValues(alpha: 0.35),
                                  ),
                                ),
                                onPressed: () => _showSetGoalDialog(
                                  context,
                                  currentTarget: savings.targetAmount,
                                  suggestedTarget: savings.suggestedTarget,
                                ),
                                icon: const Icon(Icons.edit_outlined, size: 18),
                                label: const Text('الهدف'),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),

                    // Suggested goal card when user hasn't set a manual goal
                    if (!savings.hasManualGoal &&
                        savings.suggestedTarget > 0) ...[
                      const SizedBox(height: 12),
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Row(
                            children: [
                              Container(
                                width: 42,
                                height: 42,
                                decoration: BoxDecoration(
                                  color:
                                      AppTheme.accent.withValues(alpha: 0.16),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: const Icon(
                                  Icons.auto_awesome_outlined,
                                  color: AppTheme.accentSoft,
                                  size: 22,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      'هدف مقترح بناءً على بيانات الشهر',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w700,
                                        fontSize: 13,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      AppFormatters.formatCurrency(
                                        savings.suggestedTarget,
                                        currency,
                                      ),
                                      style: const TextStyle(
                                        color: AppTheme.accentSoft,
                                        fontWeight: FontWeight.w700,
                                        fontSize: 14,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              FilledButton(
                                style: FilledButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 10,
                                  ),
                                ),
                                onPressed: () {
                                  context.read<BudgetProvider>().setSavingsGoal(
                                        targetAmount: savings.suggestedTarget,
                                        isSuggested: true,
                                      );
                                },
                                child: const Text('اعتماد'),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],

                    const SizedBox(height: 14),
                    // Clear 4-metric overview (separate from balance)
                    Row(
                      children: [
                        Expanded(
                          child: StatMiniCard(
                            label: AppStrings.savingsMonthlyIncome,
                            value: AppFormatters.formatCurrency(
                              savings.monthlyIncome,
                              currency,
                            ),
                            icon: Icons.account_balance_wallet_outlined,
                            accentColor: AppTheme.additionColor,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: StatMiniCard(
                            label: 'المصروفات',
                            value: AppFormatters.formatCurrency(
                              savings.totalExpenses,
                              currency,
                            ),
                            icon: Icons.arrow_upward_rounded,
                            accentColor: AppTheme.expenseColor,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: StatMiniCard(
                            label: AppStrings.remainingBalance,
                            value: AppFormatters.formatCurrency(
                              savings.remainingBalance,
                              currency,
                            ),
                            subtitle: 'منفصل عن المدخر',
                            icon: Icons.account_balance_outlined,
                            accentColor: AppTheme.accentSoft,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: StatMiniCard(
                            label: AppStrings.savingsRate,
                            value: AppFormatters.formatPercent(
                              savings.savingsRateOfIncome,
                            ),
                            subtitle: 'من الدخل الشهري',
                            icon: Icons.percent_rounded,
                            accentColor: AppTheme.additionColor,
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 20),
                    Text(
                      'سجل عمليات الادخار',
                      style: Theme.of(context)
                          .textTheme
                          .titleMedium
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 10),
                    if (savings.entries.isEmpty)
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            children: [
                              Icon(
                                Icons.savings_outlined,
                                size: 40,
                                color: colorScheme.onSurfaceVariant
                                    .withValues(alpha: 0.55),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'لا توجد مبالغ مدخرة مسجلة في هذا الشهر بعد',
                                style: TextStyle(
                                  color: colorScheme.onSurfaceVariant,
                                ),
                                textAlign: TextAlign.center,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'لا يُخصم أي مبلغ من الرصيد المتبقي تلقائيًا إلا إذا اخترت تسجيله كعملية فعلية.',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  color: colorScheme.onSurfaceVariant
                                      .withValues(alpha: 0.78),
                                ),
                                textAlign: TextAlign.center,
                              ),
                            ],
                          ),
                        ),
                      )
                    else
                      ...savings.entries.map(
                        (entry) => Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: Card(
                            child: ListTile(
                              leading: Container(
                                width: 42,
                                height: 42,
                                decoration: BoxDecoration(
                                  color: AppTheme.additionColor
                                      .withValues(alpha: 0.16),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: const Icon(
                                  Icons.savings_rounded,
                                  color: AppTheme.additionColor,
                                ),
                              ),
                              title: Text(
                                entry.note ?? 'إيداع ادخار',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              subtitle: Text(
                                '${AppFormatters.formatDate(entry.date)} • ${entry.deductedFromBalance ? 'مخصوم كعملية فعلية' : 'مسجل بشكل مستقل'}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 11.5),
                              ),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    AppFormatters.formatCurrency(
                                      entry.amount,
                                      currency,
                                    ),
                                    style: const TextStyle(
                                      color: AppTheme.additionColor,
                                      fontWeight: FontWeight.w700,
                                      fontSize: 13.5,
                                    ),
                                  ),
                                  IconButton(
                                    tooltip: AppStrings.delete,
                                    icon: const Icon(
                                      Icons.delete_outline_rounded,
                                      size: 19,
                                      color: AppTheme.expenseColor,
                                    ),
                                    onPressed: () =>
                                        _deleteEntry(context, entry),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
    );
  }
}

class _AddSavingsEntrySheet extends StatefulWidget {
  const _AddSavingsEntrySheet();

  @override
  State<_AddSavingsEntrySheet> createState() => _AddSavingsEntrySheetState();
}

class _AddSavingsEntrySheetState extends State<_AddSavingsEntrySheet> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _noteController = TextEditingController();
  DateTime _selectedDate = DateTime.now();
  bool _deductFromBalance = false;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final provider = context.read<BudgetProvider>();
    final now = DateTime.now();
    if (provider.selectedYear != now.year ||
        provider.selectedMonth != now.month) {
      _selectedDate =
          DateTime(provider.selectedYear, provider.selectedMonth, 1);
    }
  }

  @override
  void dispose() {
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final amount = AppFormatters.parseAmount(_amountController.text);
    if (amount == null || amount <= 0) return;

    final budgetProvider = context.read<BudgetProvider>();
    final settings = context.read<SettingsProvider>();
    final canNotify = settings.canSendSavingsGoalAlert(
      budgetProvider.selectedYear,
      budgetProvider.selectedMonth,
    );

    setState(() => _isSaving = true);
    final success = await budgetProvider.addSavingsEntry(
      amount: amount,
      note: _noteController.text.trim(),
      date: _selectedDate,
      deductFromBalance: _deductFromBalance,
      checkGoalReachedAlert: canNotify,
      onGoalReachedAlertSent: settings.markSavingsGoalAlertSent,
    );
    if (!mounted) return;
    setState(() => _isSaving = false);

    if (success) {
      AppSnackBar.showSuccess(context, 'تم تسجيل مبلغ الادخار بنجاح');
      Navigator.of(context).pop(true);
    } else {
      AppSnackBar.showError(
        context,
        budgetProvider.errorMessage ?? 'تعذر تسجيل مبلغ الادخار',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final currency = context.watch<SettingsProvider>().currency;
    final colorScheme = Theme.of(context).colorScheme;

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'تسجيل مبلغ مدخر',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _amountController,
                autofocus: true,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.additionColor,
                ),
                decoration: InputDecoration(
                  labelText: 'المبلغ (${currency.symbol})',
                  hintText: '0',
                  prefixIcon: const Icon(
                    Icons.savings_rounded,
                    color: AppTheme.additionColor,
                  ),
                ),
                validator: (value) {
                  final raw = value?.trim() ?? '';
                  if (raw.isEmpty) return 'يرجى إدخال المبلغ';
                  final parsed = AppFormatters.parseAmount(raw);
                  if (parsed == null || parsed <= 0) {
                    return 'المبلغ يجب أن يكون أكبر من صفر';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _noteController,
                decoration: const InputDecoration(
                  labelText: 'ملاحظة (اختياري)',
                  hintText: 'مثال: تحويل لصندوق الطوارئ',
                  prefixIcon: Icon(Icons.note_outlined),
                ),
              ),
              const SizedBox(height: 12),
              Container(
                decoration: BoxDecoration(
                  color: colorScheme.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: colorScheme.outlineVariant),
                ),
                child: SwitchListTile(
                  title: const Text(
                    'خصم من الرصيد المتبقي كعملية فعلية',
                    style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
                  ),
                  subtitle: const Text(
                    'عند إيقافه، يُسجّل الادخار بشكل مستقل دون المساس بالرصيد المتبقي.',
                    style: TextStyle(fontSize: 11.5),
                  ),
                  value: _deductFromBalance,
                  onChanged: (value) =>
                      setState(() => _deductFromBalance = value),
                ),
              ),
              const SizedBox(height: 18),
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: AppTheme.additionColor,
                ),
                onPressed: _isSaving ? null : _submit,
                icon: _isSaving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.check_rounded),
                label: const Text(AppStrings.save),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
