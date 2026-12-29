import 'package:dio/dio.dart';

import '../core/network/api_client.dart';
import '../models/paginated_response.dart';
import '../models/property_model.dart';

class FavoriteRepository {
  final ApiClient _client;

  FavoriteRepository(this._client);

  Future<PaginatedResponse<PropertyModel>> fetchFavorites({
    int page = 1,
    int limit = 50,
  }) async {
    try {
      final resp = await _client.dio.get(
        '/favorites',
        queryParameters: {'page': page, 'limit': limit},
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

  Future<void> add(String propertyId) async {
    try {
      await _client.dio.post('/favorites/$propertyId');
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  Future<void> remove(String propertyId) async {
    try {
      await _client.dio.delete('/favorites/$propertyId');
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }
}
