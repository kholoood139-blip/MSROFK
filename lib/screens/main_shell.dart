import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/constants/app_strings.dart';
import '../core/utils/app_snackbar.dart';
import '../models/transaction_model.dart';
import '../providers/budget_provider.dart';
import '../providers/settings_provider.dart';
import '../widgets/confirm_delete_dialog.dart';
import '../widgets/month_ended_dialog.dart';
import '../widgets/quick_add_sheet.dart';
import '../widgets/start_month_dialog.dart';
import '../widgets/transaction_details_sheet.dart';
import 'add_expense_screen.dart';
import 'add_income_screen.dart';
import 'home_screen.dart';
import 'month_details_screen.dart';
import 'months_history_screen.dart';
import 'reports_screen.dart';
import 'savings_plan_screen.dart';
import 'settings_screen.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _currentIndex = 0;
  bool _isCycleDialogOpen = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkMonthCycleDialogs();
    });
  }

  Future<void> _checkMonthCycleDialogs() async {
    if (!mounted || _isCycleDialogOpen) return;

    final budgetProvider = context.read<BudgetProvider>();
    if (budgetProvider.isLoading) {
      // Retry shortly once initial SQLite load completes.
      await Future<void>.delayed(const Duration(milliseconds: 120));
      if (mounted) {
        await _checkMonthCycleDialogs();
      }
      return;
    }

    final endedSummary = budgetProvider.pendingEndedMonthSummary;
    if (endedSummary != null) {
      _isCycleDialogOpen = true;
      final currency = context.read<SettingsProvider>().currency;
      budgetProvider.clearPendingEndedMonthSummary();

      final action = await MonthEndedDialog.show(
        context,
        endedSummary: endedSummary,
        currency: currency,
      );
      _isCycleDialogOpen = false;
      if (!mounted) return;

      if (action == MonthEndedAction.viewDetails) {
        await MonthDetailsScreen.open(context, month: endedSummary.month);
        return;
      }

      if (action == MonthEndedAction.startNewMonth) {
        budgetProvider.markNewMonthSetupHandled();
        await StartMonthDialog.show(
          context,
          initialYear: budgetProvider.currentYear,
          initialMonth: budgetProvider.currentMonth,
        );
        return;
      }
    }

    if (budgetProvider.needsNewMonthSetup && mounted) {
      _isCycleDialogOpen = true;
      budgetProvider.markNewMonthSetupHandled();
      await StartMonthDialog.show(
        context,
        initialYear: budgetProvider.currentYear,
        initialMonth: budgetProvider.currentMonth,
      );
      _isCycleDialogOpen = false;
    }
  }

  void _openTab(int index) {
    setState(() => _currentIndex = index);
  }

  void _onEditTransaction(TransactionModel transaction) {
    if (transaction.isIncome) {
      AddIncomeScreen.open(context, existingTransaction: transaction);
    } else {
      AddExpenseScreen.open(context, existingTransaction: transaction);
    }
  }

  void _onViewTransactionDetails(TransactionModel transaction) {
    final currency = context.read<SettingsProvider>().currency;
    TransactionDetailsSheet.show(
      context,
      transaction: transaction,
      currency: currency,
      onEdit: () => _onEditTransaction(transaction),
      onDelete: () => _onDeleteTransaction(transaction),
    );
  }

  Future<void> _onDeleteTransaction(TransactionModel transaction) async {
    if (transaction.id == null) return;
    final confirmed = await ConfirmDeleteDialog.show(context);
    if (!confirmed || !mounted) return;
    final deleted =
        await context.read<BudgetProvider>().deleteTransaction(transaction.id!);
    if (!mounted) return;
    if (deleted) {
      AppSnackBar.showSuccess(
        context,
        'تم حذف العملية بنجاح وتحديث الرصيد المتبقي',
      );
    } else {
      AppSnackBar.showError(
        context,
        context.read<BudgetProvider>().errorMessage ?? 'تعذر حذف العملية',
      );
    }
  }

  void _onFabPressed() {
    final budgetProvider = context.read<BudgetProvider>();
    if (budgetProvider.activeMonth == null) {
      StartMonthDialog.show(
        context,
        initialYear: budgetProvider.currentYear,
        initialMonth: budgetProvider.currentMonth,
      );
      return;
    }

    QuickAddSheet.show(
      context,
      onAddExpense: () => AddExpenseScreen.open(context),
      onAddIncome: () => AddIncomeScreen.open(context),
    );
  }

  @override
  Widget build(BuildContext context) {
    final screens = [
      HomeScreen(
        onOpenSettings: () => _openTab(4),
        onViewTransactionDetails: _onViewTransactionDetails,
        onEditTransaction: _onEditTransaction,
        onDeleteTransaction: _onDeleteTransaction,
      ),
      const ReportsScreen(),
      const SavingsPlanScreen(),
      const MonthsHistoryScreen(),
      const SettingsScreen(),
    ];

    return Scaffold(
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 220),
        switchInCurve: Curves.easeOutCubic,
        switchOutCurve: Curves.easeInCubic,
        child: KeyedSubtree(
          key: ValueKey(_currentIndex),
          child: screens[_currentIndex],
        ),
      ),
      floatingActionButton: _currentIndex == 0 || _currentIndex == 3
          ? FloatingActionButton(
              tooltip: 'إضافة عملية',
              onPressed: _onFabPressed,
              child: const Icon(Icons.add_rounded, size: 30),
            )
          : null,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: _openTab,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded),
            label: AppStrings.navHome,
          ),
          NavigationDestination(
            icon: Icon(Icons.pie_chart_outline_rounded),
            selectedIcon: Icon(Icons.pie_chart_rounded),
            label: AppStrings.navStats,
          ),
          NavigationDestination(
            icon: Icon(Icons.savings_outlined),
            selectedIcon: Icon(Icons.savings_rounded),
            label: AppStrings.navSavings,
          ),
          NavigationDestination(
            icon: Icon(Icons.calendar_month_outlined),
            selectedIcon: Icon(Icons.calendar_month_rounded),
            label: AppStrings.navMonthsShort,
          ),
          NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            selectedIcon: Icon(Icons.settings_rounded),
            label: AppStrings.navSettings,
          ),
        ],
      ),
    );
  }
}
