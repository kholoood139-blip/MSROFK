import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/constants/app_currencies.dart';
import '../core/constants/app_strings.dart';
import '../core/theme/app_theme.dart';
import '../core/utils/app_snackbar.dart';
import '../core/utils/formatters.dart';
import '../models/monthly_budget_model.dart';
import '../providers/budget_provider.dart';
import '../providers/settings_provider.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  Future<void> _showCurrencyPicker(BuildContext context) async {
    final settings = context.read<SettingsProvider>();
    final selected = await showModalBottomSheet<AppCurrency>(
      context: context,
      useSafeArea: true,
      showDragHandle: true,
      builder: (context) => ListView.builder(
        shrinkWrap: true,
        padding: const EdgeInsets.only(bottom: 16),
        itemCount: AppCurrency.supported.length,
        itemBuilder: (context, index) {
          final currency = AppCurrency.supported[index];
          final isSelected = currency.code == settings.currency.code;
          return ListTile(
            leading: CircleAvatar(
              backgroundColor: AppTheme.accent.withValues(alpha: 0.16),
              foregroundColor: AppTheme.accent,
              child: Text(
                currency.symbol,
                style:
                    const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
              ),
            ),
            title: Text(currency.name),
            subtitle: Text(currency.code),
            trailing: isSelected
                ? const Icon(
                    Icons.check_circle_rounded,
                    color: AppTheme.accent,
                  )
                : null,
            onTap: () => Navigator.of(context).pop(currency),
          );
        },
      ),
    );

    if (selected != null) {
      await settings.setCurrency(selected);
    }
  }

  Future<void> _pickReminderTime(BuildContext context) async {
    final settings = context.read<SettingsProvider>();
    final picked = await showTimePicker(
      context: context,
      initialTime: settings.reminderTime,
    );
    if (picked != null) {
      await settings.setReminderTime(picked);
    }
  }

  Future<void> _showDeleteMonthSheet(BuildContext context) async {
    final budgetProvider = context.read<BudgetProvider>();
    final months = budgetProvider.allMonths;

    if (months.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('لا توجد أشهر مسجلة لحذفها')),
      );
      return;
    }

    final selectedMonth = await showModalBottomSheet<MonthlyBudgetModel>(
      context: context,
      useSafeArea: true,
      showDragHandle: true,
      builder: (context) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'اختر الشهر المراد حذف بياناته',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
            ),
            const SizedBox(height: 12),
            Flexible(
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: months.length,
                itemBuilder: (context, index) {
                  final month = months[index];
                  return ListTile(
                    leading: const Icon(
                      Icons.calendar_month_rounded,
                      color: AppTheme.expenseColor,
                    ),
                    title: Text(
                      AppFormatters.formatMonthYear(month.year, month.month),
                    ),
                    subtitle: const Text('سيتم حذف جميع عمليات هذا الشهر'),
                    trailing: const Icon(Icons.delete_outline_rounded),
                    onTap: () => Navigator.of(context).pop(month),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );

    if (selectedMonth == null || selectedMonth.id == null || !context.mounted) {
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text(AppStrings.deleteThisMonthData),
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

    if (confirmed != true || !context.mounted) return;
    final deleted = await budgetProvider.deleteMonth(selectedMonth.id!);
    if (!context.mounted) return;
    if (deleted) {
      AppSnackBar.showSuccess(context, 'تم حذف بيانات الشهر بنجاح');
    } else {
      AppSnackBar.showError(
        context,
        budgetProvider.errorMessage ?? 'تعذر حذف بيانات الشهر',
      );
    }
  }

  Future<void> _showDeleteAllDialog(BuildContext context) async {
    final controller = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) {
          final isMatch =
              controller.text.trim() == AppStrings.deleteAllConfirmWord;
          return AlertDialog(
            title: const Row(
              children: [
                Icon(Icons.warning_rounded, color: AppTheme.expenseColor),
                SizedBox(width: 8),
                Expanded(child: Text(AppStrings.deleteAllData)),
              ],
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'تحذير قوي: سيتم حذف جميع الأشهر وجميع العمليات المسجلة نهائيًا ولا يمكن التراجع عن هذا الإجراء.',
                ),
                const SizedBox(height: 14),
                const Text(
                  'للتأكيد، اكتب كلمة "${AppStrings.deleteAllConfirmWord}" في الحقل أدناه:',
                  style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: controller,
                  autofocus: true,
                  decoration: const InputDecoration(
                    hintText: AppStrings.deleteAllConfirmWord,
                  ),
                  onChanged: (_) => setState(() {}),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: const Text(AppStrings.cancel),
              ),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: AppTheme.expenseColor,
                ),
                onPressed: isMatch
                    ? () => Navigator.of(context).pop(true)
                    : null,
                child: const Text('حذف نهائي'),
              ),
            ],
          );
        },
      ),
    );
    controller.dispose();

    if (confirmed != true || !context.mounted) return;
    final deleted = await context.read<BudgetProvider>().deleteAllData();
    if (!context.mounted) return;
    if (deleted) {
      AppSnackBar.showSuccess(context, 'تم حذف جميع بيانات التطبيق بنجاح');
    } else {
      AppSnackBar.showError(
        context,
        context.read<BudgetProvider>().errorMessage ?? 'تعذر حذف البيانات',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text(AppStrings.navSettings)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 36),
        children: [
          const _SectionTitle(title: AppStrings.settingsCurrency),
          const SizedBox(height: 8),
          Card(
            child: ListTile(
              leading: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppTheme.accent.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.currency_exchange_rounded,
                  color: AppTheme.accent,
                ),
              ),
              title: const Text('العملة المستخدمة'),
              subtitle: Text(
                '${settings.currency.name} (${settings.currency.symbol})',
              ),
              trailing: const Icon(Icons.chevron_left_rounded),
              onTap: () => _showCurrencyPicker(context),
            ),
          ),
          const SizedBox(height: 18),

          const _SectionTitle(title: AppStrings.settingsNotifications),
          const SizedBox(height: 8),
          Card(
            child: Column(
              children: [
                SwitchListTile(
                  secondary: const Icon(
                    Icons.notifications_outlined,
                    color: AppTheme.accent,
                  ),
                  title: const Text('تفعيل الإشعارات'),
                  subtitle: const Text(
                    'تنبيهات هادئة وغير مزعجة يمكن إيقافها في أي وقت',
                    style: TextStyle(fontSize: 12),
                  ),
                  value: settings.notificationsEnabled,
                  onChanged: settings.setNotificationsEnabled,
                ),
                if (settings.notificationsEnabled) ...[
                  const Divider(height: 1),
                  SwitchListTile(
                    secondary: const Icon(Icons.event_available_outlined),
                    title: const Text('تنبيه انتهاء الشهر'),
                    subtitle: const Text(
                      'إشعار واحد عند نهاية الشهر لمشاهدة الملخص',
                      style: TextStyle(fontSize: 12),
                    ),
                    value: settings.monthEndAlertEnabled,
                    onChanged: settings.setMonthEndAlertEnabled,
                  ),
                  const Divider(height: 1),
                  SwitchListTile(
                    secondary: const Icon(Icons.warning_amber_rounded),
                    title: const Text('تنبيه ارتفاع نسبة الإنفاق'),
                    subtitle: Text(
                      'مرة واحدة شهريًا عند وصول المتبقي إلى ${settings.lowBalanceThresholdPercent}% أو أقل',
                      style: const TextStyle(fontSize: 12),
                    ),
                    value: settings.lowBalanceAlertEnabled,
                    onChanged: settings.setLowBalanceAlertEnabled,
                  ),
                  if (settings.lowBalanceAlertEnabled)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Row(
                        children: [
                          const Text('الحد:'),
                          Expanded(
                            child: Slider(
                              min: 5,
                              max: 50,
                              divisions: 9,
                              value: settings.lowBalanceThresholdPercent
                                  .toDouble(),
                              label: '${settings.lowBalanceThresholdPercent}%',
                              onChanged: (value) {
                                settings.setLowBalanceThresholdPercent(
                                  value.round(),
                                );
                              },
                            ),
                          ),
                          Text('${settings.lowBalanceThresholdPercent}%'),
                        ],
                      ),
                    ),
                  const Divider(height: 1),
                  SwitchListTile(
                    secondary: const Icon(Icons.savings_outlined),
                    title: const Text('تنبيه تحقيق هدف الادخار'),
                    subtitle: const Text(
                      'مرة واحدة عند الوصول إلى 100% من الهدف',
                      style: TextStyle(fontSize: 12),
                    ),
                    value: settings.savingsGoalAlertEnabled,
                    onChanged: settings.setSavingsGoalAlertEnabled,
                  ),
                  const Divider(height: 1),
                  SwitchListTile(
                    secondary: const Icon(Icons.alarm_rounded),
                    title: const Text(AppStrings.settingsDailyReminder),
                    subtitle: const Text(
                      'اختياري (مغلق افتراضيًا لتجنب الإزعاج)',
                      style: TextStyle(fontSize: 12),
                    ),
                    value: settings.dailyReminderEnabled,
                    onChanged: settings.setDailyReminderEnabled,
                  ),
                  if (settings.dailyReminderEnabled) ...[
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.schedule_rounded),
                      title: const Text(AppStrings.settingsReminderTime),
                      subtitle: Text(
                        AppFormatters.formatTimeOfDay(
                          settings.reminderTime.hour,
                          settings.reminderTime.minute,
                        ),
                      ),
                      trailing: const Icon(Icons.chevron_left_rounded),
                      onTap: () => _pickReminderTime(context),
                    ),
                  ],
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.notifications_active_outlined),
                    title: const Text(AppStrings.settingsTestNotification),
                    onTap: () async {
                      await settings.sendTestNotification();
                      if (!context.mounted) return;
                      AppSnackBar.showInfo(
                        context,
                        'تم إرسال التنبيه التجريبي',
                      );
                    },
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 18),

          const _SectionTitle(title: AppStrings.settingsAi),
          const SizedBox(height: 8),
          Card(
            child: SwitchListTile(
              secondary: const Icon(
                Icons.auto_awesome_outlined,
                color: AppTheme.accentSoft,
              ),
              title: const Text('تهيئة ميزات الذكاء الاصطناعي'),
              subtitle: const Text(
                'إعداد محلي فقط — غير مفعّل في النسخة الأساسية (يعمل التطبيق Offline بالكامل)',
                style: TextStyle(fontSize: 12),
              ),
              value: settings.aiFeaturesEnabled,
              onChanged: (value) {
                settings.setAiFeaturesEnabled(value);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text(
                      'تم حفظ التفضيل. ميزات الذكاء الاصطناعي ستُضاف في تحديث قادم.',
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 18),

          const _SectionTitle(title: AppStrings.settingsData),
          const SizedBox(height: 8),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(
                    Icons.event_busy_rounded,
                    color: AppTheme.warningColor,
                  ),
                  title: const Text(AppStrings.deleteMonthData),
                  subtitle: const Text('حذف شهر محدد وجميع عملياته'),
                  trailing: const Icon(Icons.chevron_left_rounded),
                  onTap: () => _showDeleteMonthSheet(context),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(
                    Icons.delete_forever_rounded,
                    color: AppTheme.expenseColor,
                  ),
                  title: const Text(
                    AppStrings.deleteAllData,
                    style: TextStyle(
                      color: AppTheme.expenseColor,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  subtitle: const Text('يتطلب تأكيدًا قويًا قبل التنفيذ'),
                  trailing: const Icon(
                    Icons.chevron_left_rounded,
                    color: AppTheme.expenseColor,
                  ),
                  onTap: () => _showDeleteAllDialog(context),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),

          const _SectionTitle(title: AppStrings.settingsAbout),
          const SizedBox(height: 8),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.lock_outline_rounded, color: AppTheme.accent),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          AppStrings.offlineBanner,
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${AppStrings.appName} • ${AppStrings.settingsVersion}',
                    style: TextStyle(
                      color: colorScheme.onSurfaceVariant,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Text(
        title,
        style: Theme.of(context).textTheme.titleSmall?.copyWith(
              color: AppTheme.accentSoft,
              fontWeight: FontWeight.w700,
            ),
      ),
    );
  }
}
