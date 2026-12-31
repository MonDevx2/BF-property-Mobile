import 'dart:async';

import 'package:bfproperty/core/l10n/account_strings.dart';
import 'package:bfproperty/core/l10n/app_localizations.dart';
import 'package:bfproperty/core/network/api_client.dart';
import 'package:bfproperty/core/push/alert_link.dart';
import 'package:bfproperty/core/push/push_messaging.dart';
import 'package:bfproperty/models/engagement_models.dart';
import 'package:bfproperty/models/growth_models.dart';
import 'package:bfproperty/models/property_model.dart';
import 'package:bfproperty/models/user_model.dart';
import 'package:bfproperty/providers/auth_provider.dart';
import 'package:bfproperty/providers/core_providers.dart';
import 'package:bfproperty/providers/push_provider.dart';
import 'package:bfproperty/providers/settings_provider.dart';
import 'package:bfproperty/repositories/alerts_repository.dart';
import 'package:bfproperty/repositories/auth_repository.dart';
import 'package:bfproperty/repositories/user_repository.dart';
import 'package:bfproperty/screens/auth/forgot_password_screen.dart';
import 'package:bfproperty/screens/profile/delete_account_screen.dart';
import 'package:bfproperty/widgets/app_events.dart';
import 'package:bfproperty/widgets/still_available_question.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

class MockAuth extends Mock implements AuthRepository {}

class MockUsers extends Mock implements UserRepository {}

class MockAlerts extends Mock implements AlertsRepository {}

/// A phone with Firebase that says yes or no to notifications.
class FakePhone extends PushMessaging {
  String? token = 'token-1';
  bool forgotten = false;
  final changes = StreamController<String>.broadcast();

  @override
  bool get isSupported => true;
  @override
  String get platform => 'android';
  @override
  Future<String?> requestToken() async => token;
  @override
  Future<void> forget() async => forgotten = true;
  @override
  Stream<String> get tokenChanges => changes.stream;
  @override
  Stream<String> get openedLinks => const Stream.empty();
  @override
  Future<String?> initialLink() async => null;
  @override
  Stream<void> get arrivals => const Stream.empty();
}

const _user = UserModel(
  id: 'u-1',
  email: 'demo@bf-property.com',
  displayName: 'Demo',
  createdAt: '2026-01-01T00:00:00Z',
);

PushSubscriptionModel _device(String id) => PushSubscriptionModel.fromJson({'id': id, 'enabled': true});

