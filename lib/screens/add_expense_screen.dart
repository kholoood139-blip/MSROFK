import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/constants/app_strings.dart';
import '../core/theme/app_theme.dart';
import '../core/utils/app_snackbar.dart';
import '../core/utils/formatters.dart';
import '../models/category_model.dart';
import '../models/transaction_model.dart';
import '../providers/budget_provider.dart';
import '../providers/settings_provider.dart';

class AddExpenseScreen extends StatefulWidget {
  const AddExpenseScreen({
    super.key,
    this.existingTransaction,
  });

  final TransactionModel? existingTransaction;

  static Future<bool?> open(
    BuildContext context, {
    TransactionModel? existingTransaction,
  }) {
    return Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) =>
            AddExpenseScreen(existingTransaction: existingTransaction),
      ),
    );
  }

  @override
  State<AddExpenseScreen> createState() => _AddExpenseScreenState();
}

class _AddExpenseScreenState extends State<AddExpenseScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _amountController;
  late final TextEditingController _descriptionController;

  String? _selectedCategory;
  DateTime? _selectedDate;
  String? _categoryError;
  String? _dateError;
  bool _isSaving = false;

  bool get _isEditing => widget.existingTransaction != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.existingTransaction;
    _amountController = TextEditingController(
      text: existing == null
          ? ''
          : (existing.amount == existing.amount.truncateToDouble()
              ? existing.amount.toStringAsFixed(0)
              : existing.amount.toString()),
    );
    _descriptionController =
        TextEditingController(text: existing?.description ?? '');
    _selectedCategory = existing?.category;
    _selectedDate = existing?.date ?? _defaultDateForActiveMonth();

    final categories =
        context.read<BudgetProvider>().categoriesFor(TransactionType.expense);
    if ((_selectedCategory == null || _selectedCategory!.isEmpty) &&
        categories.isNotEmpty) {
      _selectedCategory = categories.first.name;
    }
  }

  DateTime _defaultDateForActiveMonth() {
    final provider = context.read<BudgetProvider>();
    final now = DateTime.now();
    if (provider.selectedYear == now.year &&
        provider.selectedMonth == now.month) {
      return now;
    }
    final lastDay =
        DateTime(provider.selectedYear, provider.selectedMonth + 1, 0).day;
    return DateTime(
      provider.selectedYear,
      provider.selectedMonth,
      now.day.clamp(1, lastDay),
    );
  }

  @override
  void dispose() {
    _amountController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final provider = context.read<BudgetProvider>();
    final firstDate = DateTime(provider.selectedYear, provider.selectedMonth, 1);
    final lastDate =
        DateTime(provider.selectedYear, provider.selectedMonth + 1, 0);
    final base = _selectedDate ?? _defaultDateForActiveMonth();
    final initial = base.isBefore(firstDate)
        ? firstDate
        : (base.isAfter(lastDate) ? lastDate : base);

    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: firstDate,
      lastDate: lastDate,
      locale: const Locale('ar'),
    );
    if (picked != null && mounted) {
      setState(() {
        _selectedDate = picked;
        _dateError = null;
      });
    }
  }

  Future<void> _submit() async {
    final isFormValid = _formKey.currentState!.validate();
    final category = _selectedCategory?.trim() ?? '';
    final date = _selectedDate;

    setState(() {
      _categoryError = category.isEmpty ? 'التصنيف مطلوب للمصروف' : null;
      _dateError = date == null ? 'التاريخ مطلوب' : null;
    });

    if (!isFormValid || _categoryError != null || _dateError != null) {
      return;
    }

    final amount = AppFormatters.parseAmount(_amountController.text);
    if (amount == null || amount.isNaN || amount.isInfinite || amount <= 0) {
      return;
    }

    final budgetProvider = context.read<BudgetProvider>();
    final settings = context.read<SettingsProvider>();

    setState(() => _isSaving = true);

    final canNotify = settings.canSendHighSpendingAlert(
      budgetProvider.selectedYear,
      budgetProvider.selectedMonth,
    );

    bool success;
    if (_isEditing) {
      final updated = widget.existingTransaction!.copyWith(
        type: TransactionType.expense,
        amount: amount,
        category: category,
        description: _descriptionController.text.trim(),
        date: date,
      );
      success = await budgetProvider.updateTransaction(
        transaction: updated,
        checkLowBalanceAlert: canNotify,
        lowBalanceThresholdPercent: settings.lowBalanceThresholdPercent,
        currency: settings.currency,
        onHighSpendingAlertSent: settings.markHighSpendingAlertSent,
      );
    } else {
      success = await budgetProvider.addTransaction(
        type: TransactionType.expense,
        amount: amount,
        category: category,
        description: _descriptionController.text.trim(),
        date: date!,
        checkLowBalanceAlert: canNotify,
        lowBalanceThresholdPercent: settings.lowBalanceThresholdPercent,
        currency: settings.currency,
        onHighSpendingAlertSent: settings.markHighSpendingAlertSent,
      );
    }

    if (!mounted) return;
    setState(() => _isSaving = false);

    if (success) {
      AppSnackBar.showSuccess(
        context,
        _isEditing ? 'تم تعديل المصروف بنجاح' : 'تمت إضافة المصروف بنجاح',
      );
      Navigator.of(context).pop(true);
    } else {
      AppSnackBar.showError(
        context,
        budgetProvider.errorMessage ?? 'تعذر حفظ المصروف',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final budgetProvider = context.watch<BudgetProvider>();
    final currency = context.watch<SettingsProvider>().currency;
    final categories = budgetProvider.categoriesFor(TransactionType.expense);
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          _isEditing ? AppStrings.editExpense : AppStrings.addExpense,
        ),
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 28),
            children: [
              // Amount hero input card
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(
                            Icons.arrow_upward_rounded,
                            size: 18,
                            color: AppTheme.expenseColor,
                          ),
                          SizedBox(width: 6),
                          Text(
                            'المبلغ',
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      TextFormField(
                        controller: _amountController,
                        autofocus: !_isEditing,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        style: const TextStyle(
                          fontSize: 30,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.expenseColor,
                        ),
                        decoration: InputDecoration(
                          hintText: '0',
                          suffixText: currency.symbol,
                          suffixStyle: TextStyle(
                            color: colorScheme.onSurfaceVariant,
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        validator: (value) {
                          final raw = value?.trim() ?? '';
                          if (raw.isEmpty) {
                            return 'يرجى إدخال المبلغ';
                          }
                          final parsed = AppFormatters.parseAmount(raw);
                          if (parsed == null ||
                              parsed.isNaN ||
                              parsed.isInfinite) {
                            return 'يرجى إدخال رقم صحيح';
                          }
                          if (parsed <= 0) {
                            return 'المبلغ يجب أن يكون أكبر من صفر';
                          }
                          return null;
                        },
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Category selector
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Text(
                            'التصنيف *',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 14,
                            ),
                          ),
                          if (_categoryError != null) ...[
                            const SizedBox(width: 8),
                            Text(
                              _categoryError!,
                              style: const TextStyle(
                                color: AppTheme.expenseColor,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 12),
                      LayoutBuilder(
                        builder: (context, constraints) {
                          final crossAxisCount =
                              constraints.maxWidth >= 420 ? 4 : 3;
                          return GridView.builder(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: categories.length,
                            gridDelegate:
                                SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: crossAxisCount,
                              mainAxisSpacing: 10,
                              crossAxisSpacing: 10,
                              childAspectRatio: 1.05,
                            ),
                            itemBuilder: (context, index) {
                              final cat = categories[index];
                              final isSelected =
                                  _selectedCategory == cat.name;
                              return InkWell(
                                borderRadius: BorderRadius.circular(16),
                                onTap: () {
                                  setState(() {
                                    _selectedCategory = cat.name;
                                    _categoryError = null;
                                  });
                                },
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 180),
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    color: isSelected
                                        ? cat.color.withValues(alpha: 0.2)
                                        : AppTheme.darkSurfaceElevated
                                            .withValues(
                                              alpha:
                                                  Theme.of(context).brightness ==
                                                          Brightness.dark
                                                      ? 1
                                                      : 0.06,
                                            ),
                                    borderRadius: BorderRadius.circular(16),
                                    border: Border.all(
                                      color: isSelected
                                          ? cat.color
                                          : colorScheme.outlineVariant,
                                      width: isSelected ? 1.8 : 1,
                                    ),
                                  ),
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(
                                        cat.icon,
                                        color: isSelected
                                            ? cat.color
                                            : colorScheme.onSurfaceVariant,
                                        size: 24,
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        cat.name,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: isSelected
                                              ? FontWeight.w700
                                              : FontWeight.w500,
                                          color: isSelected
                                              ? colorScheme.onSurface
                                              : colorScheme.onSurfaceVariant,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Description & Date
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    children: [
                      TextFormField(
                        controller: _descriptionController,
                        maxLines: 2,
                        decoration: const InputDecoration(
                          labelText: 'الوصف (اختياري)',
                          hintText: 'مثال: غداء، فاتورة كهرباء...',
                          prefixIcon: Icon(Icons.description_outlined),
                        ),
                      ),
                      const SizedBox(height: 14),
                      InkWell(
                        onTap: _pickDate,
                        borderRadius: BorderRadius.circular(16),
                        child: InputDecorator(
                          decoration: InputDecoration(
                            labelText: 'التاريخ *',
                            prefixIcon:
                                const Icon(Icons.calendar_today_rounded),
                            errorText: _dateError,
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  _selectedDate != null
                                      ? AppFormatters.formatDate(_selectedDate!)
                                      : 'اختر التاريخ',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              Icon(
                                Icons.arrow_drop_down_rounded,
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 22),

              // Save button
              SizedBox(
                height: 54,
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppTheme.accent,
                  ),
                  onPressed: _isSaving ? null : _submit,
                  icon: _isSaving
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.check_rounded),
                  label: Text(
                    _isEditing ? AppStrings.save : 'حفظ المصروف',
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
