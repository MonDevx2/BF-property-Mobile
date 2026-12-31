import 'package:dio/dio.dart';

import '../core/network/api_client.dart';
import '../models/paginated_response.dart';
import '../models/property_model.dart';
import '../models/search_filter.dart';

class PropertyRepository {
  final ApiClient _client;

  PropertyRepository(this._client);

  Future<List<PropertyModel>> fetchRecommended({int limit = 8}) async {
    try {
      final resp = await _client.dio.get(
        '/properties/recommended',
        queryParameters: {'limit': limit},
      );
      final list = resp.data['data'] as List<dynamic>;
      return list
          .map((e) => PropertyModel.fromJson(e as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  Future<PaginatedResponse<PropertyModel>> search(SearchFilter filter) async {
    try {
      final resp = await _client.dio.get(
        '/properties',
        queryParameters: filter.toQueryParams(),
      );
      final list = (resp.data['data'] as List<dynamic>)
          .map((e) => PropertyModel.fromJson(e as Map<String, dynamic>))
          .toList();
      final meta = PaginationMeta.fromJson(resp.data['meta'] as Map<String, dynamic>);
      return PaginatedResponse(data: list, meta: meta);
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  Future<PaginatedResponse<PropertyModel>> fetchMine({
    String? query,
    int? status,
    int page = 1,
    int limit = 50,
  }) async {
    try {
      final resp = await _client.dio.get(
        '/properties/mine',
        queryParameters: {
          if (query != null && query.trim().isNotEmpty) 'q': query.trim(),
          if (status != null) 'status': status,
          'page': page,
          'limit': limit,
        },
      );
      final list = (resp.data['data'] as List<dynamic>)
          .map((e) => PropertyModel.fromJson(e as Map<String, dynamic>))
          .toList();
      final meta = PaginationMeta.fromJson(resp.data['meta'] as Map<String, dynamic>);
      return PaginatedResponse(data: list, meta: meta);
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  Future<PropertyModel> getDetail(String idOrSlug) async {
    try {
      final resp = await _client.dio.get('/properties/$idOrSlug');
      return PropertyModel.fromJson(resp.data['data'] as Map<String, dynamic>);
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  Future<PropertyModel> create(Map<String, dynamic> payload) async {
    try {
      final resp = await _client.dio.post('/properties', data: payload);
      return PropertyModel.fromJson(resp.data['data'] as Map<String, dynamic>);
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  Future<PropertyModel> update(String id, Map<String, dynamic> payload) async {
    try {
      final resp = await _client.dio.put('/properties/$id', data: payload);
      return PropertyModel.fromJson(resp.data['data'] as Map<String, dynamic>);
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  Future<PropertyModel> updateStatus(String id, int status) async {
    try {
      final resp = await _client.dio.patch(
        '/properties/$id/status',
        data: {'status': status},
      );
      return PropertyModel.fromJson(resp.data['data'] as Map<String, dynamic>);
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  /// The owner's answer to "is this still available?".
  Future<PropertyModel> confirmAvailable(String id) async {
    try {
      final resp = await _client.dio.post('/properties/$id/still-available');
      return PropertyModel.fromJson(resp.data['data'] as Map<String, dynamic>);
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  Future<void> delete(String id) async {
    try {
      await _client.dio.delete('/properties/$id');
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  Future<List<ImageItem>> uploadImages(
    List<String> filePaths, {
    String category = 'outside',
  }) async {
    try {
      final form = FormData();
      for (final path in filePaths) {
        form.files.add(MapEntry('files', await MultipartFile.fromFile(path)));
      }
      final resp = await _client.dio.post(
        '/uploads/images',
        queryParameters: {'category': category},
        data: form,
      );
      final urls = resp.data['data']['urls'] as List<dynamic>;
      return urls
          .map((e) => ImageItem.fromJson(e as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  Future<Map<String, dynamic>> getOwnerAnalytics() async {
    try {
      final resp = await _client.dio.get('/properties/mine/analytics');
      return Map<String, dynamic>.from(resp.data['data'] as Map);
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  Future<void> reportProperty({
    required String propertyId,
    required String reason,
    String details = '',
  }) async {
    try {
      await _client.dio.post('/properties/$propertyId/report', data: {
        'reason': reason,
        'details': details.trim(),
      });
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  Future<int?> recordShare(String propertyId, String channel) async {
    try {
      final resp = await _client.dio.post(
        '/properties/$propertyId/share',
        data: {'channel': channel},
      );
      return (resp.data['data']?['share_count'] as num?)?.toInt();
    } catch (_) {
      return null;
    }
  }
}
