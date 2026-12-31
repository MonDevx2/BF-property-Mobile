import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:bfproperty/core/l10n/app_localizations.dart';
import 'package:bfproperty/core/l10n/hotel_strings.dart';
import 'package:bfproperty/core/network/api_client.dart';
import 'package:bfproperty/core/utils/hotel_format.dart';
import 'package:bfproperty/models/engagement_models.dart';
import 'package:bfproperty/models/hotel_models.dart';
import 'package:bfproperty/models/user_model.dart';
import 'package:bfproperty/providers/core_providers.dart';
import 'package:bfproperty/repositories/alerts_repository.dart';
import 'package:bfproperty/repositories/auth_repository.dart';
import 'package:bfproperty/repositories/hotel_repository.dart';
import 'package:bfproperty/repositories/token_storage.dart';
import 'package:bfproperty/router/app_router.dart';
import 'package:bfproperty/widgets/qr_code_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _MockHotel extends Mock implements HotelRepository {}

class _MockAuth extends Mock implements AuthRepository {}

class _MockAlerts extends Mock implements AlertsRepository {}

class _MemoryTokens implements TokenStorage {
  String? access = 'expired';
  String? refresh = 'refresh';

  @override
  Future<String?> readAccessToken() async => access;
  @override
  Future<String?> readRefreshToken() async => refresh;
  @override
  Future<void> saveTokens({required String accessToken, required String refreshToken}) async {
    access = accessToken;
    refresh = refreshToken;
  }

  @override
  Future<void> clear() async => access = refresh = null;
}

/// Sends every connection to the test's own server.
class _LocalServer extends HttpOverrides {
  final int port;

  _LocalServer(this.port);

  @override
  HttpClient createHttpClient(SecurityContext? context) => super.createHttpClient(context)
    ..connectionFactory =
        (_, __, ___) => Socket.startConnect(InternetAddress.loopbackIPv4, port);
}

const _user = UserModel(
  id: 'u1',
  email: 'somchai@example.com',
  displayName: 'สมชาย ใจดี',
  phone: '0812345678',
  createdAt: '2026-01-01T00:00:00Z',
);

const _room = {
  'id': 7,
  'name': 'ห้องดีลักซ์',
  'name_en': 'Deluxe',
  'base_price': 1500,
  'max_adults': 2,
  'max_children': 1,
  'size_sqm': 28,
  'amenities': ['Wi-Fi'],
};

final _hotel = HotelInfo.fromJson(const {
  'hotel': {
    'name': 'BFhotel',
    'address': '888 ถนนสุขุมวิท',
    'phone': '02-888-9999',
    'latitude': 13.7,
    'longitude': 100.5,
    'check_in_time': '14:00',
    'check_out_time': '12:00',
  },
  'terms': {
    'deposit_percent': 30,
    'hold_hours': 24,
    'free_cancel_days': 3,
    'late_cancel_fee_percent': 50,
    'no_show_fee_percent': 100,
  },
  'room_types': [_room],
});

final _offer = HotelOffer.fromJson(const {
  'room_type': _room,
  'nights': 1,
  'available_rooms': 2,
  'total_amount': 1765.5,
  'deposit_amount': 529.65,
});

Map<String, dynamic> _booking(String status, [Map<String, dynamic> reservation = const {}]) => {
      'id': 'b1',
      'status': status,
      'check_in_date': '2027-01-10',
      'check_out_date': '2027-01-12',
      'created_at': '2027-01-01T00:00:00Z',
      'reservation': {
        'confirmation_code': 'BF-ABC123',
        'status': status,
        'room_type_name': 'ห้องดีลักซ์',
        'room_type_name_en': 'Deluxe',
        'nights': 2,
        'total_amount': 3852,
        'paid_amount': 0,
        'balance_due': 3852,
        'deposit_due': 1156,
        'deposit_due_at': '2027-01-01T17:30:00Z',
        'cancellable': true,
        'payments': <dynamic>[],
        'refunds': <dynamic>[],
        ...reservation,
      },
    };

final _unpaid = HotelBooking.fromJson(_booking('PENDING'));
final _confirmed = HotelBooking.fromJson(
  _booking('CONFIRMED', {
    'paid_amount': 1156,
    'balance_due': 2696,
    'deposit_due': 0,
    'free_cancel_until': '2020-01-07',
    'late_cancel_fee_percent': 50,
  }),
);

// What the bank reads: PromptPay 0812345678 for 1,156 baht
const _qr = HotelPromptPayQr(
  promptPayId: '0812345678',
  merchantName: 'BFhotel',
  amount: 1156,
  payload: '00020101021229370016A000000677010111011300668123456785303764540711'
      '56.005802TH5907BFHOTEL6007BANGKOK6304ABCD',
);

