import 'package:dio/dio.dart';

import '../core/network/api_client.dart';
import '../models/growth_models.dart';
import '../models/property_model.dart';

class GrowthRepository {
  final ApiClient _client;

  GrowthRepository(this._client);

  Future<List<AgentSummary>> listAgents() async {
    try {
      final resp = await _client.dio.get('/agents');
      return (resp.data['data'] as List<dynamic>? ?? const [])
          .map((e) => AgentSummary.fromJson(e as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  Future<AgentProfileResponse> getAgentProfile(String id) async {
    try {
      final resp = await _client.dio.get('/agents/$id');
      return AgentProfileResponse.fromJson(resp.data['data'] as Map<String, dynamic>);
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  Future<MarketStatsModel> getMarketStats(String idOrSlug) async {
    try {
      final resp = await _client.dio.get('/properties/$idOrSlug/market-stats');
      return MarketStatsModel.fromJson(resp.data['data'] as Map<String, dynamic>);
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  Future<PriceEstimateModel> estimatePrice({
    required String province,
    String district = '',
    required int propertyType,
    String listingIntent = 'sale',
    required double propertySize,
  }) async {
    try {
      final resp = await _client.dio.get(
        '/reference/price-estimate',
        queryParameters: {
          'province': province,
          'district': district,
          'property_type': propertyType,
          'listing_intent': listingIntent,
          'property_size': propertySize,
        },
      );
      return PriceEstimateModel.fromJson(resp.data['data'] as Map<String, dynamic>);
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  Future<PropertyModel> boostProperty(
    String propertyId, {
    required bool isFeatured,
    int days = 7,
  }) async {
    try {
      final resp = await _client.dio.post(
        '/properties/$propertyId/boost',
        data: {'is_featured': isFeatured, 'days': days},
      );
      return PropertyModel.fromJson(resp.data['data'] as Map<String, dynamic>);
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  Future<List<BankInterestRate>> listBankRates() async {
    try {
      final resp = await _client.dio.get('/reference/bank-rates');
      return (resp.data['data'] as List<dynamic>? ?? const [])
          .map((e) => BankInterestRate.fromJson(e as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }
}
