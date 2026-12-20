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

class AddIncomeScreen extends StatefulWidget {
  const AddIncomeScreen({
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
            AddIncomeScreen(existingTransaction: existingTransaction),
      ),
    );
  }

  @override
  State<AddIncomeScreen> createState() => _AddIncomeScreenState();
}

class _AddIncomeScreenState extends State<AddIncomeScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _amountController;
  late final TextEditingController _sourceController;

  String _selectedCategory = 'دخل إضافي';
  DateTime? _selectedDate;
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
    _sourceController =
        TextEditingController(text: existing?.description ?? '');
    _selectedCategory = existing?.category ?? 'دخل إضافي';
    _selectedDate = existing?.date ?? _defaultDateForActiveMonth();

    final categories =
        context.read<BudgetProvider>().categoriesFor(TransactionType.income);
    if (!categories.any((c) => c.name == _selectedCategory) &&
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
    _sourceController.dispose();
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
    final date = _selectedDate;

    setState(() {
      _dateError = date == null ? 'التاريخ مطلوب' : null;
    });

    if (!isFormValid || _dateError != null) return;

    final amount = AppFormatters.parseAmount(_amountController.text);
    if (amount == null || amount.isNaN || amount.isInfinite || amount <= 0) {
      return;
    }

    final budgetProvider = context.read<BudgetProvider>();
    final settings = context.read<SettingsProvider>();

    setState(() => _isSaving = true);

    bool success;
    if (_isEditing) {
      final updated = widget.existingTransaction!.copyWith(
        type: TransactionType.income,
        amount: amount,
        category: _selectedCategory,
        description: _sourceController.text.trim(),
        date: date,
      );
      success = await budgetProvider.updateTransaction(
        transaction: updated,
        checkLowBalanceAlert: false,
        lowBalanceThresholdPercent: settings.lowBalanceThresholdPercent,
        currency: settings.currency,
      );
    } else {
      success = await budgetProvider.addTransaction(
        type: TransactionType.income,
        amount: amount,
        category: _selectedCategory,
        description: _sourceController.text.trim(),
        date: date!,
        checkLowBalanceAlert: false,
        lowBalanceThresholdPercent: settings.lowBalanceThresholdPercent,
        currency: settings.currency,
      );
    }

    if (!mounted) return;
    setState(() => _isSaving = false);

    if (success) {
      AppSnackBar.showSuccess(
        context,
        _isEditing ? 'تم تعديل المبلغ بنجاح' : 'تمت إضافة المبلغ بنجاح',
      );
      Navigator.of(context).pop(true);
    } else {
      AppSnackBar.showError(
        context,
        budgetProvider.errorMessage ?? 'تعذر إضافة المبلغ',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final budgetProvider = context.watch<BudgetProvider>();
    final currency = context.watch<SettingsProvider>().currency;
    final categories = budgetProvider.categoriesFor(TransactionType.income);
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          _isEditing ? AppStrings.editIncome : AppStrings.addAmount,
        ),
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 28),
            children: [
              // Amount input card
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(
                            Icons.arrow_downward_rounded,
                            size: 18,
                            color: AppTheme.additionColor,
                          ),
                          SizedBox(width: 6),
                          Text(
                            'المبلغ المضاف',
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
                          color: AppTheme.additionColor,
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

              // Source category & optional source text
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'مصدر المبلغ (اختياري)',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: categories.map((cat) {
                          final isSelected = _selectedCategory == cat.name;
                          return ChoiceChip(
                            selected: isSelected,
                            onSelected: (_) {
                              setState(() => _selectedCategory = cat.name);
                            },
                            avatar: Icon(
                              cat.icon,
                              size: 18,
                              color: isSelected
                                  ? Colors.white
                                  : AppTheme.additionColor,
                            ),
                            selectedColor: AppTheme.additionColor,
                            labelStyle: TextStyle(
                              color: isSelected
                                  ? Colors.white
                                  : colorScheme.onSurface,
                              fontWeight: isSelected
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                            ),
                            label: Text(cat.name),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: _sourceController,
                        maxLines: 2,
                        decoration: const InputDecoration(
                          labelText: 'تفاصيل المصدر (اختياري)',
                          hintText: 'مثال: علاوة عمل، هدية، عمل حر...',
                          prefixIcon: Icon(Icons.source_outlined),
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

              // Submit button
              SizedBox(
                height: 54,
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppTheme.additionColor,
                    foregroundColor: Colors.white,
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
                      : const Icon(Icons.add_rounded),
                  label: Text(
                    _isEditing ? AppStrings.save : AppStrings.add,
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
