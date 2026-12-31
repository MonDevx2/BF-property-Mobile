import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/network/api_client.dart';
import '../models/growth_models.dart';
import '../models/property_model.dart';
import '../repositories/admin_repository.dart';
import '../repositories/alerts_repository.dart';
import '../repositories/auth_repository.dart';
import '../repositories/chat_repository.dart';
import '../repositories/favorite_repository.dart';
import '../repositories/growth_repository.dart';
import '../repositories/hotel_repository.dart';
import '../repositories/inquiry_repository.dart';
import '../repositories/property_repository.dart';
import '../repositories/token_storage.dart';
import '../repositories/user_repository.dart';

final sharedPrefsProvider = Provider<SharedPreferences>(
  (ref) => throw UnimplementedError('Override sharedPrefsProvider in main()'),
);

final tokenStorageProvider = Provider<TokenStorage>(
  (ref) => const SecureTokenStorage(),
);

final apiClientProvider = Provider<ApiClient>(
  (ref) => ApiClient(tokenStorage: ref.watch(tokenStorageProvider)),
);

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => AuthRepository(
    ref.watch(apiClientProvider),
    ref.watch(tokenStorageProvider),
  ),
);

final userRepositoryProvider = Provider<UserRepository>(
  (ref) => UserRepository(ref.watch(apiClientProvider)),
);

final propertyRepositoryProvider = Provider<PropertyRepository>(
  (ref) => PropertyRepository(ref.watch(apiClientProvider)),
);

final favoriteRepositoryProvider = Provider<FavoriteRepository>(
  (ref) => FavoriteRepository(ref.watch(apiClientProvider)),
);

final inquiryRepositoryProvider = Provider<InquiryRepository>(
  (ref) => InquiryRepository(ref.watch(apiClientProvider)),
);

final alertsRepositoryProvider = Provider<AlertsRepository>(
  (ref) => AlertsRepository(ref.watch(apiClientProvider)),
);

final adminRepositoryProvider = Provider<AdminRepository>(
  (ref) => AdminRepository(ref.watch(apiClientProvider)),
);

final chatRepositoryProvider = Provider<ChatRepository>(
  (ref) => ChatRepository(ref.watch(apiClientProvider)),
);

final growthRepositoryProvider = Provider<GrowthRepository>(
  (ref) => GrowthRepository(ref.watch(apiClientProvider)),
);

final hotelRepositoryProvider = Provider<HotelRepository>(
  (ref) => HotelRepository(ref.watch(apiClientProvider)),
);

final bankRatesProvider = FutureProvider<List<BankInterestRate>>(
  (ref) => ref.watch(growthRepositoryProvider).listBankRates(),
);

final transitStationsProvider = FutureProvider<List<TransitStation>>(
  (ref) => ref.watch(growthRepositoryProvider).listTransitStations(),
);

class RecentlyViewedItem {
  final String id;
  final String slug;
  final String name;
  final String province;
  final String district;
  final int price;
  final String listingIntent;
  final String imageUrl;

  const RecentlyViewedItem({
    required this.id,
    required this.slug,
    required this.name,
    required this.province,
    required this.district,
    required this.price,
    required this.listingIntent,
    required this.imageUrl,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'slug': slug,
        'name': name,
        'province': province,
        'district': district,
        'price': price,
        'listing_intent': listingIntent,
        'image_url': imageUrl,
      };

  factory RecentlyViewedItem.fromJson(Map<String, dynamic> json) => RecentlyViewedItem(
        id: json['id'] as String? ?? '',
        slug: json['slug'] as String? ?? '',
        name: json['name'] as String? ?? '',
        province: json['province'] as String? ?? '',
        district: json['district'] as String? ?? '',
        price: (json['price'] as num?)?.toInt() ?? 0,
        listingIntent: json['listing_intent'] as String? ?? 'sale',
        imageUrl: json['image_url'] as String? ?? '',
      );
}

class RecentlyViewedNotifier extends Notifier<List<RecentlyViewedItem>> {
  static const _prefsKey = 'bf_recently_viewed_v1';
  static const _maxItems = 8;

  @override
  List<RecentlyViewedItem> build() {
    try {
      final prefs = ref.watch(sharedPrefsProvider);
      final raw = prefs.getString(_prefsKey);
      if (raw == null || raw.isEmpty) return const [];
      final list = jsonDecode(raw) as List<dynamic>;
      return list
          .whereType<Map<String, dynamic>>()
          .map(RecentlyViewedItem.fromJson)
          .where((e) => e.id.isNotEmpty && e.slug.isNotEmpty)
          .take(_maxItems)
          .toList();
    } catch (_) {
      return const [];
    }
  }

  Future<void> record(PropertyModel prop) async {
    final entry = RecentlyViewedItem(
      id: prop.id,
      slug: prop.slug,
      name: prop.name,
      province: prop.province,
      district: prop.district,
      price: prop.price,
      listingIntent: prop.listingIntent,
      imageUrl: prop.firstImage ??
          (prop.outsideImages.isNotEmpty ? prop.outsideImages.first.thumbnail : ''),
    );
    final next = [
      entry,
      ...state.where((e) => e.id != prop.id),
    ].take(_maxItems).toList();
    state = next;
    try {
      final prefs = ref.read(sharedPrefsProvider);
      await prefs.setString(_prefsKey, jsonEncode(next.map((e) => e.toJson()).toList()));
    } catch (_) {}
  }

  Future<void> clear() async {
    state = const [];
    try {
      final prefs = ref.read(sharedPrefsProvider);
      await prefs.remove(_prefsKey);
    } catch (_) {}
  }
}

final recentlyViewedProvider =
    NotifierProvider<RecentlyViewedNotifier, List<RecentlyViewedItem>>(
  RecentlyViewedNotifier.new,
);
