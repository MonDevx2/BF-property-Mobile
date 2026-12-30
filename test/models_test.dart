import 'package:bfproperty/models/auth_tokens.dart';
import 'package:bfproperty/models/paginated_response.dart';
import 'package:bfproperty/models/property_model.dart';
import 'package:bfproperty/models/search_filter.dart';
import 'package:bfproperty/models/user_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('UserModel parses JSON, serializes toJson, and copies fields', () {
    final user = UserModel.fromJson({
      'id': 'u-1',
      'email': 'demo@bf-property.com',
      'display_name': 'Demo User',
      'phone': '0812345678',
      'gender': 2,
      'birthday': '1995-05-01',
      'created_at': '2026-01-01T00:00:00Z',
      'favorite_ids': ['p-1', 'p-2'],
    });
    expect(user.id, 'u-1');
    expect(user.favoriteIds, ['p-1', 'p-2']);
    expect(user.toJson()['display_name'], 'Demo User');
    expect(user.copyWith(displayName: 'Updated').displayName, 'Updated');
  });

  test('PropertyModel handles integer coordinates safely and generates payload', () {
    final prop = PropertyModel.fromJson({
      'id': 'p-1',
      'owner_id': 'u-1',
      'slug': 'villa-chiang-mai',
      'name': 'Villa Chiang Mai',
      'property_type': 1,
      'status': 1,
      'price': 5000000,
      'property_size': 150,
      'price_per_unit': 33333,
      'family_size': 2,
      'bedrooms': 3,
      'bathrooms': 2,
      'floors': 2,
      'parking_spaces': 2,
      'detail': 'Nice house',
      'latitude': 18,
      'longitude': 99,
      'address': '123 Rd',
      'landmark': 'Mall',
      'sub_district': 'Suthep',
      'district': 'Mueang',
      'province': 'เชียงใหม่',
      'zip_code': '50200',
      'furniture': ['โซฟา'],
      'central_services': ['สระว่ายน้ำ'],
      'nearby_places': [
        {'name': 'MAYA', 'distance_meters': 800}
      ],
      'outside_images': [
        {'original': '/uploads/seed/singlehouse.jpg', 'thumbnail': '/uploads/seed/singlehouse.jpg'}
      ],
      'inside_images': [],
      'contact_email': 'demo@bf-property.com',
      'owner_name': 'Demo',
      'view_count': 42,
      'is_favorite': true,
      'created_at': '2026-01-01T00:00:00Z',
      'updated_at': '2026-01-01T00:00:00Z',
    });

    expect(prop.latitude, 18.0);
    expect(prop.longitude, 99.0);
    expect(prop.nearbyPlaces.first.distanceMeters, 800);
    expect(prop.toPayload()['province'], 'เชียงใหม่');
    expect(prop.copyWith(status: 3).status, 3);
  });

  test('SearchFilter omits null fields and includes active filters', () {
    final params = const SearchFilter(
      query: 'Nimman',
      propertyType: 3,
      province: 'เชียงใหม่',
      hasFurniture: true,
      sort: 'price_asc',
      page: 2,
    ).toQueryParams();
    expect(params['q'], 'Nimman');
    expect(params['property_type'], 3);
    expect(params['has_furniture'], true);
    expect(params.containsKey('min_price'), isFalse);
  });

  test('AuthTokens and PaginationMeta parse cleanly', () {
    final tokens = AuthTokens.fromJson({
      'access_token': 'acc',
      'refresh_token': 'ref',
      'expires_in': 3600,
      'user': {
        'id': 'u-1',
        'email': 'a@b.com',
        'display_name': 'Alice',
        'created_at': '2026-01-01T00:00:00Z',
      },
    });
    expect(tokens.accessToken, 'acc');
    expect(tokens.user.email, 'a@b.com');

    final meta = PaginationMeta.fromJson({
      'page': 2,
      'limit': 10,
      'total': 25,
      'total_pages': 3,
    });
    expect(meta.totalPages, 3);
  });
}
