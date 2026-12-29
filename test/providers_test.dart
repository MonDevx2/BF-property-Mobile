import 'package:bfproperty/models/auth_tokens.dart';
import 'package:bfproperty/models/paginated_response.dart';
import 'package:bfproperty/models/property_model.dart';
import 'package:bfproperty/models/user_model.dart';
import 'package:bfproperty/providers/auth_provider.dart';
import 'package:bfproperty/providers/core_providers.dart';
import 'package:bfproperty/providers/properties_provider.dart';
import 'package:bfproperty/providers/settings_provider.dart';
import 'package:bfproperty/repositories/auth_repository.dart';
import 'package:bfproperty/repositories/favorite_repository.dart';
import 'package:bfproperty/repositories/property_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

class MockAuthRepository extends Mock implements AuthRepository {}
class MockFavoriteRepository extends Mock implements FavoriteRepository {}
class MockPropertyRepository extends Mock implements PropertyRepository {}

const _testUser = UserModel(
  id: 'u-1',
  email: 'demo@bf-property.com',
  displayName: 'Demo Owner',
  createdAt: '2026-01-01T00:00:00Z',
);

const _sampleProperty = PropertyModel(
  id: 'p-1',
  ownerId: 'u-1',
  slug: 'sample-house',
  name: 'Sample House',
  propertyType: 1,
  status: 1,
  price: 3500000,
  propertySize: 120,
  pricePerUnit: 29166,
  familySize: 2,
  bedrooms: 3,
  bathrooms: 2,
  floors: 2,
  parkingSpaces: 2,
  detail: 'Nice',
  latitude: 13.75,
  longitude: 100.50,
  address: '123',
  landmark: 'BTS',
  subDistrict: 'A',
  district: 'B',
  province: 'กรุงเทพมหานคร',
  zipCode: '10110',
  contactEmail: 'demo@bf-property.com',
  ownerName: 'Demo',
  viewCount: 5,
  createdAt: '2026-01-01T00:00:00Z',
  updatedAt: '2026-01-01T00:00:00Z',
);

void main() {
  test('SettingsNotifier persists locale, currency, theme, and onboarding', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final container = ProviderContainer(
      overrides: [sharedPrefsProvider.overrideWithValue(prefs)],
    );
    addTearDown(container.dispose);

    await container.read(settingsProvider.notifier).setLocale('en');
    await container.read(settingsProvider.notifier).setCurrency('USD');
    await container.read(settingsProvider.notifier).setThemeMode(ThemeMode.dark);
    await container.read(settingsProvider.notifier).completeOnboarding();

    final s = container.read(settingsProvider);
    expect(s.locale.languageCode, 'en');
    expect(s.currency, 'USD');
    expect(s.themeMode, ThemeMode.dark);
    expect(s.hasSeenOnboarding, isTrue);
  });

  test('AuthNotifier logs in and logs out via AuthRepository', () async {
    final mockAuth = MockAuthRepository();
    when(() => mockAuth.restoreSession()).thenAnswer((_) async => null);
    when(() => mockAuth.login(email: 'demo@bf-property.com', password: 'Password123!'))
        .thenAnswer(
      (_) async => const AuthTokens(
        accessToken: 'acc',
        refreshToken: 'ref',
        expiresIn: 3600,
        user: _testUser,
      ),
    );
    when(() => mockAuth.logout()).thenAnswer((_) async {});

    final container = ProviderContainer(
      overrides: [authRepositoryProvider.overrideWithValue(mockAuth)],
    );
    addTearDown(container.dispose);

    await container.read(authProvider.future);
    await container.read(authProvider.notifier).login('demo@bf-property.com', 'Password123!');
    expect(container.read(authProvider).value?.email, 'demo@bf-property.com');

    await container.read(authProvider.notifier).logout();
    expect(container.read(authProvider).value, isNull);
  });

  test('FavoritesNotifier optimistically toggles and rolls back on failure', () async {
    final mockAuth = MockAuthRepository();
    final mockFav = MockFavoriteRepository();
    when(() => mockAuth.restoreSession()).thenAnswer((_) async => _testUser);
    when(() => mockFav.fetchFavorites(limit: 50)).thenAnswer(
      (_) async => const PaginatedResponse(
        data: [],
        meta: PaginationMeta(page: 1, limit: 50, total: 0, totalPages: 0),
      ),
    );
    when(() => mockFav.add('p-1')).thenThrow(Exception('network fail'));

    final container = ProviderContainer(
      overrides: [
        authRepositoryProvider.overrideWithValue(mockAuth),
        favoriteRepositoryProvider.overrideWithValue(mockFav),
      ],
    );
    addTearDown(container.dispose);

    await container.read(authProvider.future);
    await container.read(favoritesProvider.future);

    await expectLater(
      container.read(favoritesProvider.notifier).toggle(_sampleProperty),
      throwsException,
    );
    // Rolled back cleanly to empty
    expect(container.read(favoritesProvider).value, isEmpty);
  });

  test('MyListingsNotifier updates status and deletes listing', () async {
    final mockAuth = MockAuthRepository();
    final mockProps = MockPropertyRepository();
    when(() => mockAuth.restoreSession()).thenAnswer((_) async => _testUser);
    when(() => mockProps.fetchMine(limit: 50)).thenAnswer(
      (_) async => const PaginatedResponse(
        data: [_sampleProperty],
        meta: PaginationMeta(page: 1, limit: 50, total: 1, totalPages: 1),
      ),
    );
    when(() => mockProps.updateStatus('p-1', 3))
        .thenAnswer((_) async => _sampleProperty.copyWith(status: 3));
    when(() => mockProps.delete('p-1')).thenAnswer((_) async {});

    final container = ProviderContainer(
      overrides: [
        authRepositoryProvider.overrideWithValue(mockAuth),
        propertyRepositoryProvider.overrideWithValue(mockProps),
      ],
    );
    addTearDown(container.dispose);

    await container.read(authProvider.future);
    await container.read(myListingsProvider.future);

    await container.read(myListingsProvider.notifier).updateStatus('p-1', 3);
    expect(container.read(myListingsProvider).value?.first.status, 3);

    await container.read(myListingsProvider.notifier).deleteListing('p-1');
    expect(container.read(myListingsProvider).value, isEmpty);
  });
}