void main() {
  late _MockHotel hotel;
  late _MockAuth auth;
  late _MockAlerts alerts;

  setUpAll(() {
    registerFallbackValue(const HotelStay(checkIn: '', checkOut: ''));
    registerFallbackValue(_offer);
  });

  setUp(() {
    hotel = _MockHotel();
    auth = _MockAuth();
    alerts = _MockAlerts();
    when(() => auth.restoreSession()).thenAnswer((_) async => _user);
    when(() => hotel.isEnabled()).thenAnswer((_) async => true);
    when(() => hotel.getHotel()).thenAnswer((_) async => _hotel);
    when(() => hotel.search(any())).thenAnswer((_) async => [_offer]);
    when(() => hotel.getPromptPayQr('b1')).thenAnswer((_) async => _qr);
    when(() => hotel.getBooking('b1')).thenAnswer((_) async => _unpaid);
  });

  /// The app itself, with its real routes, opened at [location].
  Future<GoRouter> open(WidgetTester tester, String location, {String lang = 'th'}) async {
    tester.view.physicalSize = const Size(400, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({'bf_onboarding_seen': true});
    final container = ProviderContainer(overrides: [
      sharedPrefsProvider.overrideWithValue(await SharedPreferences.getInstance()),
      authRepositoryProvider.overrideWithValue(auth),
      hotelRepositoryProvider.overrideWithValue(hotel),
      alertsRepositoryProvider.overrideWithValue(alerts),
    ]);
    addTearDown(container.dispose);
    final router = container.read(routerProvider);
    router.go('/terms');
    await tester.pumpWidget(UncontrolledProviderScope(
      container: container,
      child: MaterialApp.router(
        locale: Locale(lang),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        routerConfig: router,
      ),
    ));
    await tester.pumpAndSettle();
    router.push(location);
    await tester.pumpAndSettle();
    return router;
  }

  Finder field(String label) => find.widgetWithText(TextFormField, label);

  Future<HotelBooking> anyBook() => hotel.book(
        id: any(named: 'id'),
        offer: any(named: 'offer'),
        stay: any(named: 'stay'),
        firstName: any(named: 'firstName'),
        lastName: any(named: 'lastName'),
        email: any(named: 'email'),
        phone: any(named: 'phone'),
        specialRequests: any(named: 'specialRequests'),
      );

  const bookAt = '/hotels/book?room=7&check_in=2027-01-10&check_out=2027-01-11&adults=2&children=0';

  group('texts and formats', () {
    test('every hotel text exists in all three languages with the same gaps', () {
      Set<String?> gaps(String s) => RegExp(r'\{(\w+)\}').allMatches(s).map((m) => m[1]).toSet();
      for (final lang in ['th', 'zh']) {
        expect(hotelStrings[lang]!.keys, unorderedEquals(hotelStrings['en']!.keys));
        hotelStrings[lang]!.forEach((key, text) {
          expect(gaps(text), gaps(hotelStrings['en']![key]!), reason: '$lang $key');
        });
      }
    });

    test('days follow the clock at the hotel and the reader\'s calendar', () {
      expect(todayAtHotel(DateTime.utc(2026, 12, 31, 18)), '2027-01-01');
      expect(addDays('2026-12-31', 1), '2027-01-01');
      expect(formatDay('2027-01-10', 'th'), '10 ม.ค. 2570');
      expect(formatDay('2027-01-10', 'en'), '10 Jan 2027');
      expect(formatDay('2027-01-10', 'zh'), '2027年1月10日');
      expect(formatMoment('2027-01-01T17:30:00Z', 'en'), '2 Jan 2027 00:30');
    });

    test('money keeps its satang and ids are random UUIDs', () {
      expect(formatBaht(3852), '฿3,852');
      expect(formatBaht(1765.5), '฿1,765.50');
      final id = newUuid();
      expect(id, matches(RegExp(r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$')));
      expect(newUuid(), isNot(id));
    });
  });

  group('booking', () {
    testWidgets('searching shows free rooms with the total and leads to the form', (tester) async {
      await open(tester, '/hotels');
      expect(find.text('จองห้องพักที่ BFhotel'), findsOneWidget);
      expect(find.text('฿1,500'), findsOneWidget);

      await tester.tap(find.byTooltip('เด็ก +'));
      await tester.pump();
      await tester.tap(find.text('ค้นหาห้องว่าง'));
      await tester.pumpAndSettle();
      final stay = verify(() => hotel.search(captureAny())).captured.single as HotelStay;
      expect([stay.adults, stay.children], [2, 1]);
      expect(find.text('เหลืออีก 2 ห้อง'), findsOneWidget);
      expect(find.text('฿1,765.50'), findsOneWidget);

      await tester.tap(find.text('จองห้องนี้'));
      await tester.pumpAndSettle();
      expect(find.text('กรอกข้อมูลผู้เข้าพัก'), findsOneWidget);
    });

    testWidgets('a lost answer keeps the same id, so sending again never books twice',
        (tester) async {
      var tries = 0;
      when(anyBook).thenAnswer((_) async {
        if (tries++ == 0) {
          throw const ApiException(statusCode: 503, code: 'HOTEL_DOWN', message: 'no answer');
        }
        return _unpaid;
      });
      await open(tester, bookAt);
      expect(tester.widget<TextFormField>(field('นามสกุล')).controller!.text, 'ใจดี');

      await tester.tap(find.text('ยืนยันการจอง'));
      await tester.pumpAndSettle();
      expect(find.text(hotelStrings['th']!['hotelErrNoAnswer']!), findsOneWidget);
      await tester.tap(find.text('ยืนยันการจอง'));
      await tester.pumpAndSettle();

      final ids = verify(() => hotel.book(
            id: captureAny(named: 'id'),
            offer: any(named: 'offer'),
            stay: any(named: 'stay'),
            firstName: 'สมชาย',
            lastName: 'ใจดี',
            email: 'somchai@example.com',
            phone: '0812345678',
            specialRequests: any(named: 'specialRequests'),
          )).captured;
      expect(ids, hasLength(2));
      expect(ids.toSet(), hasLength(1));
      // The booking replaced the used form, and shows the code to pay with
      expect(find.text('กรอกข้อมูลผู้เข้าพัก'), findsNothing);
      expect(find.byType(QrCodeView), findsOneWidget);
    });

    testWidgets('a changed price sends the guest back to search', (tester) async {
      when(anyBook).thenThrow(
        const ApiException(statusCode: 409, code: 'CONFLICT', message: 'price changed'),
      );
      await open(tester, bookAt);
      await tester.tap(find.text('ยืนยันการจอง'));
      await tester.pumpAndSettle();
      expect(find.text(hotelStrings['th']!['hotelErrChanged']!), findsOneWidget);
      expect(find.text('ยืนยันการจอง'), findsNothing);
      expect(find.text('ค้นหาใหม่'), findsOneWidget);
    });

    testWidgets('missing details are caught before anything is sent', (tester) async {
      await open(tester, bookAt);
      await tester.enterText(field('เบอร์โทรศัพท์'), '0812');
      await tester.tap(find.text('ยืนยันการจอง'));
      await tester.pumpAndSettle();
      expect(find.text('เบอร์โทรไม่ถูกต้อง'), findsOneWidget);
      verifyNever(anyBook);
    });

    testWidgets('booking asks to sign in first and then continues', (tester) async {
      when(() => auth.restoreSession()).thenAnswer((_) async => null);
      final router = await open(tester, bookAt);
      final signIn = router.state.uri;
      expect(signIn.path, '/signin');
      expect(signIn.queryParameters['next'], bookAt);
      // A link cannot use the sign-in screen to lead somewhere else
      router.go('/signin?next=%2Fadmin');
      await tester.pumpAndSettle();
      expect(find.text('ยืนยันการจอง'), findsNothing);
    });
  });

  group('a booking', () {
    testWidgets('shows the deposit, its deadline at the hotel and the code', (tester) async {
      await open(tester, '/hotel-bookings/b1');
      expect(find.text('รอโอนมัดจำ'), findsOneWidget);
      expect(find.text('ภายใน 2 ม.ค. 2570 00:30 น.'), findsOneWidget);
      expect(find.byType(QrCodeView), findsOneWidget);
      expect(tester.widget<TextFormField>(field('ยอดที่โอน (บาท)')).controller!.text, '1156.00');
    });

    testWidgets('a sent slip waits for the hotel, and the screen looks again by itself',
        (tester) async {
      when(() => hotel.getBooking('b1')).thenAnswer(
        (_) async => HotelBooking.fromJson(_booking('PENDING', {
          'free_cancel_until': '2100-01-07',
          'late_cancel_fee_percent': 50,
          'payments': [
            {'amount': 1156, 'status': 'PENDING', 'sent_at': '2027-01-01T03:00:00Z'},
          ],
        })),
      );
      await open(tester, '/hotel-bookings/b1');
      expect(find.text('โรงแรมกำลังตรวจสลิป'), findsOneWidget);
      expect(find.text('ยกเลิกฟรีถึงวันที่ 7 ม.ค. 2643'), findsOneWidget);
      expect(find.byType(QrCodeView), findsNothing);
      verifyNever(() => hotel.getPromptPayQr(any()));

      when(() => hotel.getBooking('b1')).thenAnswer((_) async => _confirmed);
      await tester.pump(const Duration(seconds: 30));
      await tester.pumpAndSettle();
      expect(find.text('ยืนยันแล้ว'), findsOneWidget);
    });

    testWidgets('cancelling shows the refund and sends the amount that was agreed to',
        (tester) async {
      when(() => hotel.getBooking('b1')).thenAnswer((_) async => _confirmed);
      when(() => hotel.getCancellationQuote('b1')).thenAnswer(
        (_) async => const HotelCancellationQuote(cancellable: true, refund: 1156),
      );
      when(() => hotel.cancel(
            'b1',
            expectedRefund: 1156,
            reason: any(named: 'reason'),
            payoutDetails: '0812345678',
          )).thenAnswer(
        (_) async => HotelBooking.fromJson(_booking('CANCELLED', {
          'paid_amount': 1156,
          'cancellable': false,
          'refunds': [
            {'amount': 1156, 'status': 'PENDING'},
          ],
        })),
      );
      await open(tester, '/hotel-bookings/b1');
      expect(find.textContaining('ยกเลิกฟรีถึง'), findsNothing);
      await tester.tap(find.text('ยกเลิกการจอง'));
      await tester.pumpAndSettle();
      expect(find.text('คุณจะได้รับเงินคืน ฿1,156'), findsOneWidget);

      // The hotel needs to know where to send the money
      await tester.tap(find.text('ยืนยันยกเลิก'));
      await tester.pumpAndSettle();
      expect(find.text('กรุณากรอกช่องนี้'), findsOneWidget);

      await tester.enterText(field('พร้อมเพย์หรือเลขบัญชีที่รับเงินคืน'), '0812345678');
      await tester.tap(find.text('ยืนยันยกเลิก'));
      await tester.pumpAndSettle();
      expect(find.text('ยกเลิกแล้ว'), findsOneWidget);
      expect(find.text('โรงแรมกำลังคืนเงิน ฿1,156'), findsOneWidget);
    });

    testWidgets('a notification is in the reader\'s language and opens its booking',
        (tester) async {
      when(() => alerts.listNotifications()).thenAnswer(
        (_) async => const NotificationsPayload(
          items: [
            AppNotificationModel(
              id: 'n1',
              kind: 'hotel_confirmed',
              title: 'Your hotel booking is confirmed',
              body: 'BF-ABC123',
              link: '/hotel-bookings/b1',
              isRead: true,
              createdAt: '2027-01-01T00:00:00Z',
            ),
          ],
          unreadCount: 0,
        ),
      );
      await open(tester, '/notifications');
      await tester.tap(find.text('โรงแรมยืนยันการจองแล้ว'));
      await tester.pumpAndSettle();
      expect(find.text('เลขที่การจอง BF-ABC123'), findsOneWidget);
    });
  });

  group('API calls', () {
    test('a slip still arrives whole when the sign-in expired in the banking app', () async {
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(server.close);
      final slips = <String>[];
      server.listen((request) async {
        final body = latin1.decode(await request.fold(<int>[], (all, part) => all..addAll(part)));
        Object answer = {'data': {'access_token': 'fresh', 'refresh_token': 'r2'}};
        if (request.uri.path.endsWith('/slips')) {
          slips.add(body);
          answer = {'data': _booking('PENDING')};
          if (request.headers.value('authorization') != 'Bearer fresh') {
            request.response.statusCode = 401;
          }
        }
        request.response
          ..headers.contentType = ContentType.json
          ..write(jsonEncode(answer));
        await request.response.close();
      });

      final booking = await HttpOverrides.runWithHttpOverrides(
        () => HotelRepository(ApiClient(tokenStorage: _MemoryTokens())).sendSlip(
          'b1',
          amount: '1156.00',
          image: Uint8List.fromList(latin1.encode('SLIP-IMAGE')),
          filename: 'slip.jpg',
        ),
        _LocalServer(server.port),
      );
      expect(booking.reservation!.confirmationCode, 'BF-ABC123');
      expect(slips, hasLength(2));
      expect(slips.last, allOf(contains('SLIP-IMAGE'), contains('1156.00')));
    });

    test('rooms with too few beds for the adults are left out', () async {
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(server.close);
      Map<String, String>? query;
      server.listen((request) async {
        query = request.uri.queryParameters;
        request.response
          ..headers.contentType = ContentType.json
          ..write(jsonEncode({
            'data': [
              {'room_type': _room, 'nights': 1, 'available_rooms': 1},
              {
                'room_type': {..._room, 'id': 8, 'max_adults': 3},
                'nights': 1,
                'available_rooms': 1,
              },
            ],
          }));
        await request.response.close();
      });
      final offers = await HttpOverrides.runWithHttpOverrides(
        () => HotelRepository(ApiClient(tokenStorage: _MemoryTokens())).search(
          const HotelStay(checkIn: '2027-01-10', checkOut: '2027-01-11', adults: 3),
        ),
        _LocalServer(server.port),
      );
      expect(offers.map((o) => o.roomType.id), [8]);
      expect(query!['guests'], '3');
    });
  });
}
