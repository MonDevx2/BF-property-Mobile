import 'package:bfproperty/core/l10n/app_localizations.dart';
import 'package:bfproperty/core/utils/social_share.dart';
import 'package:bfproperty/models/growth_models.dart';
import 'package:bfproperty/widgets/loan_calculator_sheet.dart';
import 'package:bfproperty/widgets/social_share_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _wrap(Widget child) {
  return MaterialApp(
    locale: const Locale('en'),
    supportedLocales: const [Locale('en'), Locale('th'), Locale('zh')],
    localizationsDelegates: const [
      AppLocalizations.delegate,
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    home: Scaffold(body: child),
  );
}

void main() {
  test('SocialShareHelper builds encoded HTTPS URLs and rejects unsafe schemes', () {
    expect(SocialShareHelper.isValidShareUrl('https://bf-property.example/properties/home'), isTrue);
    expect(SocialShareHelper.isValidShareUrl('http://localhost:3000/properties/home'), isTrue);
    expect(SocialShareHelper.isValidShareUrl('javascript:alert(1)'), isFalse);
    expect(
      SocialShareHelper.buildTargets(url: 'javascript:alert(1)', title: 'Bad'),
      isNull,
    );

    final targets = SocialShareHelper.buildTargets(
      url: 'https://bf-property.example/properties/sky-condo',
      title: 'Sky Condo Bangkok',
      caption: 'Sky Condo Bangkok #BFproperty',
      hashtags: ['BFproperty', 'Bangkok'],
    );
    expect(targets, isNotNull);
    expect(targets!.facebook.host, 'www.facebook.com');
    expect(targets.line.host, 'social-plugins.line.me');
    expect(targets.x.host, 'twitter.com');
    expect(targets.whatsapp.host, 'wa.me');
    expect(targets.telegram.host, 't.me');
  });

  test('BankInterestRate parses JSON and resolves localized names/notes', () {
    final bank = BankInterestRate.fromJson({
      'id': 'b1',
      'code': 'GHB',
      'name_th': 'ธนาคารอาคารสงเคราะห์ (ธอส.)',
      'name_en': 'GH Bank (GHB)',
      'brand_color': '#F97316',
      'mrr_rate': 6.545,
      'promo_rate_3y': 2.9,
      'effective_rate': 4.65,
      'max_ltv_percent': 100,
      'max_term_years': 40,
      'note_th': 'โปร 3 ปี',
      'note_en': '3Y promo',
      'is_active': true,
      'sort_order': 1,
    });
    expect(bank.code, 'GHB');
    expect(bank.localizedName('th'), 'ธนาคารอาคารสงเคราะห์ (ธอส.)');
    expect(bank.localizedName('en'), 'GH Bank (GHB)');
    expect(bank.brandColorValue, 0xFFF97316);
  });

  test('AppLocalizations keeps exact key parity for v2.4 keys across en, th, zh', () {
    final enKeys = AppLocalizations.keysFor('en');
    expect(AppLocalizations.keysFor('th'), equals(enKeys));
    expect(AppLocalizations.keysFor('zh'), equals(enKeys));
  });

  testWidgets('SocialShareSheet displays all 5 platforms, caption, and copy buttons',
      (tester) async {
    await tester.pumpWidget(
      _wrap(
        SocialShareSheet(
          title: 'Share to Social Media',
          shareTitle: 'Grand Residence',
          shareUrl: 'https://bf-property.example/properties/grand-residence',
          caption: 'Grand Residence for sale #BFproperty',
          ogImageUrl: 'https://bf-property.example/properties/grand-residence/opengraph-image',
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('share_channel_line')), findsOneWidget);
    expect(find.byKey(const Key('share_channel_facebook')), findsOneWidget);
    expect(find.byKey(const Key('share_channel_x')), findsOneWidget);
    expect(find.byKey(const Key('share_channel_whatsapp')), findsOneWidget);
    expect(find.byKey(const Key('share_channel_telegram')), findsOneWidget);
    expect(find.byKey(const Key('share_copy_caption_btn')), findsOneWidget);
    expect(find.byKey(const Key('share_copy_link_btn')), findsOneWidget);
  });

  testWidgets('LoanCalculatorSheet switches bank rates and expands comparison list',
      (tester) async {
    const banks = [
      BankInterestRate(
        id: 'b1',
        code: 'GHB',
        nameTh: 'ธอส.',
        nameEn: 'GH Bank (GHB)',
        brandColor: '#F97316',
        mrrRate: 6.545,
        promoRate3y: 2.9,
        effectiveRate: 4.65,
        maxLtvPercent: 100,
        maxTermYears: 40,
      ),
      BankInterestRate(
        id: 'b2',
        code: 'KBANK',
        nameTh: 'กสิกรไทย',
        nameEn: 'Kasikornbank',
        brandColor: '#138F2D',
        mrrRate: 7.18,
        promoRate3y: 3.25,
        effectiveRate: 5.1,
        maxLtvPercent: 90,
        maxTermYears: 30,
      ),
    ];

    await tester.pumpWidget(
      _wrap(
        const LoanCalculatorSheet(
          initialPrice: 4000000,
          currency: 'THB',
          bankRates: banks,
        ),
      ),
    );
    await tester.pumpAndSettle();

    final paymentFinder = find.byKey(const Key('monthly_payment_value'));
    final initialText = tester.widget<Text>(paymentFinder).data;

    await tester.tap(find.byKey(const Key('bank_chip_KBANK')));
    await tester.pumpAndSettle();
    final updatedText = tester.widget<Text>(paymentFinder).data;
    expect(updatedText, isNot(equals(initialText)));

    await tester.ensureVisible(find.byKey(const Key('compare_all_banks_toggle')));
    await tester.tap(find.byKey(const Key('compare_all_banks_toggle')));
    await tester.pumpAndSettle();
    expect(find.text('Lowest'), findsOneWidget);
  });
}
