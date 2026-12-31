import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/paginated_response.dart';
import '../models/property_model.dart';
import '../models/search_filter.dart';
import 'auth_provider.dart';
import 'core_providers.dart';

final recommendedPropertiesProvider = FutureProvider<List<PropertyModel>>((ref) {
  return ref.watch(propertyRepositoryProvider).fetchRecommended(limit: 8);
});

class SearchFilterNotifier extends Notifier<SearchFilter> {
  @override
  SearchFilter build() => const SearchFilter();

  void update(SearchFilter next) => state = next;
  void reset() => state = const SearchFilter();
}

final searchFilterProvider = NotifierProvider<SearchFilterNotifier, SearchFilter>(
  SearchFilterNotifier.new,
);

final searchResultsProvider =
    FutureProvider<PaginatedResponse<PropertyModel>>((ref) {
  final filter = ref.watch(searchFilterProvider);
  return ref.watch(propertyRepositoryProvider).search(filter);
});

final propertyDetailProvider =
    FutureProvider.family<PropertyModel, String>((ref, idOrSlug) {
  return ref.watch(propertyRepositoryProvider).getDetail(idOrSlug);
});

class MyListingsNotifier extends AsyncNotifier<List<PropertyModel>> {
  @override
  Future<List<PropertyModel>> build() async {
    final user = ref.watch(authProvider).value;
    if (user == null) return [];
    final res = await ref.watch(propertyRepositoryProvider).fetchMine(limit: 50);
    return res.data;
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      final res = await ref.read(propertyRepositoryProvider).fetchMine(limit: 50);
      return res.data;
    });
  }

  Future<void> updateStatus(String id, int status) async =>
      _replace(await ref.read(propertyRepositoryProvider).updateStatus(id, status));

  Future<void> confirmAvailable(String id) async =>
      _replace(await ref.read(propertyRepositoryProvider).confirmAvailable(id));

  void _replace(PropertyModel updated) {
    final current = state.value ?? [];
    state = AsyncData([
      for (final p in current) if (p.id == updated.id) updated else p,
    ]);
  }

  Future<void> deleteListing(String id) async {
    await ref.read(propertyRepositoryProvider).delete(id);
    final current = state.value ?? [];
    state = AsyncData(current.where((p) => p.id != id).toList());
  }
}

final myListingsProvider =
    AsyncNotifierProvider<MyListingsNotifier, List<PropertyModel>>(
  MyListingsNotifier.new,
);

class FavoritesNotifier extends AsyncNotifier<List<PropertyModel>> {
  @override
  Future<List<PropertyModel>> build() async {
    final user = ref.watch(authProvider).value;
    if (user == null) return [];
    final res = await ref.watch(favoriteRepositoryProvider).fetchFavorites(limit: 50);
    return res.data;
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      final res = await ref.read(favoriteRepositoryProvider).fetchFavorites(limit: 50);
      return res.data;
    });
  }

  /// Optimistically toggles favorite state and rolls back if the API call fails.
  Future<bool> toggle(PropertyModel property) async {
    final current = state.value ?? [];
    final exists = current.any((p) => p.id == property.id);
    final prev = List<PropertyModel>.from(current);

    if (exists) {
      state = AsyncData(current.where((p) => p.id != property.id).toList());
    } else {
      state = AsyncData([property.copyWith(isFavorite: true), ...current]);
    }

    try {
      if (exists) {
        await ref.read(favoriteRepositoryProvider).remove(property.id);
      } else {
        await ref.read(favoriteRepositoryProvider).add(property.id);
      }
      return !exists;
    } catch (_) {
      state = AsyncData(prev);
      rethrow;
    }
  }
}

final favoritesProvider =
    AsyncNotifierProvider<FavoritesNotifier, List<PropertyModel>>(
  FavoritesNotifier.new,
);
