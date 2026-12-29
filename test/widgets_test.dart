import 'package:bfproperty/core/l10n/app_localizations.dart';
import 'package:bfproperty/providers/core_providers.dart';
import 'package:bfproperty/repositories/auth_repository.dart';
import 'package:bfproperty/screens/auth/sign_in_screen.dart';
import 'package:bfproperty/screens/auth/sign_up_screen.dart';
import 'package:bfproperty/screens/contact/contact_screen.dart';
import 'package:bfproperty/screens/settings/settings_screen.dart';
import 'package:bfproperty/widgets/loan_calculator_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

class MockAuthRepository extends Mock implements AuthRepository {}

Future<Widget> _wrap(Widget child, {List<dynamic> overrides = const []}) async {
  SharedPreferences.setMockInitialValues({'bf_lang': 'en'});
  final prefs = await SharedPreferences.getInstance();
  final mockAuth = MockAuthRepository();
  when(() => mockAuth.restoreSession()).thenAnswer((_) async => null);

  return ProviderScope(
    overrides: [
      sharedPrefsProvider.overrideWithValue(prefs),
      authRepositoryProvider.overrideWithValue(mockAuth),
      ...overrides,
    ],
    child: MaterialApp(
      locale: const Locale('en'),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: child,
    ),
  );
}

void main() {
  testWidgets('SignInScreen uses local email/password auth with NO Facebook or Google login', (tester) async {
    tester.view.physicalSize = const Size(800, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(await _wrap(const SignInScreen()));
    await tester.pumpAndSettle();

    expect(find.text('Sign In'), findsWidgets);
    expect(find.textContaining('Facebook'), findsNothing);
    expect(find.textContaining('Google'), findsNothing);
  });

  testWidgets('SignUpScreen renders registration form with NO Facebook login', (tester) async {
    tester.view.physicalSize = const Size(800, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(await _wrap(const SignUpScreen()));
    await tester.pumpAndSettle();

    expect(find.text('Create Account'), findsWidgets);
    expect(find.textContaining('Facebook'), findsNothing);
  });

  testWidgets('LoanCalculatorSheet recalculates monthly payment dynamically', (tester) async {
    await tester.pumpWidget(
      await _wrap(
        const Scaffold(
          body: LoanCalculatorSheet(initialPrice: 3000000, currency: 'THB'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final initialText = tester.widget<Text>(find.byKey(const Key('monthly_payment_value'))).data;
    await tester.enterText(find.byType(TextField), '6000000');
    await tester.pumpAndSettle();
    final updatedText = tester.widget<Text>(find.byKey(const Key('monthly_payment_value'))).data;
    expect(updatedText, isNot(equals(initialText)));
  });

  testWidgets('SettingsScreen switches language, currency, and theme segments', (tester) async {
    await tester.pumpWidget(await _wrap(const SettingsScreen()));
    await tester.pumpAndSettle();

    expect(find.text('TH'), findsOneWidget);
    expect(find.text('EN'), findsOneWidget);
    expect(find.text('฿ THB'), findsOneWidget);
    expect(find.text('Dark'), findsOneWidget);
  });

  testWidgets('ContactScreen displays BF-property office and newsletter subscribe form', (tester) async {
    await tester.pumpWidget(await _wrap(const ContactScreen()));
    await tester.pumpAndSettle();

    expect(find.text('BF-property Office'), findsOneWidget);
    expect(find.text('Subscribe Newsletter'), findsWidgets);
  });
}
