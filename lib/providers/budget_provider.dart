import 'package:flutter/foundation.dart';

import '../core/constants/app_currencies.dart';
import '../core/utils/formatters.dart';
import '../models/category_model.dart';
import '../models/month_end_summary_model.dart';
import '../models/monthly_budget_model.dart';
import '../models/monthly_summary_model.dart';
import '../models/savings_plan_model.dart';
import '../models/transaction_model.dart';
import '../repositories/budget_repository.dart';
import '../repositories/category_repository.dart';
import '../repositories/savings_repository.dart';
import '../repositories/transaction_repository.dart';
import '../services/notification_service.dart';

enum TransactionFilter { all, expense, income }

class BudgetProvider extends ChangeNotifier {
  BudgetProvider({
    BudgetRepository? budgetRepository,
    CategoryRepository? categoryRepository,
    TransactionRepository? transactionRepository,
    SavingsRepository? savingsRepository,
    NotificationService? notificationService,
  })  : _budgetRepo = budgetRepository ?? BudgetRepository(),
        _categoryRepo = categoryRepository ?? CategoryRepository(),
        _transactionRepo = transactionRepository ?? TransactionRepository(),
        _savingsRepo = savingsRepository ?? SavingsRepository(),
        _notifications = notificationService ?? NotificationService.instance;

  final BudgetRepository _budgetRepo;
  final CategoryRepository _categoryRepo;
  final TransactionRepository _transactionRepo;
  final SavingsRepository _savingsRepo;
  final NotificationService _notifications;

  bool _isLoading = false;
  String? _errorMessage;

  List<MonthlyBudgetModel> _allMonths = [];
  Map<int, MonthlySummaryModel> _monthSummaries = {};
  List<CategoryModel> _expenseCategories = [];
  List<CategoryModel> _incomeCategories = [];

  int _selectedYear = DateTime.now().year;
  int _selectedMonth = DateTime.now().month;
  int _currentYear = DateTime.now().year;
  int _currentMonth = DateTime.now().month;

  MonthlyBudgetModel? _activeMonth;
  List<TransactionModel> _transactions = [];
  MonthlySummaryModel _summary = MonthlySummaryModel.empty;
  SavingsSummaryModel _savingsSummary = SavingsSummaryModel.empty;
  TransactionFilter _filter = TransactionFilter.all;

  MonthEndSummaryModel? _pendingEndedMonthSummary;
  bool _needsNewMonthSetup = false;

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  List<MonthlyBudgetModel> get allMonths => _allMonths;
  Map<int, MonthlySummaryModel> get monthSummaries => _monthSummaries;
  List<CategoryModel> get expenseCategories => _expenseCategories;
  List<CategoryModel> get incomeCategories => _incomeCategories;
  int get selectedYear => _selectedYear;
  int get selectedMonth => _selectedMonth;
  int get currentYear => _currentYear;
  int get currentMonth => _currentMonth;
  MonthlyBudgetModel? get activeMonth => _activeMonth;
  List<TransactionModel> get transactions => _transactions;
  MonthlySummaryModel get summary => _summary;
  SavingsSummaryModel get savingsSummary => _savingsSummary;
  TransactionFilter get filter => _filter;
  MonthEndSummaryModel? get pendingEndedMonthSummary =>
      _pendingEndedMonthSummary;
  bool get needsNewMonthSetup => _needsNewMonthSetup;

  int get expenseCount => _transactions.where((t) => t.isExpense).length;
  int get incomeCount => _transactions.where((t) => t.isIncome).length;
  int get totalOperationsCount => _transactions.length;

  CategoryExpenseTotal? get topExpenseCategory {
    if (_summary.categoryTotals.isEmpty) return null;
    return _summary.categoryTotals.first;
  }

  /// Calculates average daily spending for the active month:
  /// - Current month: divides by elapsed days up to today (min 1).
  /// - Past month: divides by total days in that month.
  double get averageDailyExpense {
    if (_summary.totalExpenses <= 0) return 0;
    final now = DateTime.now();
    final isCurrentMonth =
        _selectedYear == now.year && _selectedMonth == now.month;
    final daysInMonth = DateTime(_selectedYear, _selectedMonth + 1, 0).day;
    final elapsedDays =
        isCurrentMonth ? now.day.clamp(1, daysInMonth) : daysInMonth;
    return _summary.totalExpenses / elapsedDays;
  }

