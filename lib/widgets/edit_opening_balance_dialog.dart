import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/constants/app_strings.dart';
import '../core/utils/formatters.dart';
import '../providers/budget_provider.dart';
import '../providers/settings_provider.dart';

class EditOpeningBalanceDialog extends StatefulWidget {
  const EditOpeningBalanceDialog({
    super.key,
    required this.currentBalance,
  });

  final double currentBalance;

  static Future<bool?> show(
    BuildContext context, {
    required double currentBalance,
  }) {
    return showDialog<bool>(
      context: context,
      builder: (_) => EditOpeningBalanceDialog(currentBalance: currentBalance),
    );
  }

  @override
  State<EditOpeningBalanceDialog> createState() =>
      _EditOpeningBalanceDialogState();
}

class _EditOpeningBalanceDialogState extends State<EditOpeningBalanceDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _amountController;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _amountController = TextEditingController(
      text: widget.currentBalance == widget.currentBalance.truncateToDouble()
          ? widget.currentBalance.toStringAsFixed(0)
          : widget.currentBalance.toString(),
    );
  }

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final parsed = AppFormatters.parseAmount(_amountController.text);
    if (parsed == null || parsed.isNaN || parsed.isInfinite || parsed < 0) {
      return;
    }

    setState(() => _isSaving = true);
    final success = await context.read<BudgetProvider>().updateOpeningBalance(
          openingBalance: parsed,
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

    return AlertDialog(
      title: const Text(AppStrings.editOpeningBalance),
      content: Form(
        key: _formKey,
        child: TextFormField(
          controller: _amountController,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(
            labelText: '${AppStrings.monthStartBalance} (${currency.symbol})',
            prefixIcon: const Icon(Icons.flag_rounded),
          ),
          validator: (value) {
            final raw = value?.trim() ?? '';
            if (raw.isEmpty) {
              return 'يرجى إدخال المبلغ';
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
      ),
      actions: [
        TextButton(
          onPressed: _isSaving ? null : () => Navigator.of(context).pop(false),
          child: const Text(AppStrings.cancel),
        ),
        FilledButton(
          onPressed: _isSaving ? null : _submit,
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
