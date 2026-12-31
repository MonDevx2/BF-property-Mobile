import 'package:dio/dio.dart';

import '../core/network/api_client.dart';
import '../models/auth_tokens.dart';
import '../models/user_model.dart';
import 'token_storage.dart';

class AuthRepository {
  final ApiClient _client;
  final TokenStorage _tokens;

  AuthRepository(this._client, this._tokens);

  Future<AuthTokens> login({required String email, required String password}) async {
    try {
      final resp = await _client.dio.post('/auth/login', data: {
        'email': email.trim(),
        'password': password,
      });
      final tokens = AuthTokens.fromJson(resp.data['data'] as Map<String, dynamic>);
      await _tokens.saveTokens(
        accessToken: tokens.accessToken,
        refreshToken: tokens.refreshToken,
      );
      return tokens;
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  Future<AuthTokens> register({
    required String displayName,
    required String email,
    required String password,
  }) async {
    try {
      final resp = await _client.dio.post('/auth/register', data: {
        'display_name': displayName.trim(),
        'email': email.trim(),
        'password': password,
      });
      final tokens = AuthTokens.fromJson(resp.data['data'] as Map<String, dynamic>);
      await _tokens.saveTokens(
        accessToken: tokens.accessToken,
        refreshToken: tokens.refreshToken,
      );
      return tokens;
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  Future<UserModel?> restoreSession() async {
    final access = await _tokens.readAccessToken();
    if (access == null || access.isEmpty) return null;
    try {
      final resp = await _client.dio.get('/users/me');
      return UserModel.fromJson(resp.data['data'] as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  Future<void> logout() async {
    final refresh = await _tokens.readRefreshToken();
    try {
      await _client.dio.post('/auth/logout', data: {
        if (refresh != null) 'refresh_token': refresh,
      });
    } catch (_) {
      // ignore network error on logout
    } finally {
      await _tokens.clear();
    }
  }

  Future<String?> forgotPassword(String email) async {
    try {
      final resp = await _client.dio.post('/auth/forgot-password', data: {
        'email': email.trim(),
      });
      return resp.data['data']?['reset_token'] as String?;
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  Future<void> resetPassword({required String token, required String newPassword}) async {
    try {
      await _client.dio.post('/auth/reset-password', data: {
        'token': token.trim(),
        'new_password': newPassword,
      });
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    try {
      await _client.dio.put('/auth/change-password', data: {
        'current_password': currentPassword,
        'new_password': newPassword,
      });
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  /// Deletes the signed-in account for good, and signs this phone out.
  Future<void> deleteAccount(String password) async {
    try {
      await _client.dio.post('/auth/delete-account', data: {'password': password});
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
    await _tokens.clear();
  }

  Future<String?> requestEmailVerification() async {
    try {
      final resp = await _client.dio.post('/auth/request-email-verification');
      return resp.data['data']?['verification_token'] as String?;
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  Future<void> verifyEmail(String token) async {
    try {
      await _client.dio.post('/auth/verify-email', data: {'token': token.trim()});
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }
}
