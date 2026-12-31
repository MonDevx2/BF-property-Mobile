import 'dart:async';

import 'package:dio/dio.dart';

import '../../repositories/token_storage.dart';
import '../config/app_config.dart';

class ApiException implements Exception {
  final int statusCode;
  final String code;
  final String message;

  const ApiException({
    required this.statusCode,
    required this.code,
    required this.message,
  });

  factory ApiException.fromDioError(DioException err) {
    final status = err.response?.statusCode ?? 0;
    final data = err.response?.data;
    if (data is Map && data['error'] is Map) {
      final body = data['error'] as Map;
      return ApiException(
        statusCode: status,
        code: body['code']?.toString() ?? 'API_ERROR',
        message: body['message']?.toString() ?? err.message ?? 'Request failed',
      );
    }
    return ApiException(
      statusCode: status,
      code: 'NETWORK_ERROR',
      message: err.message ?? 'Network connection failed',
    );
  }

  @override
  String toString() => message;
}

class ApiClient {
  final Dio dio;
  final TokenStorage tokenStorage;
  Completer<String?>? _refreshCompleter;

  static bool isSameApiOrigin(RequestOptions options) {
    final base = Uri.tryParse(AppConfig.apiBaseUrl);
    final reqUri = Uri.tryParse(options.path);
    if (reqUri == null || !reqUri.hasScheme) {
      // Relative path uses Dio baseUrl (same origin).
      return true;
    }
    if (base == null) return false;
    return reqUri.scheme == base.scheme &&
        reqUri.host == base.host &&
        reqUri.port == base.port;
  }

  ApiClient({
    required this.tokenStorage,
    Dio? dio,
  }) : dio = dio ??
            Dio(
              BaseOptions(
                baseUrl: AppConfig.apiV1Url,
                connectTimeout: const Duration(seconds: 12),
                receiveTimeout: const Duration(seconds: 15),
                headers: {'Accept': 'application/json'},
              ),
            ) {
    this.dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          if (isSameApiOrigin(options)) {
            final token = await tokenStorage.readAccessToken();
            if (token != null && token.isNotEmpty) {
              options.headers['Authorization'] = 'Bearer $token';
            }
          }
          handler.next(options);
        },
        onError: (err, handler) async {
          final req = err.requestOptions;
          final isAuthPath = req.path.contains('/auth/login') ||
              req.path.contains('/auth/register') ||
              req.path.contains('/auth/refresh');
          if (err.response?.statusCode == 401 && !isAuthPath && isSameApiOrigin(req)) {
            final newAccess = await _refreshAccessToken();
            if (newAccess != null && newAccess.isNotEmpty) {
              req.headers['Authorization'] = 'Bearer $newAccess';
              // A form can only be read once, so the second try sends a copy
              final form = req.data;
              if (form is FormData) req.data = form.clone();
              try {
                final retry = await this.dio.fetch(req);
                handler.resolve(retry);
                return;
              } catch (_) {
                // Fall through to original error handler
              }
            }
          }
          handler.next(err);
        },
      ),
    );
  }

  Future<String?> _refreshAccessToken() async {
    if (_refreshCompleter != null) {
      return _refreshCompleter!.future;
    }
    final refreshToken = await tokenStorage.readRefreshToken();
    if (refreshToken == null || refreshToken.isEmpty) {
      return null;
    }

    final completer = Completer<String?>();
    _refreshCompleter = completer;
    try {
      final refreshDio = Dio(
        BaseOptions(
          baseUrl: AppConfig.apiV1Url,
          connectTimeout: const Duration(seconds: 10),
          receiveTimeout: const Duration(seconds: 12),
        ),
      );
      final resp = await refreshDio.post(
        '/auth/refresh',
        data: {'refresh_token': refreshToken},
      );
      final payload = resp.data['data'] as Map<String, dynamic>;
      final newAccess = payload['access_token'] as String;
      final newRefresh = payload['refresh_token'] as String;
      await tokenStorage.saveTokens(
        accessToken: newAccess,
        refreshToken: newRefresh,
      );
      completer.complete(newAccess);
      return newAccess;
    } catch (_) {
      await tokenStorage.clear();
      completer.complete(null);
      return null;
    } finally {
      _refreshCompleter = null;
    }
  }
}
