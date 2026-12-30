import 'package:dio/dio.dart';

import '../core/network/api_client.dart';
import '../models/engagement_models.dart';

class AdminRepository {
  final ApiClient _client;

  AdminRepository(this._client);

  Future<AdminOverviewModel> overview() async {
    try {
      final resp = await _client.dio.get('/admin/overview');
      return AdminOverviewModel.fromJson(resp.data['data'] as Map<String, dynamic>);
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  Future<List<AdminPropertyModel>> listProperties() async {
    try {
      final resp = await _client.dio.get('/admin/properties', queryParameters: {'limit': 50});
      return (resp.data['data'] as List<dynamic>)
          .map((e) => AdminPropertyModel.fromJson(e as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  Future<void> verifyProperty(String id, bool isVerified) async {
    try {
      await _client.dio.patch('/admin/properties/$id/verify', data: {'is_verified': isVerified});
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  Future<void> deleteProperty(String id) async {
    try {
      await _client.dio.delete('/admin/properties/$id');
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  Future<List<AdminReportModel>> listReports() async {
    try {
      final resp = await _client.dio.get('/admin/reports');
      return (resp.data['data'] as List<dynamic>)
          .map((e) => AdminReportModel.fromJson(e as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  Future<void> updateReport(String id, String status) async {
    try {
      await _client.dio.patch('/admin/reports/$id', data: {'status': status});
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  Future<List<AdminUserModel>> listUsers() async {
    try {
      final resp = await _client.dio.get('/admin/users', queryParameters: {'limit': 50});
      return (resp.data['data'] as List<dynamic>)
          .map((e) => AdminUserModel.fromJson(e as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  Future<void> updateSettings({
    required bool maintenance,
    required bool announcementActive,
    String? announcementText,
  }) async {
    try {
      await _client.dio.put('/admin/system/settings', data: {
        'maintenance': maintenance,
        'announcement_active': announcementActive,
        'announcement_text': announcementText,
      });
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  Future<List<Map<String, dynamic>>> listBankRates() async {
    try {
      final resp = await _client.dio.get('/admin/bank-rates');
      return (resp.data['data'] as List<dynamic>? ?? const [])
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  Future<void> createBankRate(Map<String, dynamic> payload) async {
    try {
      await _client.dio.post('/admin/bank-rates', data: payload);
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  Future<void> updateBankRate(String id, Map<String, dynamic> payload) async {
    try {
      await _client.dio.put('/admin/bank-rates/$id', data: payload);
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  Future<void> deleteBankRate(String id) async {
    try {
      await _client.dio.delete('/admin/bank-rates/$id');
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }
}
