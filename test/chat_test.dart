import 'package:bfproperty/core/config/app_config.dart';
import 'package:bfproperty/core/l10n/app_localizations.dart';
import 'package:bfproperty/models/chat_models.dart';
import 'package:bfproperty/providers/chat_provider.dart';
import 'package:bfproperty/screens/chat/chat_rooms_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:bfproperty/providers/core_providers.dart';

class _FakeChatRoomsNotifier extends ChatRoomsNotifier {
  final ChatRoomsPayload _initial;
  _FakeChatRoomsNotifier(this._initial);

  @override
  Future<ChatRoomsPayload> build() async => _initial;
}

void main() {
  test('AppConfig.apiWsUrl maps HTTP base URL to WebSocket endpoint', () {
    expect(AppConfig.apiWsUrl, endsWith('/api/v1/chat/ws'));
    expect(AppConfig.apiWsUrl, startsWith('ws'));
  });

  test('The chat address keeps the gateway prefix', () {
    expect(AppConfig.wsUrlFor('https://bf.example'), 'wss://bf.example/api/v1/chat/ws');
    expect(
      AppConfig.wsUrlFor('http://10.0.2.2:8090/property'),
      'ws://10.0.2.2:8090/property/api/v1/chat/ws',
    );
  });

  test('Chat models parse Rust API JSON payload accurately', () {
    final payload = ChatRoomsPayload.fromJson({
      'rooms': [
        {
          'id': 'room-1',
          'property_id': 'prop-1',
          'property_name': 'Grand Residence Sukhumvit',
          'property_slug': 'grand-residence-sukhumvit',
          'property_image': '/uploads/seed/condo.jpg',
          'property_price': 8500000,
          'listing_intent': 'sale',
          'buyer_id': 'u-buyer',
          'seller_id': 'u-seller',
          'counterpart_id': 'u-seller',
          'counterpart_name': 'Seller Demo',
          'counterpart_avatar': null,
          'counterpart_role': 'seller',
          'counterpart_online': true,
          'last_message_preview': 'สวัสดีครับ สนใจนัดดูห้อง',
          'last_message_at': '2026-12-30T02:00:00Z',
          'unread_count': 2,
          'created_at': '2026-12-30T01:00:00Z',
        }
      ],
      'total_unread': 2,
    });

    expect(payload.totalUnread, 2);
    expect(payload.rooms.length, 1);
    final room = payload.rooms.first;
    expect(room.propertySlug, 'grand-residence-sukhumvit');
    expect(room.counterpartOnline, isTrue);
    expect(room.unreadCount, 2);

    final msg = ChatMessageModel.fromJson({
      'id': 'msg-1',
      'room_id': 'room-1',
      'sender_id': 'u-buyer',
      'sender_name': 'Buyer Demo',
      'body': 'สนใจนัดดูห้องวันเสาร์ครับ',
      'read_at': null,
      'created_at': '2026-12-30T02:00:00Z',
    });
    expect(msg.readAt, isNull);
    expect(msg.body, contains('วันเสาร์'));
  });

  test('All chat localization keys exist for en, th, and zh', () {
    const requiredKeys = [
      'chat',
      'chatWithSeller',
      'noChats',
      'typeMessage',
      'online',
      'offline',
      'typing',
      'connected',
      'reconnecting',
      'asBuyer',
      'asSeller',
      'chatStartError',
    ];
    for (final lang in ['en', 'th', 'zh']) {
      final keys = AppLocalizations.keysFor(lang);
      for (final k in requiredKeys) {
        expect(keys.contains(k), isTrue, reason: 'Missing $k in $lang');
      }
    }
  });

  testWidgets('ChatRoomsScreen renders room summary, badge, and live status', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    const payload = ChatRoomsPayload(
      rooms: [
        ChatRoomSummary(
          id: 'room-1',
          propertyId: 'prop-1',
          propertyName: 'Grand Residence Sukhumvit',
          propertySlug: 'grand-residence-sukhumvit',
          propertyPrice: 8500000,
          listingIntent: 'sale',
          buyerId: 'buyer-1',
          sellerId: 'seller-1',
          counterpartId: 'seller-1',
          counterpartName: 'Seller Demo',
          counterpartRole: 'seller',
          counterpartOnline: true,
          lastMessagePreview: 'สวัสดีครับ สนใจห้องนี้',
          lastMessageAt: '2026-12-30T02:00:00Z',
          unreadCount: 3,
          createdAt: '2026-12-30T01:00:00Z',
        ),
      ],
      totalUnread: 3,
      wsConnected: true,
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPrefsProvider.overrideWithValue(prefs),
          chatRoomsProvider.overrideWith(() => _FakeChatRoomsNotifier(payload)),
        ],
        child: const MaterialApp(
          localizationsDelegates: [AppLocalizations.delegate],
          supportedLocales: AppLocalizations.supportedLocales,
          locale: Locale('en'),
          home: ChatRoomsScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Seller Demo'), findsOneWidget);
    expect(find.text('สวัสดีครับ สนใจห้องนี้'), findsOneWidget);
    expect(find.text('3'), findsOneWidget);
    expect(find.text('Live'), findsOneWidget);
  });
}
