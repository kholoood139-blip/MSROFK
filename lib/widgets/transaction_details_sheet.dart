import 'package:flutter/material.dart';

import '../core/constants/app_currencies.dart';
import '../core/constants/app_strings.dart';
import '../core/theme/app_theme.dart';
import '../core/utils/formatters.dart';
import '../models/transaction_model.dart';

class TransactionDetailsSheet extends StatelessWidget {
  const TransactionDetailsSheet({
    super.key,
    required this.transaction,
    required this.currency,
    required this.onEdit,
    required this.onDelete,
  });

  final TransactionModel transaction;
  final AppCurrency currency;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  static Future<void> show(
    BuildContext context, {
    required TransactionModel transaction,
    required AppCurrency currency,
    required VoidCallback onEdit,
    required VoidCallback onDelete,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => TransactionDetailsSheet(
        transaction: transaction,
        currency: currency,
        onEdit: onEdit,
        onDelete: onDelete,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final accentColor = transaction.isIncome
        ? AppTheme.additionColor
        : AppTheme.expenseColor;
    final meta = transaction.categoryMeta;
    final iconColor = meta?.color ?? accentColor;
    final hasDescription =
        transaction.description != null && transaction.description!.trim().isNotEmpty;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            AppStrings.transactionDetails,
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: accentColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Column(
              children: [
                CircleAvatar(
                  radius: 26,
                  backgroundColor: iconColor.withValues(alpha: 0.18),
                  child: Icon(
                    meta?.icon ??
                        (transaction.isIncome
                            ? Icons.arrow_downward_rounded
                            : Icons.arrow_upward_rounded),
                    color: iconColor,
                    size: 28,
                  ),
                ),
                const SizedBox(height: 10),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  decoration: BoxDecoration(
                    color: accentColor,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    transaction.type.arabicLabel,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  AppFormatters.formatCurrency(
                    transaction.isIncome
                        ? transaction.amount
                        : -transaction.amount,
                    currency,
                    showSign: transaction.isIncome,
                  ),
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w700,
                    color: accentColor,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          _DetailRow(
            icon: Icons.category_outlined,
            label: 'التصنيف',
            value: transaction.category,
          ),
          const Divider(height: 20),
          _DetailRow(
            icon: Icons.description_outlined,
            label: 'الوصف',
            value: hasDescription
                ? transaction.description!.trim()
                : AppStrings.noDescription,
            muted: !hasDescription,
          ),
          const Divider(height: 20),
          _DetailRow(
            icon: Icons.calendar_today_rounded,
            label: 'تاريخ العملية',
            value: AppFormatters.formatDate(transaction.date),
          ),
          const Divider(height: 20),
          _DetailRow(
            icon: Icons.schedule_rounded,
            label: 'تاريخ التسجيل',
            value:
                '${AppFormatters.formatDate(transaction.createdAt)} • ${AppFormatters.formatTimeOfDay(transaction.createdAt.hour, transaction.createdAt.minute)}',
            muted: true,
          ),
          const SizedBox(height: 22),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: () {
                    Navigator.of(context).pop();
                    onEdit();
                  },
                  icon: const Icon(Icons.edit_rounded),
                  label: const Text(AppStrings.edit),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: colorScheme.error,
                    side: BorderSide(color: colorScheme.error),
                  ),
                  onPressed: () {
                    Navigator.of(context).pop();
                    onDelete();
                  },
                  icon: const Icon(Icons.delete_outline_rounded),
                  label: const Text(AppStrings.delete),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.icon,
    required this.label,
    required this.value,
    this.muted = false,
  });

  final IconData icon;
  final String label;
  final String value;
  final bool muted;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 20, color: colorScheme.onSurfaceVariant),
        const SizedBox(width: 10),
        Text(
          label,
          style: TextStyle(
            color: colorScheme.onSurfaceVariant,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: TextStyle(
              fontWeight: muted ? FontWeight.w400 : FontWeight.w600,
              color: muted ? colorScheme.onSurfaceVariant : colorScheme.onSurface,
            ),
          ),
        ),
      ],
    );
  }
}
