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
  bool _isRefreshing = false;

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
          final token = await tokenStorage.readAccessToken();
          if (token != null && token.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $token';
          }
          handler.next(options);
        },
        onError: (err, handler) async {
          final req = err.requestOptions;
          final isAuthPath = req.path.contains('/auth/login') ||
              req.path.contains('/auth/register') ||
              req.path.contains('/auth/refresh');
          if (err.response?.statusCode == 401 && !isAuthPath && !_isRefreshing) {
            final refreshToken = await tokenStorage.readRefreshToken();
            if (refreshToken != null && refreshToken.isNotEmpty) {
              _isRefreshing = true;
              try {
                final refreshDio = Dio(BaseOptions(baseUrl: AppConfig.apiV1Url));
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
                req.headers['Authorization'] = 'Bearer $newAccess';
                final retry = await this.dio.fetch(req);
                handler.resolve(retry);
                return;
              } catch (_) {
                await tokenStorage.clear();
              } finally {
                _isRefreshing = false;
              }
            }
          }
          handler.next(err);
        },
      ),
    );
  }
}
