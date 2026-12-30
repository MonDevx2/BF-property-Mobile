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

  Future<List<TransitStation>> listTransitStations() async {
    try {
      final resp = await _client.dio.get('/reference/transit-stations');
      return (resp.data['data'] as List<dynamic>? ?? const [])
          .map((e) => TransitStation.fromJson(e as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  Future<List<PriceHistoryPoint>> getPriceHistory(String idOrSlug) async {
    try {
      final resp = await _client.dio.get('/properties/$idOrSlug/price-history');
      return (resp.data['data'] as List<dynamic>? ?? const [])
          .map((e) => PriceHistoryPoint.fromJson(e as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  Future<List<PropertyModel>> listSimilarProperties(String idOrSlug, {int limit = 4}) async {
    try {
      final resp = await _client.dio.get(
        '/properties/$idOrSlug/similar',
        queryParameters: {'limit': limit},
      );
      return (resp.data['data'] as List<dynamic>? ?? const [])
          .map((e) => PropertyModel.fromJson(e as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  Future<AgentReviewsResponse> listAgentReviews(String agentId) async {
    try {
      final resp = await _client.dio.get('/agents/$agentId/reviews');
      return AgentReviewsResponse.fromJson(resp.data['data'] as Map<String, dynamic>);
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  Future<AgentReview> upsertAgentReview(
    String agentId, {
    required int rating,
    required String comment,
    String? propertyId,
  }) async {
    try {
      final resp = await _client.dio.post(
        '/agents/$agentId/reviews',
        data: {
          'rating': rating,
          'comment': comment,
          if (propertyId != null && propertyId.isNotEmpty) 'property_id': propertyId,
        },
      );
      return AgentReview.fromJson(resp.data['data'] as Map<String, dynamic>);
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  Future<List<AgentLead>> listCrmLeads({String? stage}) async {
    try {
      final resp = await _client.dio.get(
        '/crm/leads',
        queryParameters: {
          if (stage != null && stage.isNotEmpty) 'stage': stage,
        },
      );
      return (resp.data['data'] as List<dynamic>? ?? const [])
          .map((e) => AgentLead.fromJson(e as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  Future<AgentLead> createCrmLead({
    required String contactName,
    String? contactPhone,
    String? contactEmail,
    String stage = 'new',
    int? budget,
    String? notes,
    String? nextFollowUp,
    String? propertyId,
  }) async {
    try {
      final resp = await _client.dio.post(
        '/crm/leads',
        data: {
          'contact_name': contactName,
          if (contactPhone != null && contactPhone.isNotEmpty) 'contact_phone': contactPhone,
          if (contactEmail != null && contactEmail.isNotEmpty) 'contact_email': contactEmail,
          'stage': stage,
          if (budget != null) 'budget': budget,
          if (notes != null && notes.isNotEmpty) 'notes': notes,
          if (nextFollowUp != null && nextFollowUp.isNotEmpty) 'next_follow_up': nextFollowUp,
          if (propertyId != null && propertyId.isNotEmpty) 'property_id': propertyId,
        },
      );
      return AgentLead.fromJson(resp.data['data'] as Map<String, dynamic>);
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  Future<AgentLead> updateCrmLeadStage(String id, String stage) async {
    try {
      final resp = await _client.dio.patch(
        '/crm/leads/$id',
        data: {'stage': stage},
      );
      return AgentLead.fromJson(resp.data['data'] as Map<String, dynamic>);
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  Future<void> deleteCrmLead(String id) async {
    try {
      await _client.dio.delete('/crm/leads/$id');
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  Future<List<CalendarEventItem>> listCrmCalendar() async {
    try {
      final resp = await _client.dio.get('/crm/calendar');
      return (resp.data['data'] as List<dynamic>? ?? const [])
          .map((e) => CalendarEventItem.fromJson(e as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  Future<String> exportCrmCalendarIcs() async {
    try {
      final resp = await _client.dio.get<String>(
        '/crm/calendar.ics',
        options: Options(responseType: ResponseType.plain),
      );
      return resp.data ?? '';
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }
}
