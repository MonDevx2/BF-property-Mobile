import 'package:dio/dio.dart';

import '../core/network/api_client.dart';
import '../models/user_model.dart';

class UserRepository {
  final ApiClient _client;

  UserRepository(this._client);

  Future<UserModel> getMe() async {
    try {
      final resp = await _client.dio.get('/users/me');
      return UserModel.fromJson(resp.data['data'] as Map<String, dynamic>);
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  Future<UserModel> updateProfile({
    required String displayName,
    String? phone,
    int? gender,
    String? birthday,
  }) async {
    try {
      final resp = await _client.dio.put('/users/me', data: {
        'display_name': displayName.trim(),
        'phone': (phone?.trim().isEmpty ?? true) ? null : phone!.trim(),
        'gender': gender,
        'birthday': (birthday?.trim().isEmpty ?? true) ? null : birthday!.trim(),
      });
      return UserModel.fromJson(resp.data['data'] as Map<String, dynamic>);
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  /// The language of the mails and alerts that this account gets.
  Future<void> setLocale(String code) async {
    try {
      await _client.dio.put('/users/me/locale', data: {'locale': code});
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  Future<UserModel> uploadAvatar(String filePath) async {
    try {
      final form = FormData.fromMap({
        'file': await MultipartFile.fromFile(filePath),
      });
      final resp = await _client.dio.post('/users/me/avatar', data: form);
      return UserModel.fromJson(resp.data['data'] as Map<String, dynamic>);
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }
}
