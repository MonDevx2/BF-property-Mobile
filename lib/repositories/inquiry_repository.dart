import 'package:dio/dio.dart';

import '../core/network/api_client.dart';
import '../models/inquiry_model.dart';

class InquiryRepository {
  final ApiClient _client;

  InquiryRepository(this._client);

  Future<InquiryModel> submit({
    required String propertyId,
    required String name,
    required String email,
    required String phone,
    String message = '',
    String? preferredDate,
    String? preferredTime,
  }) async {
    try {
      final resp = await _client.dio.post('/properties/$propertyId/inquiries', data: {
        'name': name.trim(),
        'email': email.trim(),
        'phone': phone.trim(),
        'message': message.trim(),
        if (preferredDate != null && preferredDate.isNotEmpty) 'preferred_date': preferredDate,
        if (preferredTime != null && preferredTime.isNotEmpty) 'preferred_time': preferredTime,
      });
      return InquiryModel.fromJson(resp.data['data'] as Map<String, dynamic>);
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  Future<List<InquiryModel>> listForProperty(String propertyId) async {
    try {
      final resp = await _client.dio.get('/properties/$propertyId/inquiries');
      final list = resp.data['data'] as List<dynamic>;
      return list
          .map((e) => InquiryModel.fromJson(e as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  Future<MyInquiriesPayload> getMyInquiries() async {
    try {
      final resp = await _client.dio.get('/inquiries/mine');
      return MyInquiriesPayload.fromJson(resp.data['data'] as Map<String, dynamic>);
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  Future<List<InquiryReplyModel>> getReplies(String inquiryId) async {
    try {
      final resp = await _client.dio.get('/inquiries/$inquiryId/replies');
      return (resp.data['data'] as List<dynamic>)
          .map((e) => InquiryReplyModel.fromJson(e as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  Future<InquiryReplyModel> sendReply(String inquiryId, String message) async {
    try {
      final resp = await _client.dio.post('/inquiries/$inquiryId/replies', data: {
        'message': message.trim(),
      });
      return InquiryReplyModel.fromJson(resp.data['data'] as Map<String, dynamic>);
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  Future<void> updateAppointment(String inquiryId, String status) async {
    try {
      await _client.dio.patch('/inquiries/$inquiryId/appointment', data: {
        'appointment_status': status,
      });
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  Future<void> subscribeNewsletter(String email) async {
    try {
      await _client.dio.post('/subscriptions', data: {'email': email.trim()});
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }
}
