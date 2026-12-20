class AppStrings {
  const AppStrings._();

  static const String appName = 'مصروفك';
  static const String appTagline = 'إدارة مصروفاتك وميزانيتك الشهرية بذكاء وبساطة';

  // Navigation
  static const String navHome = 'الرئيسية';
  static const String navStats = 'الإحصائيات';
  static const String navSavings = 'ادخاري';
  static const String navMonthsHistory = 'الأشهر السابقة';
  static const String navMonthsShort = 'السجل';
  static const String navSettings = 'الإعدادات';

  // Savings plan
  static const String savingsPlanTitle = 'خطة ادخاري';
  static const String savingsMonthlyIncome = 'الدخل الشهري';
  static const String savingsMonthlyGoal = 'هدف الادخار الشهري';
  static const String savingsSavedSoFar = 'المبلغ المدخر حاليًا';
  static const String savingsRate = 'نسبة الادخار';
  static const String savingsSpendingAboveAverageAlert =
      'إنفاقك هذا الشهر أعلى من متوسطك المعتاد.';

  // Dashboard labels
  static const String remainingBalance = 'الرصيد المتبقي';
  static const String monthStartBalance = 'رصيد بداية الشهر';
  static const String additions = 'الإضافات';
  static const String totalExpenses = 'إجمالي المصروفات';
  static const String totalIncome = 'إجمالي الدخل';
  static const String monthTransactionsTitle = 'مصروفات الشهر';
  static const String availableBalance = 'الرصيد المتاح';

  // Actions
  static const String addExpense = 'إضافة مصروف';
  static const String addAmount = 'إضافة مبلغ';
  static const String editExpense = 'تعديل المصروف';
  static const String editIncome = 'تعديل المبلغ';
  static const String transactionDetails = 'تفاصيل العملية';
  static const String startNewMonth = 'بدء شهر جديد';
  static const String editOpeningBalance = 'تعديل رصيد بداية الشهر';
  static const String save = 'حفظ';
  static const String add = 'إضافة';
  static const String cancel = 'إلغاء';
  static const String delete = 'حذف';
  static const String edit = 'تعديل';
  static const String confirm = 'تأكيد';
  static const String viewAll = 'عرض الكل';

  // Transaction types
  static const String typeIncome = 'دخل';
  static const String typeExpense = 'مصروف';

  // Filters
  static const String filterAll = 'الكل';
  static const String filterExpenses = 'المصروفات';
  static const String filterIncome = 'الإضافات';

  // Empty & status messages
  static const String noBudgetTitle = 'ابدأ ميزانيتك الشهرية';
  static const String noBudgetSubtitle =
      'حدد المبلغ الموجود معك في بداية الشهر لتتبع المصروفات والإضافات وتحديث الرصيد المتبقي فورًا.';
  static const String noTransactionsYet =
      'لا توجد عمليات مسجلة في هذا الشهر حتى الآن';
  static const String noExpensesForChart =
      'سجّل مصروفات لعرض التوزيع البياني حسب التصنيف';
  static const String noMonthsHistoryYet = 'لا توجد أشهر مسجلة في السجل بعد';
  static const String offlineBanner =
      'يعمل بدون إنترنت — جميع بياناتك محفوظة محليًا على جهازك';
  static const String noDescription = 'لا يوجد وصف';

  // Month cycle & confirmations
  static const String viewMonthDetails = 'عرض تفاصيل الشهر';
  static const String startTheNewMonth = 'بدء الشهر الجديد';
  static const String deleteThisMonthData = 'حذف بيانات هذا الشهر';
  static const String deleteMonthConfirmMessage =
      'هل أنت متأكد؟ سيتم حذف جميع عمليات هذا الشهر ولا يمكن التراجع عن هذا الإجراء.';
  static const String deleteTransactionTitle = 'حذف العملية';
  static const String deleteTransactionMessage =
      'هل أنت متأكد من حذف هذه العملية؟ سيتم إعادة حساب الرصيد المتبقي فورًا من قاعدة البيانات.';
  static const String deleteMonthData = 'حذف بيانات شهر';
  static const String deleteAllData = 'حذف جميع بيانات التطبيق';
  static const String deleteAllConfirmWord = 'حذف';

  // Settings
  static const String settingsCurrency = 'العملة';
  static const String settingsNotifications = 'الإشعارات';
  static const String settingsAi = 'إعدادات الذكاء الاصطناعي';
  static const String settingsData = 'إدارة البيانات';
  static const String settingsAppearance = 'المظهر';
  static const String settingsDailyReminder = 'تذكير يومي بتسجيل المصروفات';
  static const String settingsReminderTime = 'وقت التذكير اليومي';
  static const String settingsLowBalanceAlert = 'تنبيه انخفاض الرصيد';
  static const String settingsTestNotification = 'إرسال تنبيه تجريبي';
  static const String settingsAbout = 'حول التطبيق';
  static const String settingsVersion = 'الإصدار 1.0.0';
}
