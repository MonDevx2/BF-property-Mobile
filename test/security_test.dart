import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:bfproperty/core/config/app_config.dart';
import 'package:bfproperty/core/network/api_client.dart';
import 'package:bfproperty/repositories/token_storage.dart';

class _MemoryTokenStorage implements TokenStorage {
  String? _access;
  String? _refresh;

  @override
  Future<void> clear() async {
    _access = null;
    _refresh = null;
  }

  @override
  Future<String?> readAccessToken() async => _access;

  @override
  Future<String?> readRefreshToken() async => _refresh;

  @override
  Future<void> saveTokens({required String accessToken, required String refreshToken}) async {
    _access = accessToken;
    _refresh = refreshToken;
  }
}

void main() {
  test('AppConfig.resolveImageUrl blocks dangerous schemes and traversal', () {
    expect(AppConfig.resolveImageUrl('javascript:alert(1)'), isEmpty);
    expect(AppConfig.resolveImageUrl('data:image/svg+xml,<svg/>'), isEmpty);
    expect(AppConfig.resolveImageUrl('file:///etc/passwd'), isEmpty);
    expect(AppConfig.resolveImageUrl('/uploads//etc/passwd'), isEmpty);
    expect(AppConfig.resolveImageUrl('/uploads/outside/../seed/house.jpg'), isEmpty);
    expect(AppConfig.resolveImageUrl('http://evil.example/a.jpg'), isEmpty);

    expect(
      AppConfig.resolveImageUrl('/uploads/outside/abc.jpg'),
      '${AppConfig.apiBaseUrl}/uploads/outside/abc.jpg',
    );
    expect(
      AppConfig.resolveImageUrl('https://cdn.example.com/house.jpg'),
      'https://cdn.example.com/house.jpg',
    );
  });

  test('ApiClient.isSameApiOrigin prevents leaking Bearer tokens to foreign hosts', () {
    expect(ApiClient.isSameApiOrigin(RequestOptions(path: '/users/me')), isTrue);
    expect(
      ApiClient.isSameApiOrigin(RequestOptions(path: '${AppConfig.apiV1Url}/users/me')),
      isTrue,
    );
    expect(
      ApiClient.isSameApiOrigin(RequestOptions(path: 'https://evil.example/steal')),
      isFalse,
    );
  });

  test('TokenStorage saves, reads, and clears tokens cleanly', () async {
    final storage = _MemoryTokenStorage();
    await storage.saveTokens(accessToken: 'acc-1', refreshToken: 'ref-1');
    expect(await storage.readAccessToken(), 'acc-1');
    expect(await storage.readRefreshToken(), 'ref-1');
    await storage.clear();
    expect(await storage.readAccessToken(), isNull);
    expect(await storage.readRefreshToken(), isNull);
  });
}
