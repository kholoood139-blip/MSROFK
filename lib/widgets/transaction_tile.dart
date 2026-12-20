import 'package:flutter/material.dart';

import '../core/constants/app_currencies.dart';
import '../core/theme/app_theme.dart';
import '../core/utils/formatters.dart';
import '../models/transaction_model.dart';

class TransactionTile extends StatelessWidget {
  const TransactionTile({
    super.key,
    required this.transaction,
    required this.currency,
    required this.onTap,
    required this.onEdit,
    required this.onDelete,
  });

  final TransactionModel transaction;
  final AppCurrency currency;
  final VoidCallback onTap;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final meta = transaction.categoryMeta;
    final semanticColor = transaction.isIncome
        ? AppTheme.additionColor
        : AppTheme.expenseColor;
    final iconColor = meta?.color ?? semanticColor;
    final hasDescription = transaction.description != null &&
        transaction.description!.trim().isNotEmpty;

    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Category icon
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: iconColor.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  meta?.icon ??
                      (transaction.isIncome
                          ? Icons.add_circle_outline_rounded
                          : Icons.remove_circle_outline_rounded),
                  color: iconColor,
                  size: 23,
                ),
              ),
              const SizedBox(width: 12),
              // Category name, optional description, date
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      transaction.category,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                            fontWeight: FontWeight.w700,
                            fontSize: 14.5,
                          ),
                    ),
                    if (hasDescription) ...[
                      const SizedBox(height: 1),
                      Text(
                        transaction.description!.trim(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: colorScheme.onSurfaceVariant,
                          fontSize: 12.5,
                        ),
                      ),
                    ],
                    const SizedBox(height: 2),
                    Text(
                      AppFormatters.formatDate(transaction.date),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: colorScheme.onSurfaceVariant
                            .withValues(alpha: 0.78),
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              // Amount + Edit & Delete buttons
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    AppFormatters.formatCurrency(
                      transaction.isIncome
                          ? transaction.amount
                          : -transaction.amount,
                      currency,
                      showSign: transaction.isIncome,
                    ),
                    style: TextStyle(
                      color: semanticColor,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _MiniIconButton(
                        tooltip: 'تعديل',
                        icon: Icons.edit_outlined,
                        color: colorScheme.onSurfaceVariant,
                        onTap: onEdit,
                      ),
                      const SizedBox(width: 6),
                      _MiniIconButton(
                        tooltip: 'حذف',
                        icon: Icons.delete_outline_rounded,
                        color: AppTheme.expenseColor.withValues(alpha: 0.85),
                        onTap: onDelete,
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MiniIconButton extends StatelessWidget {
  const _MiniIconButton({
    required this.tooltip,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  final String tooltip;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.all(4),
          child: Icon(icon, size: 18, color: color),
        ),
      ),
    );
  }
}
