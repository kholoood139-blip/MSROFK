import 'package:intl/intl.dart';

import '../constants/app_currencies.dart';

class AppFormatters {
  const AppFormatters._();

  static const List<String> _arabicMonths = [
    'يناير',
    'فبراير',
    'مارس',
    'أبريل',
    'مايو',
    'يونيو',
    'يوليو',
    'أغسطس',
    'سبتمبر',
    'أكتوبر',
    'نوفمبر',
    'ديسمبر',
  ];

  /// Formats a monetary amount using Western Arabic digits (0-9) for clarity
  /// across Arabic locales, paired with the selected currency symbol.
  static String formatCurrency(
    double amount,
    AppCurrency currency, {
    bool showSign = false,
  }) {
    final isNegative = amount < 0;
    final absValue = amount.abs();
    final hasFraction = absValue != absValue.truncateToDouble();
    final decimals =
        hasFraction ? currency.decimalDigits.clamp(2, 3) : 0;

    final formatter = NumberFormat.currency(
      locale: 'en_US',
      symbol: '',
      decimalDigits: decimals,
    );
    final formattedNumber = formatter.format(absValue).trim();

    final String sign;
    if (isNegative) {
      sign = '-';
    } else if (showSign && amount > 0) {
      sign = '+';
    } else {
      sign = '';
    }

    return '$sign$formattedNumber ${currency.symbol}';
  }

  /// Formats a number cleanly for charts and compact labels.
  static String formatCompact(double value) {
    final formatter = NumberFormat.compact(locale: 'en_US');
    return formatter.format(value);
  }

  /// Formats a percentage value like `42%`.
  static String formatPercent(double ratio) {
    final clamped = ratio.isNaN || ratio.isInfinite ? 0.0 : ratio;
    return '${(clamped * 100).toStringAsFixed(0)}%';
  }

  /// Returns an Arabic month-year title, e.g. `ديسمبر 2026`.
  static String formatMonthYear(int year, int month) {
    final safeMonth = month.clamp(1, 12);
    return '${_arabicMonths[safeMonth - 1]} $year';
  }

  /// Returns Arabic month name only.
  static String monthName(int month) {
    final safeMonth = month.clamp(1, 12);
    return _arabicMonths[safeMonth - 1];
  }

  /// Formats a date in clear Arabic, e.g. `20 ديسمبر 2026`.
  static String formatDate(DateTime date) {
    return '${date.day} ${_arabicMonths[date.month - 1]} ${date.year}';
  }

  /// Formats a short date for charts or compact headers, e.g. `20/12`.
  static String formatShortDate(DateTime date) {
    return '${date.day}/${date.month}';
  }

  /// Formats a DateTime time-of-day in 12-hour Arabic format.
  static String formatTimeOfDay(int hour, int minute) {
    final period = hour < 12 ? 'صباحًا' : 'مساءً';
    final displayHour = hour % 12 == 0 ? 12 : hour % 12;
    final displayMinute = minute.toString().padLeft(2, '0');
    return '$displayHour:$displayMinute $period';
  }

  /// Parses an Arabic/English numeric text input safely into a double.
  /// Handles Eastern Arabic digits (٠-٩), commas, and Arabic decimal separators.
  static double? parseAmount(String raw) {
    if (raw.trim().isEmpty) return null;
    const easternDigits = '٠١٢٣٤٥٦٧٨٩';
    const persianDigits = '۰۱۲۳۴۵۶۷۸۹';

    final buffer = StringBuffer();
    for (final rune in raw.trim().runes) {
      final char = String.fromCharCode(rune);
      final eIndex = easternDigits.indexOf(char);
      final pIndex = persianDigits.indexOf(char);
      if (eIndex != -1) {
        buffer.write(eIndex);
      } else if (pIndex != -1) {
        buffer.write(pIndex);
      } else if (char == '٫' || char == '،') {
        buffer.write(char == '٫' ? '.' : '');
      } else if (char == ',' || char == ' ') {
        continue;
      } else {
        buffer.write(char);
      }
    }

    return double.tryParse(buffer.toString());
  }
}
