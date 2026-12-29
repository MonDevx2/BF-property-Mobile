import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/exchange_rates.dart';
import 'core_providers.dart';

class ExchangeRatesNotifier extends AsyncNotifier<ExchangeRates> {
  @override
  Future<ExchangeRates> build() => _fetch(force: false);

  Future<ExchangeRates> _fetch({required bool force}) async {
    try {
      final api = ref.read(apiClientProvider);
      final res = await api.dio.get(
        '/reference/exchange-rates',
        queryParameters: force ? {'refresh': true} : null,
      );
      final data = res.data;
      if (data is Map && data['data'] is Map) {
        return ExchangeRates.fromJson(
          Map<String, dynamic>.from(data['data'] as Map),
        );
      }
      return ExchangeRates.fallback();
    } catch (_) {
      return state.value ?? ExchangeRates.fallback();
    }
  }

  Future<ExchangeRates> refresh({bool force = true}) async {
    final prev = state.value ?? ExchangeRates.fallback();
    state = AsyncData(prev);
    final next = await _fetch(force: force);
    state = AsyncData(next);
    return next;
  }
}

final exchangeRatesProvider =
    AsyncNotifierProvider<ExchangeRatesNotifier, ExchangeRates>(
  ExchangeRatesNotifier.new,
);

final currentRatesMapProvider = Provider<Map<String, double>>((ref) {
  final asyncRates = ref.watch(exchangeRatesProvider);
  return (asyncRates.value ?? ExchangeRates.fallback()).rates;
});
