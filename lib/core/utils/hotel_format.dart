import 'dart:math';

import 'package:intl/intl.dart';

const _months = {
  'th': ['ม.ค.', 'ก.พ.', 'มี.ค.', 'เม.ย.', 'พ.ค.', 'มิ.ย.', 'ก.ค.', 'ส.ค.', 'ก.ย.', 'ต.ค.', 'พ.ย.', 'ธ.ค.'],
  'en': ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'],
};

/// The hotel's clock, wherever the phone is. Thailand has no daylight saving time.
DateTime _atHotel(DateTime moment) => moment.toUtc().add(const Duration(hours: 7));

String dayKey(DateTime day) =>
    '${day.year}-${'${day.month}'.padLeft(2, '0')}-${'${day.day}'.padLeft(2, '0')}';

DateTime parseDay(String day) => DateTime.parse('${day}T00:00:00Z');

String todayAtHotel([DateTime? now]) => dayKey(_atHotel(now ?? DateTime.now()));

String addDays(String day, int days) => dayKey(parseDay(day).add(Duration(days: days)));

String _formatDate(DateTime d, String lang) {
  if (lang == 'zh') return '${d.year}年${d.month}月${d.day}日';
  final month = (_months[lang] ?? _months['en']!)[d.month - 1];
  // Thai dates use the Buddhist year
  return '${d.day} $month ${lang == 'th' ? d.year + 543 : d.year}';
}

String formatDay(String day, String lang) => _formatDate(parseDay(day), lang);

String formatMoment(String iso, String lang) {
  final d = _atHotel(DateTime.parse(iso));
  return '${_formatDate(d, lang)} ${'${d.hour}'.padLeft(2, '0')}:${'${d.minute}'.padLeft(2, '0')}';
}

/// What the hotel charges, to the satang. Payments are always in baht.
String formatBaht(double amount) =>
    '฿${NumberFormat(amount == amount.roundToDouble() ? '#,##0' : '#,##0.00', 'en_US').format(amount)}';

/// 30.0 reads as "30", and 12.5 stays "12.5".
String formatNumber(double value) =>
    value == value.roundToDouble() ? value.toStringAsFixed(0) : value.toString();

/// A random (version 4) UUID.
String newUuid() {
  final random = Random.secure();
  final b = List<int>.generate(16, (_) => random.nextInt(256));
  b[6] = (b[6] & 0x0f) | 0x40;
  b[8] = (b[8] & 0x3f) | 0x80;
  final hex = b.map((x) => x.toRadixString(16).padLeft(2, '0')).join();
  return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-${hex.substring(12, 16)}-'
      '${hex.substring(16, 20)}-${hex.substring(20)}';
}
