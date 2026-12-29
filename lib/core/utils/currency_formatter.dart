import 'package:intl/intl.dart';

class CurrencyFormatter {
  CurrencyFormatter._();

  static const Map<String, double> rates = {
    'THB': 1.0,
    'USD': 0.029,
    'CNY': 0.21,
  };

  static const Map<String, String> symbols = {
    'THB': '฿',
    'USD': r'$',
    'CNY': '¥',
  };

  static double convert(num thbAmount, String currency) {
    if (thbAmount < 0 || thbAmount.isNaN || thbAmount.isInfinite) return 0;
    return thbAmount * (rates[currency] ?? 1.0);
  }

  static String format(num thbAmount, String currency) {
    final val = convert(thbAmount, currency).round();
    final sym = symbols[currency] ?? '฿';
    return '$sym${NumberFormat('#,##0', 'en_US').format(val)}';
  }

  static String formatCompact(num thbAmount, String currency) {
    final val = convert(thbAmount, currency);
    final sym = symbols[currency] ?? '฿';
    if (val >= 1000000) return '$sym${(val / 1000000).toStringAsFixed(2)}M';
    if (val >= 1000) return '$sym${(val / 1000).toStringAsFixed(0)}K';
    return '$sym${val.round()}';
  }
}
