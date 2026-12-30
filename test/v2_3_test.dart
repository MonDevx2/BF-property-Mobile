import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:bfproperty/core/config/app_config.dart';
import 'package:bfproperty/core/l10n/app_localizations.dart';
import 'package:bfproperty/models/chat_models.dart';
import 'package:bfproperty/models/growth_models.dart';
import 'package:bfproperty/models/property_model.dart';
import 'package:bfproperty/widgets/property_card.dart';

void main() {
  test('AppConfig allows chat uploads and blocks unsafe external URLs', () {
    expect(
      AppConfig.resolveImageUrl('/uploads/chat/floorplan.png'),
      contains('/uploads/chat/floorplan.png'),
    );
    expect(AppConfig.resolveImageUrl('/uploads/chat/../seed/a.jpg'), '');
    expect(AppConfig.isSafeExternalHttps('https://my.matterport.com/show/?m=1'), true);
    expect(AppConfig.isSafeExternalHttps('https://www.youtube.com/watch?v=abc123'), true);
    expect(AppConfig.isSafeExternalHttps('http://www.youtube.com/watch?v=abc123'), false);
    expect(AppConfig.isSafeExternalHttps('javascript:alert(1)'), false);
    expect(AppConfig.isSafeExternalHttps('https://user:pass@example.com'), false);
  });

  test('l10n v2.3 keys match exactly across en, th, and zh', () {
    final enKeys = AppLocalizations.keysFor('en');
    final thKeys = AppLocalizations.keysFor('th');
    final zhKeys = AppLocalizations.keysFor('zh');
    expect(thKeys, equals(enKeys));
    expect(zhKeys, equals(enKeys));
    expect(enKeys.contains('virtualTour360'), true);
    expect(enKeys.contains('marketBenchmark'), true);
    expect(enKeys.contains('verifiedAgent'), true);
  });

  test('v2.3 models deserialize rich chat, agent, and market stats accurately', () {
    final msg = ChatMessageModel.fromJson({
      'id': 'm1',
      'room_id': 'r1',
      'sender_id': 'u1',
      'sender_name': 'Buyer',
      'message_type': 'viewing_card',
      'body': 'Visit request',
      'metadata': {
        'viewing_date': '2027-01-20',
        'viewing_time': '10:00',
        'status': 'pending',
      },
      'created_at': '2026-12-30T00:00:00Z',
    });
    expect(msg.messageType, 'viewing_card');
    expect(msg.metadata['viewing_date'], '2027-01-20');

    final agent = AgentSummary.fromJson({
      'id': 'a1',
      'display_name': 'BF Agent',
      'bio': 'Luxury specialist',
      'agency_name': 'BF Premier Realty',
      'license_no': 'TH-RE-2026-0881',
      'is_verified_agent': true,
      'response_rate': 98,
      'listing_count': 4,
      'verified_listings': 3,
      'total_views': 1200,
      'member_since': '2026-01-01T00:00:00Z',
    });
    expect(agent.isVerifiedAgent, true);
    expect(agent.responseRate, 98);

    final stats = MarketStatsModel.fromJson({
      'property_id': 'p1',
      'listing_intent': 'sale',
      'property_type': 1,
      'province': 'Bangkok',
      'district': 'Watthana',
      'property_price_per_unit': 40000,
      'district_avg_per_unit': 50000,
      'province_avg_per_unit': 48000,
      'area_avg_per_unit': 50000,
      'comparable_count': 5,
      'diff_percent_vs_area': -20.0,
      'price_position': 'below_market',
      'estimated_min_price': 4500000,
      'estimated_mid_price': 5000000,
      'estimated_max_price': 5500000,
      'used_fallback': false,
    });
    expect(stats.pricePosition, 'below_market');
    expect(stats.diffPercentVsArea, -20.0);
  });

  testWidgets('PropertyCard shows gold Featured badge when isFeatured is true', (tester) async {
    final prop = PropertyModel.fromJson({
      'id': 'p1',
      'owner_id': 'u1',
      'slug': 'luxury-home',
      'name': 'Luxury Demo Residence',
      'property_type': 1,
      'listing_intent': 'sale',
      'status': 1,
      'price': 9500000,
      'is_featured': true,
      'is_verified': true,
      'property_size': 120,
      'price_per_unit': 79166,
      'family_size': 2,
      'bedrooms': 4,
      'bathrooms': 3,
      'floors': 2,
      'parking_spaces': 2,
      'detail': 'Featured home',
      'latitude': 13.73,
      'longitude': 100.56,
      'address': '123 Sukhumvit',
      'landmark': 'BTS',
      'sub_district': 'Khlong Toei',
      'district': 'Watthana',
      'province': 'Bangkok',
      'zip_code': '10110',
      'contact_email': 'demo@bf-property.com',
      'owner_name': 'Demo Agent',
      'view_count': 100,
      'created_at': '2026-12-30T00:00:00Z',
      'updated_at': '2026-12-30T00:00:00Z',
    });

    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: const [AppLocalizations.delegate],
        home: Scaffold(
          body: PropertyCard(
            property: prop,
            currency: 'THB',
            onTap: () {},
          ),
        ),
      ),
    );
    await tester.pump();
    expect(find.textContaining('Featured'), findsOneWidget);
    expect(find.text('Luxury Demo Residence'), findsOneWidget);
  });
}
