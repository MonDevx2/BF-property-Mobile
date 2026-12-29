class ExchangeRates {
  final String base;
  final Map<String, double> rates;
  final Map<String, double> thbPerUnit;
  final String source;
  final bool isLive;
  final DateTime? updatedAt;

  const ExchangeRates({
    required this.base,
    required this.rates,
    required this.thbPerUnit,
    required this.source,
    required this.isLive,
    this.updatedAt,
  });

  factory ExchangeRates.fallback() {
    return const ExchangeRates(
      base: 'THB',
      rates: {'THB': 1.0, 'USD': 0.0294, 'CNY': 0.206},
      thbPerUnit: {'THB': 1.0, 'USD': 34.0136, 'CNY': 4.8544},
      source: 'fallback',
      isLive: false,
    );
  }

  factory ExchangeRates.fromJson(Map<String, dynamic> json) {
    Map<String, double> parseMap(dynamic raw, Map<String, double> fallback) {
      if (raw is! Map) return Map<String, double>.from(fallback);
      final out = Map<String, double>.from(fallback);
      raw.forEach((k, v) {
        if (v is num && v.isFinite && v > 0) {
          out[k.toString().toUpperCase()] = v.toDouble();
        }
      });
      out['THB'] = 1.0;
      return out;
    }

    final fb = ExchangeRates.fallback();
    final rates = parseMap(json['rates'], fb.rates);
    final thbPerUnit = parseMap(json['thb_per_unit'], {
      'THB': 1.0,
      'USD': rates['USD']! > 0 ? 1.0 / rates['USD']! : 34.0136,
      'CNY': rates['CNY']! > 0 ? 1.0 / rates['CNY']! : 4.8544,
    });

    return ExchangeRates(
      base: (json['base'] as String?) ?? 'THB',
      rates: rates,
      thbPerUnit: thbPerUnit,
      source: (json['source'] as String?) ?? 'fallback',
      isLive: (json['is_live'] as bool?) ?? false,
      updatedAt: json['updated_at'] is String
          ? DateTime.tryParse(json['updated_at'] as String)
          : null,
    );
  }

  String rateLine(String code) {
    final upper = code.toUpperCase();
    final val = thbPerUnit[upper] ?? (rates[upper] != null && rates[upper]! > 0 ? 1.0 / rates[upper]! : 0);
    if (upper == 'THB' || val <= 0) return '1 THB = ฿1.00';
    return '1 $upper = ฿${val.toStringAsFixed(2)}';
  }
}
