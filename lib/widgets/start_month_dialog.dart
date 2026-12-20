import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/constants/app_strings.dart';
import '../core/utils/formatters.dart';
import '../providers/budget_provider.dart';
import '../providers/settings_provider.dart';

class StartMonthDialog extends StatefulWidget {
  const StartMonthDialog({
    super.key,
    required this.initialYear,
    required this.initialMonth,
  });

  final int initialYear;
  final int initialMonth;

  static Future<bool?> show(
    BuildContext context, {
    required int initialYear,
    required int initialMonth,
  }) {
    return showDialog<bool>(
      context: context,
      builder: (_) => StartMonthDialog(
        initialYear: initialYear,
        initialMonth: initialMonth,
      ),
    );
  }

  @override
  State<StartMonthDialog> createState() => _StartMonthDialogState();
}

class _StartMonthDialogState extends State<StartMonthDialog> {
  final _formKey = GlobalKey<FormState>();
  final _openingController = TextEditingController();

  late int _year;
  late int _month;
  double? _previousRemaining;
  bool _alreadyExists = false;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _year = widget.initialYear;
    _month = widget.initialMonth;
    _refreshMonthContext();
  }

  @override
  void dispose() {
    _openingController.dispose();
    super.dispose();
  }

  Future<void> _refreshMonthContext() async {
    final provider = context.read<BudgetProvider>();
    final exists = await provider.monthExistsFor(_year, _month);
    final prevSummary = await provider.getSummaryForPreviousMonth(_year, _month);
    if (!mounted) return;
    setState(() {
      _alreadyExists = exists;
      _previousRemaining = prevSummary?.availableBalance;
    });
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final amount = AppFormatters.parseAmount(_openingController.text);
    if (amount == null || amount.isNaN || amount.isInfinite || amount < 0) {
      return;
    }

    setState(() => _isSaving = true);
    final success = await context.read<BudgetProvider>().startNewMonth(
          year: _year,
          month: _month,
          openingBalance: amount,
        );
    if (!mounted) return;
    setState(() => _isSaving = false);

    if (success) {
      Navigator.of(context).pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final currency = context.watch<SettingsProvider>().currency;
    final colorScheme = Theme.of(context).colorScheme;
    final currentYear = DateTime.now().year;
    final years = List.generate(5, (i) => currentYear - 2 + i);

    return AlertDialog(
      title: const Text(AppStrings.startNewMonth),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    flex: 3,
                    child: DropdownButtonFormField<int>(
                      initialValue: _month,
                      decoration: const InputDecoration(labelText: 'الشهر'),
                      items: List.generate(12, (index) {
                        final monthNum = index + 1;
                        return DropdownMenuItem(
                          value: monthNum,
                          child: Text(AppFormatters.monthName(monthNum)),
                        );
                      }),
                      onChanged: (value) {
                        if (value == null) return;
                        setState(() => _month = value);
                        _refreshMonthContext();
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    flex: 2,
                    child: DropdownButtonFormField<int>(
                      initialValue: years.contains(_year) ? _year : currentYear,
                      decoration: const InputDecoration(labelText: 'السنة'),
                      items: years
                          .map(
                            (y) => DropdownMenuItem(
                              value: y,
                              child: Text('$y'),
                            ),
                          )
                          .toList(),
                      onChanged: (value) {
                        if (value == null) return;
                        setState(() => _year = value);
                        _refreshMonthContext();
                      },
                    ),
                  ),
                ],
              ),
              if (_alreadyExists) ...[
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: colorScheme.errorContainer,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    'يوجد بالفعل ميزانية مسجلة لشهر ${AppFormatters.formatMonthYear(_year, _month)}.',
                    style: TextStyle(
                      color: colorScheme.onErrorContainer,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 14),
              TextFormField(
                controller: _openingController,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(
                  labelText: '${AppStrings.monthStartBalance} (${currency.symbol})',
                  hintText: 'مثال: 50000',
                  prefixIcon: const Icon(Icons.account_balance_wallet_outlined),
                ),
                validator: (value) {
                  final raw = value?.trim() ?? '';
                  if (raw.isEmpty) {
                    return 'يرجى إدخال المبلغ الموجود معك في بداية الشهر';
                  }
                  final parsed = AppFormatters.parseAmount(raw);
                  if (parsed == null || parsed.isNaN || parsed.isInfinite) {
                    return 'يرجى إدخال رقم صحيح';
                  }
                  if (parsed < 0) {
                    return 'الرصيد الافتتاحي لا يمكن أن يكون سالبًا';
                  }
                  return null;
                },
              ),
              if (_previousRemaining != null && _previousRemaining! > 0) ...[
                const SizedBox(height: 8),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: ActionChip(
                    avatar: const Icon(Icons.history_rounded, size: 16),
                    label: Text(
                      'استخدام المتبقي من الشهر السابق (${AppFormatters.formatCurrency(_previousRemaining!, currency)})',
                      style: const TextStyle(fontSize: 11),
                    ),
                    onPressed: () {
                      final val = _previousRemaining!;
                      _openingController.text = val == val.truncateToDouble()
                          ? val.toStringAsFixed(0)
                          : val.toString();
                    },
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isSaving ? null : () => Navigator.of(context).pop(false),
          child: const Text(AppStrings.cancel),
        ),
        FilledButton(
          onPressed: (_isSaving || _alreadyExists) ? null : _submit,
          child: _isSaving
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text(AppStrings.save),
        ),
      ],
    );
  }
}
