import 'package:bfproperty/models/property_model.dart';
import 'package:bfproperty/providers/engagement_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

PropertyModel _prop(String id) => PropertyModel(
      id: id,
      ownerId: 'u-1',
      slug: 'slug-$id',
      name: 'Prop $id',
      propertyType: 1,
      status: 1,
      price: 1000000,
      propertySize: 100,
      pricePerUnit: 10000,
      familySize: 1,
      bedrooms: 2,
      bathrooms: 1,
      floors: 1,
      parkingSpaces: 1,
      detail: '',
      latitude: 13.7,
      longitude: 100.5,
      address: '',
      landmark: '',
      subDistrict: '',
      district: '',
      province: 'กรุงเทพมหานคร',
      zipCode: '10110',
      contactEmail: 'a@b.com',
      ownerName: 'Owner',
      viewCount: 0,
      createdAt: '2026-01-01',
      updatedAt: '2026-01-01',
    );

void main() {
  test('CompareNotifier caps at 3 items and toggles cleanly', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    final notifier = container.read(compareProvider.notifier);
    expect(notifier.toggle(_prop('1')), isTrue);
    expect(notifier.toggle(_prop('2')), isTrue);
    expect(notifier.toggle(_prop('3')), isTrue);
    expect(notifier.toggle(_prop('4')), isFalse);
    expect(container.read(compareProvider).length, 3);

    // Toggle off item 2
    expect(notifier.toggle(_prop('2')), isFalse);
    expect(container.read(compareProvider).map((p) => p.id), ['1', '3']);

    notifier.clear();
    expect(container.read(compareProvider), isEmpty);
  });
}