  List<TransactionModel> get filteredTransactions {
    return switch (_filter) {
      TransactionFilter.all => _transactions,
      TransactionFilter.expense =>
        _transactions.where((t) => t.isExpense).toList(),
      TransactionFilter.income =>
        _transactions.where((t) => t.isIncome).toList(),
    };
  }

  List<TransactionModel> get recentTransactions {
    const maxItems = 8;
    if (_transactions.length <= maxItems) return _transactions;
    return _transactions.sublist(0, maxItems);
  }

  List<CategoryModel> categoriesFor(TransactionType type) {
    return type == TransactionType.expense
        ? _expenseCategories
        : _incomeCategories;
  }

  MonthlySummaryModel summaryForMonth(MonthlyBudgetModel month) {
    final cached = month.id != null ? _monthSummaries[month.id!] : null;
    if (cached != null) return cached;
    return MonthlySummaryModel(
      openingBalance: month.openingBalance,
      totalIncome: month.totalAdded,
      totalExpenses: month.totalExpenses,
      categoryTotals: const [],
    );
  }

  void setFilter(TransactionFilter value) {
    if (_filter == value) return;
    _filter = value;
    notifyListeners();
  }

  void clearError() {
    if (_errorMessage == null) return;
    _errorMessage = null;
    notifyListeners();
  }

  void clearPendingEndedMonthSummary() {
    if (_pendingEndedMonthSummary == null) return;
    _pendingEndedMonthSummary = null;
    notifyListeners();
  }

  void markNewMonthSetupHandled() {
    if (!_needsNewMonthSetup) return;
    _needsNewMonthSetup = false;
    notifyListeners();
  }

