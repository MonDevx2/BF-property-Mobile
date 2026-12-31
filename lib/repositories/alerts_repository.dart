import 'package:dio/dio.dart';

import '../core/network/api_client.dart';
import '../models/engagement_models.dart';
import '../models/growth_models.dart';

class AlertsRepository {
  final ApiClient _client;

  AlertsRepository(this._client);

  Future<List<SavedSearchModel>> listSavedSearches() async {
    try {
      final resp = await _client.dio.get('/saved-searches');
      return (resp.data['data'] as List<dynamic>)
          .map((e) => SavedSearchModel.fromJson(e as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  Future<SavedSearchModel> createSavedSearch({
    required String name,
    required Map<String, dynamic> filters,
  }) async {
    try {
      final resp = await _client.dio.post('/saved-searches', data: {
        'name': name.trim(),
        'filters': filters,
        'notify_email': true,
      });
      return SavedSearchModel.fromJson(resp.data['data'] as Map<String, dynamic>);
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  Future<void> deleteSavedSearch(String id) async {
    try {
      await _client.dio.delete('/saved-searches/$id');
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  Future<NotificationsPayload> listNotifications() async {
    try {
      final resp = await _client.dio.get('/notifications');
      return NotificationsPayload.fromJson(resp.data['data'] as Map<String, dynamic>);
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  Future<void> markRead(String id) async {
    try {
      await _client.dio.patch('/notifications/$id/read');
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  Future<void> markAllRead() async {
    try {
      await _client.dio.post('/notifications/read-all');
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  /// False on a server without a Firebase account, and on versions from before push alerts.
  Future<bool> canPushToPhones() async {
    try {
      final resp = await _client.dio.get('/notifications/push-config');
      return resp.data['data']?['mobile'] as bool? ?? false;
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) return false;
      throw ApiException.fromDioError(e);
    }
  }

  Future<List<PushSubscriptionModel>> listPushDevices() async {
    try {
      final resp = await _client.dio.get('/notifications/devices');
      return (resp.data['data'] as List<dynamic>? ?? const [])
          .map((e) => PushSubscriptionModel.fromJson(e as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  Future<PushSubscriptionModel> registerPushDevice({
    required String platform,
    required String endpointOrToken,
  }) async {
    try {
      final resp = await _client.dio.post('/notifications/devices', data: {
        'platform': platform,
        'endpoint_or_token': endpointOrToken,
      });
      return PushSubscriptionModel.fromJson(resp.data['data'] as Map<String, dynamic>);
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  Future<void> deletePushDevice(String id) async {
    try {
      await _client.dio.delete('/notifications/devices/$id');
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }
}
