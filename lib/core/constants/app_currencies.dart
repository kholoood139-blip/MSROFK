class AppCurrency {
  const AppCurrency({
    required this.code,
    required this.name,
    required this.symbol,
    this.decimalDigits = 0,
  });

  final String code;
  final String name;
  final String symbol;
  final int decimalDigits;

  static const AppCurrency defaultCurrency = AppCurrency(
    code: 'YER',
    name: 'الريال اليمني',
    symbol: 'ر.ي',
    decimalDigits: 0,
  );

  static const List<AppCurrency> supported = [
    defaultCurrency,
    AppCurrency(
      code: 'SAR',
      name: 'الريال السعودي',
      symbol: 'ر.س',
      decimalDigits: 2,
    ),
    AppCurrency(
      code: 'AED',
      name: 'الدرهم الإماراتي',
      symbol: 'د.إ',
      decimalDigits: 2,
    ),
    AppCurrency(
      code: 'QAR',
      name: 'الريال القطري',
      symbol: 'ر.ق',
      decimalDigits: 2,
    ),
    AppCurrency(
      code: 'KWD',
      name: 'الدينار الكويتي',
      symbol: 'د.ك',
      decimalDigits: 3,
    ),
    AppCurrency(
      code: 'OMR',
      name: 'الريال العُماني',
      symbol: 'ر.ع',
      decimalDigits: 3,
    ),
    AppCurrency(
      code: 'BHD',
      name: 'الدينار البحريني',
      symbol: 'د.ب',
      decimalDigits: 3,
    ),
    AppCurrency(
      code: 'JOD',
      name: 'الدينار الأردني',
      symbol: 'د.أ',
      decimalDigits: 3,
    ),
    AppCurrency(
      code: 'EGP',
      name: 'الجنيه المصري',
      symbol: 'ج.م',
      decimalDigits: 2,
    ),
    AppCurrency(
      code: 'USD',
      name: 'الدولار الأمريكي',
      symbol: r'$',
      decimalDigits: 2,
    ),
    AppCurrency(
      code: 'EUR',
      name: 'اليورو',
      symbol: '€',
      decimalDigits: 2,
    ),
  ];

  static AppCurrency fromCode(String? code) {
    if (code == null || code.isEmpty) {
      return defaultCurrency;
    }
    for (final currency in supported) {
      if (currency.code == code) {
        return currency;
      }
    }
    return defaultCurrency;
  }
}
