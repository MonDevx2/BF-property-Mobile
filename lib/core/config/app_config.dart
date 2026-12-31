import 'package:flutter/foundation.dart';

class AppConfig {
  AppConfig._();

  static const String _envBaseUrl = String.fromEnvironment('API_BASE_URL');
  static const String _envWebBaseUrl = String.fromEnvironment('WEB_BASE_URL');

  /// Shown on the contact screen when the build has one.
  static const String supportEmail = String.fromEnvironment('SUPPORT_EMAIL');

  static String get apiBaseUrl {
    if (_envBaseUrl.isNotEmpty) {
      return _envBaseUrl.replaceAll(RegExp(r'/$'), '');
    }
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:8080';
    }
    return 'http://localhost:8080';
  }

  static String get webBaseUrl {
    if (_envWebBaseUrl.isNotEmpty) {
      return _envWebBaseUrl.replaceAll(RegExp(r'/$'), '');
    }
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:3000';
    }
    return 'http://localhost:3000';
  }

  static String propertyShareUrl(String slug) =>
      '$webBaseUrl/properties/${Uri.encodeComponent(slug)}';

  static String propertyOgImageUrl(String slug) =>
      '$webBaseUrl/properties/${Uri.encodeComponent(slug)}/opengraph-image';

  static String agentShareUrl(String agentId) =>
      '$webBaseUrl/agents/${Uri.encodeComponent(agentId)}';

  static String agentOgImageUrl(String agentId) =>
      '$webBaseUrl/agents/${Uri.encodeComponent(agentId)}/opengraph-image';

  static String get privacyUrl => '$webBaseUrl/privacy';

  static String get apiV1Url => '$apiBaseUrl/api/v1';

  static String get apiWsUrl => wsUrlFor(apiBaseUrl);

  /// Keeps the path of the base address: behind BF-API-GATEWAY it ends with /property.
  static String wsUrlFor(String baseUrl) {
    final uri = Uri.parse(baseUrl);
    final wsScheme = uri.scheme == 'https' ? 'wss' : 'ws';
    return uri.replace(scheme: wsScheme, path: '${uri.path}/api/v1/chat/ws').toString();
  }

  static String resolveImageUrl(String? path) {
    if (path == null) return '';
    final trimmed = path.trim();
    if (trimmed.isEmpty || trimmed.length > 500) return '';
    if (RegExp(r'[\x00-\x20<>"\\]').hasMatch(trimmed)) return '';

    final lower = trimmed.toLowerCase();
    if (lower.startsWith('javascript:') ||
        lower.startsWith('data:') ||
        lower.startsWith('file:') ||
        lower.startsWith('vbscript:')) {
      return '';
    }

    if (trimmed.startsWith('/uploads/')) {
      final rel = trimmed.substring('/uploads/'.length);
      if (rel.isEmpty ||
          rel.startsWith('/') ||
          rel.contains('..') ||
          rel.contains('?') ||
          rel.contains('#')) {
        return '';
      }
      final parts = rel.split('/');
      if (parts.length != 2 ||
          !RegExp(r'^(outside|inside|avatars|seed|chat)$').hasMatch(parts[0]) ||
          !RegExp(r'^[a-zA-Z0-9._-]+$').hasMatch(parts[1])) {
        return '';
      }
      return '$apiBaseUrl$trimmed';
    }

    final uri = Uri.tryParse(trimmed);
    if (uri == null || !uri.hasScheme) return '';
    if (uri.scheme == 'https') {
      return trimmed;
    }
    if (uri.scheme == 'http' &&
        (uri.host == 'localhost' || uri.host == '127.0.0.1' || uri.host == '10.0.2.2')) {
      return trimmed;
    }
    return '';
  }

  static bool isSafeExternalHttps(String? url) {
    if (url == null) return false;
    final trimmed = url.trim();
    if (trimmed.isEmpty || trimmed.length > 500) return false;
    if (RegExp(r'[\x00-\x20<>"\\]').hasMatch(trimmed)) return false;
    final uri = Uri.tryParse(trimmed);
    if (uri == null || uri.scheme != 'https') return false;
    if (uri.host.isEmpty || !uri.host.contains('.')) return false;
    if (uri.userInfo.isNotEmpty) return false;
    return true;
  }
}
