import 'package:flutter/material.dart';

import '../core/constants/app_strings.dart';
import '../core/theme/app_theme.dart';

class QuickAddSheet extends StatelessWidget {
  const QuickAddSheet({
    super.key,
    required this.onAddExpense,
    required this.onAddIncome,
  });

  final VoidCallback onAddExpense;
  final VoidCallback onAddIncome;

  static Future<void> show(
    BuildContext context, {
    required VoidCallback onAddExpense,
    required VoidCallback onAddIncome,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      useSafeArea: true,
      builder: (_) => QuickAddSheet(
        onAddExpense: onAddExpense,
        onAddIncome: onAddIncome,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 26),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'إضافة عملية جديدة',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          _QuickActionTile(
            title: AppStrings.addExpense,
            subtitle: 'تسجيل مبلغ تم صرفه وخصمه من الرصيد المتبقي',
            icon: Icons.arrow_upward_rounded,
            color: AppTheme.expenseColor,
            onTap: () {
              Navigator.of(context).pop();
              onAddExpense();
            },
          ),
          const SizedBox(height: 12),
          _QuickActionTile(
            title: AppStrings.addAmount,
            subtitle: 'تسجيل علاوة أو دخل إضافي وزيادته للرصيد',
            icon: Icons.arrow_downward_rounded,
            color: AppTheme.additionColor,
            onTap: () {
              Navigator.of(context).pop();
              onAddIncome();
            },
          ),
          const SizedBox(height: 8),
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            style: TextButton.styleFrom(
              foregroundColor: colorScheme.onSurfaceVariant,
            ),
            child: const Text(AppStrings.cancel),
          ),
        ],
      ),
    );
  }
}

class _QuickActionTile extends StatelessWidget {
  const _QuickActionTile({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(icon, color: color, size: 26),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 12,
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.chevron_left_rounded,
                color: colorScheme.onSurfaceVariant,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
