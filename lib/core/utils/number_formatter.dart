import 'package:intl/intl.dart';

/// Pure utility helpers for formatting calculator results, currency, and rates.
class NumberFormatter {
  NumberFormatter._();

  static final NumberFormat _decimalFormat =
      NumberFormat('#,##0.##########', 'en_US');
  static final NumberFormat _compactFormat = NumberFormat('#,##0.##', 'en_US');
  static final NumberFormat _currencyTwoDecimals =
      NumberFormat.currency(locale: 'en_US', symbol: r'$', decimalDigits: 2);
  static final NumberFormat _currencyZeroDecimals =
      NumberFormat.currency(locale: 'en_US', symbol: r'$', decimalDigits: 0);

  /// Formats a numeric calculation result cleanly without floating-point noise.
  static String formatResult(double value) {
    if (!value.isFinite) {
      return 'Error';
    }
    final normalized = value == 0 ? 0.0 : value;
    final absVal = normalized.abs();

    if (absVal >= 1e12 || (absVal > 0 && absVal < 1e-6)) {
      return _cleanScientific(normalized);
    }

    // Remove IEEE-754 representation artifacts such as 0.1 + 0.2 = 0.30000000000000004.
    final cleaned = double.parse(normalized.toStringAsPrecision(12));
    return _decimalFormat.format(cleaned == 0 ? 0.0 : cleaned);
  }

  /// Formats currency amounts with grouping separators.
  static String formatCurrency(double value, {int decimalDigits = 2}) {
    if (!value.isFinite) {
      return r'$0.00';
    }
    final normalized = value == 0 ? 0.0 : value;
    if (decimalDigits == 0) {
      return _currencyZeroDecimals.format(normalized);
    }
    if (decimalDigits == 2) {
      return _currencyTwoDecimals.format(normalized);
    }
    return NumberFormat.currency(
      locale: 'en_US',
      symbol: r'$',
      decimalDigits: decimalDigits,
    ).format(normalized);
  }

  /// Formats percentages and numeric rates cleanly (up to 2 decimals).
  static String formatCompact(double value) {
    if (!value.isFinite) {
      return '0';
    }
    final normalized = value == 0 ? 0.0 : value;
    return _compactFormat.format(normalized);
  }

  static String _cleanScientific(double value) {
    final exp = value.toStringAsExponential(6);
    final parts = exp.split('e');
    if (parts.length != 2) return exp;
    final mantissa =
        parts[0].replaceFirst(RegExp(r'0+$'), '').replaceFirst(RegExp(r'\.$'), '');
    return '${mantissa}e${parts[1]}';
  }
}