void main() {
  late MockAuth auth;
  late MockAlerts alerts;
  late FakePhone phone;
  late SharedPreferences prefs;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    auth = MockAuth();
    alerts = MockAlerts();
    phone = FakePhone();
    when(() => auth.restoreSession()).thenAnswer((_) async => _user);
    when(() => auth.logout()).thenAnswer((_) async {});
    when(() => alerts.canPushToPhones()).thenAnswer((_) async => true);
    when(() => alerts.listPushDevices()).thenAnswer((_) async => [_device('d-1')]);
    when(() => alerts.deletePushDevice(any())).thenAnswer((_) async {});
    when(() => alerts.registerPushDevice(platform: 'android', endpointOrToken: any(named: 'endpointOrToken')))
        .thenAnswer((_) async => _device('d-1'));
  });

  List<Override> overrides() => [
        sharedPrefsProvider.overrideWithValue(prefs),
        authRepositoryProvider.overrideWithValue(auth),
        alertsRepositoryProvider.overrideWithValue(alerts),
        pushMessagingProvider.overrideWithValue(phone),
      ];

  Future<ProviderContainer> signedIn() async {
    final container = ProviderContainer(overrides: overrides());
    addTearDown(container.dispose);
    await container.read(authProvider.future);
    container.listen(pushProvider, (_, __) {});
    return container;
  }

  test('alert links open the matching screen, and nothing outside the app', () {
    expect(appPathFor('/properties/baan-suan'), '/property/baan-suan');
    expect(appPathFor('/chat?room=r-1'), '/chat/r-1');
    expect(appPathFor('/chat'), '/chat');
    expect(appPathFor('/my-properties'), '/my-listings');
    expect(appPathFor('/listings/p-1/edit'), '/my-listings');
    expect(appPathFor('/hotel-bookings/b-1'), '/hotel-bookings/b-1');
    expect(appPathFor('/inquiries'), '/inquiries');
    expect(appPathFor('/settings/danger'), isNull);
    expect(appPathFor('https://example.com/chat'), isNull);
    expect(appPathFor('//example.com/chat'), isNull);
    expect(appPathFor(null), isNull);
  });

  test('alerts about rentals open the website, and nothing else does', () {
    expect(webPathFor('/rentals/r-1'), '/rentals/r-1');
    expect(webPathFor('/rentals/bills/b-1'), '/rentals/bills/b-1');
    expect(appPathFor('/rentals/r-1'), isNull);
    for (final other in ['/chat', 'https://example.com/rentals/1', '//example.com/rentals', '/rentals/../admin', null]) {
      expect(webPathFor(other), isNull, reason: other);
    }
  });

  test('every language has every text', () {
    final keys = accountStrings['en']!.keys.toSet();
    expect(accountStrings['th']!.keys.toSet(), keys);
    expect(accountStrings['zh']!.keys.toSet(), keys);
  });

  test('the switch registers this phone with its real address, and removes it again', () async {
    final container = await signedIn();
    expect((await container.read(pushProvider.future)).available, isTrue);
    expect((await container.read(pushProvider.future)).enabled, isFalse);

    expect(await container.read(pushProvider.notifier).setEnabled(true), isTrue);
    expect(container.read(pushProvider).value!.enabled, isTrue);
    verify(() => alerts.registerPushDevice(platform: 'android', endpointOrToken: 'token-1')).called(1);

    phone.changes.add('token-2');
    await Future<void>.delayed(Duration.zero);
    verify(() => alerts.registerPushDevice(platform: 'android', endpointOrToken: 'token-2')).called(1);

    await container.read(pushProvider.notifier).setEnabled(false);
    verify(() => alerts.deletePushDevice('d-1')).called(1);
    expect(phone.forgotten, isTrue);
    expect(container.read(pushProvider).value!.enabled, isFalse);
  });

  test('the switch stays off when the phone does not allow notifications', () async {
    phone.token = null;
    final container = await signedIn();
    await container.read(pushProvider.future);
    expect(await container.read(pushProvider.notifier).setEnabled(true), isFalse);
    expect(container.read(pushProvider).value!.enabled, isFalse);
  });

  test('no switch when the server cannot send to phones', () async {
    when(() => alerts.canPushToPhones()).thenAnswer((_) async => false);
    final container = await signedIn();
    expect((await container.read(pushProvider.future)).available, isFalse);
  });

  test('signing out stops alerts on this phone, also when offline', () async {
    final container = await signedIn();
    await container.read(pushProvider.future);
    await container.read(pushProvider.notifier).setEnabled(true);
    when(() => alerts.deletePushDevice(any())).thenThrow(
      const ApiException(statusCode: 0, code: 'NETWORK_ERROR', message: 'offline'),
    );

    await container.read(authProvider.notifier).logout();
    expect(phone.forgotten, isTrue);
    expect(container.read(pushDeviceProvider).isOn, isFalse);
    expect(container.read(authProvider).value, isNull);
  });

  Future<void> show(WidgetTester tester, Widget screen) async {
    final router = GoRouter(routes: [
      GoRoute(path: '/', builder: (_, __) => screen),
      GoRoute(path: '/home', builder: (_, __) => const Text('home')),
      GoRoute(path: '/signin', builder: (_, __) => const Text('signin')),
    ]);
    await tester.pumpWidget(ProviderScope(
      overrides: overrides(),
      child: MaterialApp.router(
        locale: const Locale('en'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
        ],
        routerConfig: router,
      ),
    ));
    await tester.pumpAndSettle();
  }

  testWidgets('deleting the account needs the right password', (tester) async {
    when(() => auth.deleteAccount('wrong')).thenThrow(
      const ApiException(statusCode: 400, code: 'BAD_REQUEST', message: 'no'),
    );
    when(() => auth.deleteAccount('right')).thenAnswer((_) async {});
    await show(tester, const DeleteAccountScreen());

    final button = find.text('Delete my account');
    await tester.scrollUntilVisible(button, 200, scrollable: find.byType(Scrollable).first);
    await tester.enterText(find.byType(TextField), 'wrong');
    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(find.text('The password is not right'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'right');
    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(find.text('home'), findsOneWidget);
  });

  testWidgets('a forgotten password ends with the mailed link, not a token box', (tester) async {
    when(() => auth.forgotPassword(any())).thenAnswer((_) async => null);
    await show(tester, const ForgotPasswordScreen());
    await tester.enterText(find.byType(TextField), 'demo@bf-property.com');
    await tester.tap(find.byType(FilledButton));
    await tester.pumpAndSettle();
    expect(find.byType(TextField), findsNothing);
    expect(find.textContaining('we sent it a link'), findsOneWidget);
  });

  testWidgets('the app tells the server its language once, and survives going to the background', (tester) async {
    await prefs.setBool('bf_onboarding_seen', true);
    final users = MockUsers();
    when(() => users.setLocale(any())).thenAnswer((_) async {});
    when(users.getMe).thenAnswer((_) async => _user.copyWith(emailVerifiedAt: '2026-01-02T00:00:00Z'));
    when(() => alerts.listNotifications())
        .thenAnswer((_) async => const NotificationsPayload(items: [], unreadCount: 0));

    late WidgetRef ref;
    await tester.pumpWidget(ProviderScope(
      overrides: [...overrides(), userRepositoryProvider.overrideWithValue(users)],
      child: AppEvents(
        child: Consumer(builder: (_, r, __) {
          ref = r;
          return const SizedBox();
        }),
      ),
    ));
    await tester.pumpAndSettle();
    verify(() => users.setLocale('th')).called(1);

    await ref.read(settingsProvider.notifier).setLocale('zh');
    await tester.pumpAndSettle();
    verify(() => users.setLocale('zh')).called(1);

    // The link in the mail opened the website. Back in the app, the email shows as confirmed.
    expect(ref.read(authProvider).value!.isEmailVerified, isFalse);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pumpAndSettle();
    expect(ref.read(authProvider).value!.isEmailVerified, isTrue);
    verifyNever(() => users.setLocale('zh'));
  });

  testWidgets('an old listing asks its owner', (tester) async {
    var answer = '';
    PropertyModel listing(int status) => PropertyModel.fromJson({
          'id': 'p-1',
          'status': status,
          'asked_at': '2026-03-01T00:00:00Z',
        });
    expect(listing(1).copyWith(status: 2).askedAt, isNotNull);

    await show(
      tester,
      StillAvailableQuestion(property: listing(1), onYes: () => answer = 'yes', onNo: () => answer = 'no'),
    );
    expect(find.text('Is this still available?'), findsOneWidget);
    await tester.tap(find.text('Still available'));
    expect(answer, 'yes');
    await tester.tap(find.text('Sold or rented'));
    expect(answer, 'no');

    await show(tester, StillAvailableQuestion(property: listing(4), onYes: () {}, onNo: () {}));
    expect(find.textContaining('Hidden'), findsOneWidget);
  });
}