  /// Checks the current month cycle on app startup:
  /// 1. Closes any open previous month(s) and prepares `pendingEndedMonthSummary`.
  /// 2. Checks if the current month exists in SQLite.
  /// 3. If not, flags `needsNewMonthSetup = true` so the user is prompted to start it.
  /// 4. Schedules the end-of-month local notification when an active current month is open.
  Future<void> initialize({
    DateTime? referenceDate,
    AppCurrency? currency,
    bool scheduleNotifications = true,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    _pendingEndedMonthSummary = null;
    _needsNewMonthSetup = false;
    notifyListeners();

    try {
      await _loadCategories();

      final now = referenceDate ?? DateTime.now();
      _currentYear = now.year;
      _currentMonth = now.month;
      _selectedYear = now.year;
      _selectedMonth = now.month;

      // Step 1: Detect and close any open previous months.
      final openPreviousMonths = await _budgetRepo.getOpenPreviousMonths(
        currentYear: _currentYear,
        currentMonth: _currentMonth,
      );

      if (openPreviousMonths.isNotEmpty) {
        for (final prev in openPreviousMonths) {
          await _budgetRepo.setMonthClosed(month: prev, isClosed: true);
        }

        final mostRecentEnded = openPreviousMonths.first.copyWith(isClosed: true);
        _pendingEndedMonthSummary = await buildMonthEndSummary(mostRecentEnded);

        if (scheduleNotifications) {
          final activeCurrency = currency ?? AppCurrency.defaultCurrency;
          await _notifications.showMonthEndedNotification(
            monthName: AppFormatters.monthName(mostRecentEnded.month),
            remainingFormatted: AppFormatters.formatCurrency(
              _pendingEndedMonthSummary!.summary.availableBalance,
              activeCurrency,
            ),
          );
        }
      }

      // Step 2: Check for current month record in SQLite.
      _allMonths = await _budgetRepo.getAllMonths();
      final currentMonthRecord = await _budgetRepo.getMonthByYearMonth(
        _currentYear,
        _currentMonth,
      );

      if (currentMonthRecord != null) {
        _activeMonth = currentMonthRecord;
        _needsNewMonthSetup = false;
        if (scheduleNotifications && !currentMonthRecord.isClosed) {
          await _notifications.scheduleMonthEndNotification(
            year: currentMonthRecord.year,
            month: currentMonthRecord.month,
          );
        }
      } else {
        _activeMonth = null;
        _needsNewMonthSetup = true;
      }

      await _refreshAllMonthSummaries();
      await _refreshActiveMonthData();
    } catch (error) {
      _errorMessage = 'تعذر تحميل البيانات المحلية. يرجى المحاولة مجددًا.';
      debugPrint('BudgetProvider initialize error: $error');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<MonthEndSummaryModel> buildMonthEndSummary(
    MonthlyBudgetModel month,
  ) async {
    final monthId = month.id;
    if (monthId == null) {
      return MonthEndSummaryModel(
        month: month,
        summary: MonthlySummaryModel.empty,
        expenseCount: 0,
        incomeCount: 0,
      );
    }

    final results = await Future.wait<Object>([
      _transactionRepo.getMonthlySummary(monthId: monthId),
      _transactionRepo.getTransactionsByMonth(monthId),
    ]);
    final summary = results[0] as MonthlySummaryModel;
    final txs = results[1] as List<TransactionModel>;

    return MonthEndSummaryModel(
      month: month,
      summary: summary,
      expenseCount: txs.where((t) => t.isExpense).length,
      incomeCount: txs.where((t) => t.isIncome).length,
    );
  }

  Future<void> _loadCategories() async {
    _expenseCategories =
        await _categoryRepo.getCategories(type: TransactionType.expense);
    _incomeCategories =
        await _categoryRepo.getCategories(type: TransactionType.income);
  }

  Future<bool> addCustomCategory({
    required String name,
    required TransactionType type,
  }) async {
    _errorMessage = null;
    try {
      await _categoryRepo.addCategory(name: name, type: type);
      await _loadCategories();
      notifyListeners();
      return true;
    } catch (error) {
      _errorMessage = 'تعذر إضافة التصنيف (قد يكون موجودًا مسبقًا).';
      debugPrint('BudgetProvider addCustomCategory error: $error');
      notifyListeners();
      return false;
    }
  }

  Future<void> selectMonth(int year, int month) async {
    _selectedYear = year;
    _selectedMonth = month;
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _activeMonth = await _budgetRepo.getMonthByYearMonth(year, month);
      await _refreshActiveMonthData();
    } catch (error) {
      _errorMessage = 'تعذر فتح بيانات الشهر المحدد.';
      debugPrint('BudgetProvider selectMonth error: $error');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> monthExistsFor(int year, int month) async {
    final existing = await _budgetRepo.getMonthByYearMonth(year, month);
    return existing != null;
  }

  Future<MonthlySummaryModel> getMonthSummary(int monthId) {
    return _transactionRepo.getMonthlySummary(monthId: monthId);
  }

  Future<List<TransactionModel>> getMonthTransactions(int monthId) {
    return _transactionRepo.getTransactionsByMonth(monthId);
  }

  Future<MonthlySummaryModel?> getSummaryForPreviousMonth(
    int year,
    int month,
  ) async {
    final prevDate = DateTime(year, month - 1);
    final prevMonth = await _budgetRepo.getMonthByYearMonth(
      prevDate.year,
      prevDate.month,
    );
    if (prevMonth == null || prevMonth.id == null) return null;
    return _transactionRepo.getMonthlySummary(monthId: prevMonth.id!);
  }

  /// Starts a new month cycle without deleting any previous month's data.
  Future<bool> startNewMonth({
    required int year,
    required int month,
    required double openingBalance,
    bool scheduleNotifications = true,
  }) async {
    _errorMessage = null;
    try {
      final existing = await _budgetRepo.getMonthByYearMonth(year, month);
      if (existing != null) {
        _errorMessage = 'يوجد بالفعل ميزانية مسجلة لهذا الشهر.';
        notifyListeners();
        return false;
      }

      // Close any earlier still-open months without deleting their data.
      final earlierOpen = await _budgetRepo.getOpenPreviousMonths(
        currentYear: year,
        currentMonth: month,
      );
      for (final prev in earlierOpen) {
        await _budgetRepo.setMonthClosed(month: prev, isClosed: true);
      }

      final created = await _budgetRepo.createMonth(
        year: year,
        month: month,
        openingBalance: openingBalance,
      );

      _allMonths = await _budgetRepo.getAllMonths();
      _selectedYear = year;
      _selectedMonth = month;
      _activeMonth = created;
      _needsNewMonthSetup = false;
      _pendingEndedMonthSummary = null;

      await _refreshAllMonthSummaries();
      await _refreshActiveMonthData();

      if (scheduleNotifications) {
        await _notifications.scheduleMonthEndNotification(
          year: year,
          month: month,
        );
      }

      notifyListeners();
      return true;
    } on ArgumentError catch (error) {
      _errorMessage = error.message?.toString() ?? 'قيمة غير صالحة.';
      notifyListeners();
      return false;
    } catch (error) {
      _errorMessage = 'حدث خطأ أثناء إنشاء الشهر الجديد.';
      debugPrint('BudgetProvider startNewMonth error: $error');
      notifyListeners();
      return false;
    }
  }

  Future<bool> updateOpeningBalance({
    required double openingBalance,
  }) async {
    final currentMonth = _activeMonth;
    if (currentMonth == null) return false;

    _errorMessage = null;
    try {
      final updated = await _budgetRepo.updateOpeningBalance(
        month: currentMonth,
        openingBalance: openingBalance,
      );
      _activeMonth = updated;
      _allMonths = await _budgetRepo.getAllMonths();
      await _refreshAllMonthSummaries();
      await _refreshActiveMonthData();
      notifyListeners();
      return true;
    } on ArgumentError catch (error) {
      _errorMessage = error.message?.toString() ?? 'قيمة غير صالحة.';
      notifyListeners();
      return false;
    } catch (error) {
      _errorMessage = 'تعذر تحديث رصيد بداية الشهر.';
      debugPrint('BudgetProvider updateOpeningBalance error: $error');
      notifyListeners();
      return false;
    }
  }

  Future<bool> deleteMonth(int monthId) async {
    _errorMessage = null;
    try {
      await _budgetRepo.deleteMonth(monthId);
      _allMonths = await _budgetRepo.getAllMonths();
      _monthSummaries.remove(monthId);

      if (_activeMonth?.id == monthId) {
        final currentRecord = await _budgetRepo.getMonthByYearMonth(
          _currentYear,
          _currentMonth,
        );
        if (currentRecord != null) {
          _activeMonth = currentRecord;
          _selectedYear = currentRecord.year;
          _selectedMonth = currentRecord.month;
        } else if (_allMonths.isNotEmpty) {
          _activeMonth = _allMonths.first;
          _selectedYear = _activeMonth!.year;
          _selectedMonth = _activeMonth!.month;
        } else {
          _activeMonth = null;
          _selectedYear = _currentYear;
          _selectedMonth = _currentMonth;
          _needsNewMonthSetup = true;
        }
      }

      await _refreshAllMonthSummaries();
      await _refreshActiveMonthData();
      notifyListeners();
      return true;
    } catch (error) {
      _errorMessage = 'تعذر حذف بيانات الشهر.';
      debugPrint('BudgetProvider deleteMonth error: $error');
      notifyListeners();
      return false;
    }
  }

  Future<bool> deleteAllData() async {
    _errorMessage = null;
    try {
      await _budgetRepo.deleteAllData();
      _allMonths = [];
      _monthSummaries = {};
      _activeMonth = null;
      _transactions = [];
      _summary = MonthlySummaryModel.empty;
      _savingsSummary = SavingsSummaryModel.empty;
      _pendingEndedMonthSummary = null;
      _needsNewMonthSetup = true;
      _selectedYear = _currentYear;
      _selectedMonth = _currentMonth;
      notifyListeners();
      return true;
    } catch (error) {
      _errorMessage = 'تعذر حذف جميع البيانات.';
      debugPrint('BudgetProvider deleteAllData error: $error');
      notifyListeners();
      return false;
    }
  }

  Future<bool> addTransaction({
    required TransactionType type,
    required double amount,
    required String category,
    String? description,
    required DateTime date,
    required bool checkLowBalanceAlert,
    required int lowBalanceThresholdPercent,
    required AppCurrency currency,
    Future<void> Function(int year, int month)? onHighSpendingAlertSent,
  }) async {
    final currentMonth = _activeMonth;
    if (currentMonth == null || currentMonth.id == null) {
      _errorMessage = 'يرجى بدء ميزانية الشهر أولًا قبل تسجيل العمليات.';
      notifyListeners();
      return false;
    }

    _errorMessage = null;
    final previousBalance = _summary.availableBalance;
    final previousTotalFunds = _summary.totalFunds;

    try {
      await _transactionRepo.insertTransaction(
        monthId: currentMonth.id!,
        type: type,
        amount: amount,
        category: category,
        description: description,
        date: date,
      );

      await _refreshActiveMonthData();
      notifyListeners();

      if (type == TransactionType.expense && checkLowBalanceAlert) {
        final sent = await _maybeNotifyLowBalance(
          previousBalance: previousBalance,
          previousTotalFunds: previousTotalFunds,
          thresholdPercent: lowBalanceThresholdPercent,
          currency: currency,
        );
        if (sent && onHighSpendingAlertSent != null) {
          await onHighSpendingAlertSent(currentMonth.year, currentMonth.month);
        }
      }

      return true;
    } on ArgumentError catch (error) {
      _errorMessage = error.message?.toString() ?? 'يرجى التحقق من المدخلات.';
      notifyListeners();
      return false;
    } catch (error) {
      _errorMessage = 'تعذر حفظ العملية. يرجى المحاولة مرة أخرى.';
      debugPrint('BudgetProvider addTransaction error: $error');
      notifyListeners();
      return false;
    }
  }

  Future<bool> updateTransaction({
    required TransactionModel transaction,
    required bool checkLowBalanceAlert,
    required int lowBalanceThresholdPercent,
    required AppCurrency currency,
    Future<void> Function(int year, int month)? onHighSpendingAlertSent,
  }) async {
    _errorMessage = null;
    final previousBalance = _summary.availableBalance;
    final previousTotalFunds = _summary.totalFunds;
    final currentMonth = _activeMonth;

    try {
      await _transactionRepo.updateTransaction(transaction);
      await _refreshAllMonthSummaries();
      await _refreshActiveMonthData();
      notifyListeners();

      if (transaction.isExpense && checkLowBalanceAlert) {
        final sent = await _maybeNotifyLowBalance(
          previousBalance: previousBalance,
          previousTotalFunds: previousTotalFunds,
          thresholdPercent: lowBalanceThresholdPercent,
          currency: currency,
        );
        if (sent &&
            currentMonth != null &&
            onHighSpendingAlertSent != null) {
          await onHighSpendingAlertSent(currentMonth.year, currentMonth.month);
        }
      }
      return true;
    } on ArgumentError catch (error) {
      _errorMessage = error.message?.toString() ?? 'يرجى التحقق من المدخلات.';
      notifyListeners();
      return false;
    } catch (error) {
      _errorMessage = 'تعذر تعديل العملية.';
      debugPrint('BudgetProvider updateTransaction error: $error');
      notifyListeners();
      return false;
    }
  }

  Future<bool> deleteTransaction(int transactionId) async {
    _errorMessage = null;
    try {
      await _transactionRepo.deleteTransaction(transactionId);
      await _refreshAllMonthSummaries();
      await _refreshActiveMonthData();
      notifyListeners();
      return true;
    } catch (error) {
      _errorMessage = 'تعذر حذف العملية.';
      debugPrint('BudgetProvider deleteTransaction error: $error');
      notifyListeners();
      return false;
    }
  }

  Future<void> _refreshAllMonthSummaries() async {
    final nextSummaries = <int, MonthlySummaryModel>{};
    for (final month in _allMonths) {
      if (month.id != null) {
        nextSummaries[month.id!] =
            await _transactionRepo.getMonthlySummary(monthId: month.id!);
      }
    }
    _monthSummaries = nextSummaries;
  }

  Future<bool> setSavingsGoal({
    required double targetAmount,
    bool isSuggested = false,
  }) async {
    final currentMonth = _activeMonth;
    if (currentMonth == null || currentMonth.id == null) {
      _errorMessage = 'يرجى بدء ميزانية الشهر أولًا.';
      notifyListeners();
      return false;
    }

    _errorMessage = null;
    try {
      await _savingsRepo.upsertPlan(
        monthId: currentMonth.id!,
        targetAmount: targetAmount,
        isSuggested: isSuggested,
      );
      _savingsSummary = await _savingsRepo.getSavingsSummary(currentMonth.id!);
      notifyListeners();
      return true;
    } on ArgumentError catch (error) {
      _errorMessage = error.message?.toString() ?? 'قيمة غير صالحة.';
      notifyListeners();
      return false;
    } catch (error) {
      _errorMessage = 'تعذر حفظ هدف الادخار.';
      debugPrint('BudgetProvider setSavingsGoal error: $error');
      notifyListeners();
      return false;
    }
  }

  Future<bool> addSavingsEntry({
    required double amount,
    String? note,
    required DateTime date,
    required bool deductFromBalance,
    bool checkGoalReachedAlert = false,
    Future<void> Function(int year, int month)? onGoalReachedAlertSent,
  }) async {
    final currentMonth = _activeMonth;
    if (currentMonth == null || currentMonth.id == null) {
      _errorMessage = 'يرجى بدء ميزانية الشهر أولًا.';
      notifyListeners();
      return false;
    }

    _errorMessage = null;
    final wasGoalReached = _savingsSummary.isGoalReached;
    try {
      await _savingsRepo.addEntry(
        monthId: currentMonth.id!,
        amount: amount,
        note: note,
        date: date,
        deductFromBalance: deductFromBalance,
      );
      await _refreshAllMonthSummaries();
      await _refreshActiveMonthData();
      notifyListeners();

      if (!wasGoalReached &&
          _savingsSummary.isGoalReached &&
          checkGoalReachedAlert) {
        await _notifications.showSavingsGoalReachedNotification();
        if (onGoalReachedAlertSent != null) {
          await onGoalReachedAlertSent(currentMonth.year, currentMonth.month);
        }
      }

      return true;
    } on ArgumentError catch (error) {
      _errorMessage = error.message?.toString() ?? 'قيمة غير صالحة.';
      notifyListeners();
      return false;
    } catch (error) {
      _errorMessage = 'تعذر تسجيل مبلغ الادخار.';
      debugPrint('BudgetProvider addSavingsEntry error: $error');
      notifyListeners();
      return false;
    }
  }

  Future<bool> deleteSavingsEntry(int entryId) async {
    _errorMessage = null;
    try {
      await _savingsRepo.deleteEntry(entryId);
      await _refreshAllMonthSummaries();
      await _refreshActiveMonthData();
      notifyListeners();
      return true;
    } catch (error) {
      _errorMessage = 'تعذر حذف عملية الادخار.';
      debugPrint('BudgetProvider deleteSavingsEntry error: $error');
      notifyListeners();
      return false;
    }
  }

  Future<void> _refreshActiveMonthData() async {
    final currentMonth = _activeMonth;
    if (currentMonth == null || currentMonth.id == null) {
      _transactions = [];
      _summary = MonthlySummaryModel.empty;
      _savingsSummary = SavingsSummaryModel.empty;
      return;
    }

    final refreshedMonth = await _budgetRepo.getMonthById(currentMonth.id!);
    if (refreshedMonth != null) {
      _activeMonth = refreshedMonth;
    }
    _allMonths = await _budgetRepo.getAllMonths();

    final results = await Future.wait<Object>([
      _transactionRepo.getTransactionsByMonth(currentMonth.id!),
      _transactionRepo.getMonthlySummary(monthId: currentMonth.id!),
      _savingsRepo.getSavingsSummary(currentMonth.id!),
    ]);

    _transactions = results[0] as List<TransactionModel>;
    _summary = results[1] as MonthlySummaryModel;
    _savingsSummary = results[2] as SavingsSummaryModel;
    _monthSummaries[currentMonth.id!] = _summary;
  }

  Future<bool> _maybeNotifyLowBalance({
    required double previousBalance,
    required double previousTotalFunds,
    required int thresholdPercent,
    required AppCurrency currency,
  }) async {
    final totalFunds = _summary.totalFunds;
    if (totalFunds <= 0) return false;

    final thresholdAmount = totalFunds * (thresholdPercent / 100);
    final newBalance = _summary.availableBalance;
    final previousThresholdAmount =
        previousTotalFunds * (thresholdPercent / 100);

    final crossedNegative = previousBalance >= 0 && newBalance < 0;
    final crossedLow = previousBalance > previousThresholdAmount &&
        newBalance <= thresholdAmount &&
        newBalance >= 0;

    if (crossedNegative || crossedLow) {
      await _notifications.showLowBalanceAlert(
        formattedBalance: AppFormatters.formatCurrency(newBalance, currency),
        isNegative: crossedNegative,
      );
      return true;
    }
    return false;
  }
}
