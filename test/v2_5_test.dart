import 'package:bfproperty/core/l10n/app_localizations.dart';
import 'package:bfproperty/core/utils/financial_tools.dart';
import 'package:bfproperty/core/utils/qr_matrix.dart';
import 'package:bfproperty/models/growth_models.dart';
import 'package:bfproperty/models/search_filter.dart';
import 'package:bfproperty/widgets/bf_bottom_nav_bar.dart';
import 'package:bfproperty/widgets/loan_calculator_sheet.dart';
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
  group('v2.5 financial tools', () {
    test('calculateAffordability computes max monthly payment and price', () {
      final res = calculateAffordability(
        monthlyIncome: 85000,
        monthlyDebt: 10000,
        dsrPercent: 40,
        interestRatePercent: 5.5,
        years: 30,
        downPaymentPercent: 15,
      );
      expect(res.maxMonthlyPayment, 24000);
      expect(res.availableDebtCapacity, 34000);
      expect(res.maxLoanAmount, greaterThan(0));
      expect(res.maxPropertyPrice, greaterThan(res.maxLoanAmount));
      expect(res.dsrUsedPercent, closeTo(40.0, 0.1));
    });

    test('calculateLandTransferFees handles stimulus cap and tax toggle', () {
      final stimulus = calculateLandTransferFees(
        salePrice: 3500000,
        appraisedValue: 3500000,
        loanAmount: 3000000,
        useStampDuty: false,
        useGovStimulus: true,
        splitTransferHalf: true,
      );
      expect(stimulus.stimulusApplied, isTrue);
      expect(stimulus.transferFeeTotal, 350);
      expect(stimulus.mortgageFee, 300);
      expect(stimulus.specificBusinessTax, (3500000 * 0.033).round());
      expect(stimulus.stampDuty, 0);

      final standard = calculateLandTransferFees(
        salePrice: 10000000,
        appraisedValue: 10000000,
        loanAmount: 8000000,
        useStampDuty: true,
        useGovStimulus: true,
        splitTransferHalf: true,
      );
      expect(standard.stimulusApplied, isFalse);
      expect(standard.transferFeeTotal, 200000);
      expect(standard.mortgageFee, 80000);
      expect(standard.specificBusinessTax, 0);
      expect(standard.stampDuty, (10000000 * 0.005).round());
    });

    test('calculateRentalYield computes gross, net yield, and payback', () {
      final res = calculateRentalYield(
        propertyPrice: 5000000,
        monthlyRent: 25000,
        annualCommonFee: 24000,
        annualMaintenanceAndTax: 12000,
        vacancyRatePercent: 8,
        downPaymentPercent: 20,
        interestRatePercent: 5.5,
        years: 30,
      );
      expect(res.grossYieldPercent, closeTo(6.0, 0.01));
      expect(res.netYieldPercent, lessThan(res.grossYieldPercent));
      expect(res.netYieldPercent, greaterThan(0));
      expect(res.paybackYears, isNotNull);
      expect(res.paybackYears!, greaterThan(0));
    });
  });

  test('encodeQrMatrix produces valid v1 matrix with exact ISO/IEC 18004 format bits', () {
    final matrix = encodeQrMatrix('https://bf.test');
    final size = matrix.length;
    expect(size, 21);
    expect(matrix[0].length, 21);

    // Top-left finder pattern checks
    expect(matrix[0][0], isTrue);
    expect(matrix[0][6], isTrue);
    expect(matrix[6][0], isTrue);
    expect(matrix[1][1], isFalse);
    expect(matrix[3][3], isTrue);

    // Dark module
    expect(matrix[size - 8][8], isTrue);

    // Exact format info bits for ECC-L Mask 0 (0x77c4): bit 0 LSB = false, bit 14 MSB = true
    expect(matrix[0][8], isFalse);
    expect(matrix[8][size - 1], isFalse);
    expect(matrix[8][0], isTrue);
    expect(matrix[size - 1][8], isTrue);
  });

  test('v2.5 models parse JSON and SearchFilter serializes transit/radius params', () {
    final station = TransitStation.fromJson({
      'code': 'BTS_E5',
      'line': 'BTS_SUKHUMVIT',
      'line_name': 'BTS Sukhumvit',
      'line_color': '#78B833',
      'name_th': 'อารีย์',
      'name_en': 'Ari',
      'latitude': 13.7796,
      'longitude': 100.5446,
    });
    expect(station.code, 'BTS_E5');
    expect(station.localizedName('th'), 'อารีย์');
    expect(station.localizedName('en'), 'Ari');

    final reviews = AgentReviewsResponse.fromJson({
      'agent_id': 'a1',
      'avg_rating': 5,
      'review_count': 1,
      'can_review': true,
      'items': [
        {
          'id': 'r1',
          'agent_id': 'a1',
          'reviewer_id': 'u1',
          'reviewer_name': 'Alice',
          'rating': 5,
          'comment': 'Great service',
          'is_verified_interaction': true,
        },
      ],
    });
    expect(reviews.avgRating, 5.0);
    expect(reviews.canReview, isTrue);
    expect(reviews.items.single.comment, 'Great service');

    final point = PriceHistoryPoint.fromJson({
      'id': 'p1',
      'property_id': 'prop1',
      'price': 12500000,
      'note': 'Price drop',
      'recorded_at': '2026-12-01T00:00:00Z',
    });
    expect(point.price, 12500000);

    final lead = AgentLead.fromJson({
      'id': 'l1',
      'owner_id': 'a1',
      'contact_name': 'Somchai',
      'stage': 'new',
      'budget': 8500000,
    });
    expect(lead.copyWith(stage: 'viewing').stage, 'viewing');

    final event = CalendarEventItem.fromJson({
      'id': 'e1',
      'source': 'viewing',
      'title': 'Condo Viewing',
      'date': '2027-01-09',
      'time_label': '13:00',
      'status': 'confirmed',
      'counterparty_name': 'Somchai',
    });
    expect(event.title, 'Condo Viewing');

    const filter = SearchFilter(transitStation: 'BTS_E5', radiusKm: 1.5);
    expect(filter.hasMapBounds, isTrue);
    final params = filter.toQueryParams();
    expect(params['transit_station'], 'BTS_E5');
    expect(params['radius_km'], 1.5);
  });

  testWidgets('LoanCalculatorSheet switches across all 4 financial suite modes', (tester) async {
    await tester.pumpWidget(
      _wrap(
        const LoanCalculatorSheet(
          initialPrice: 3500000,
          currency: 'THB',
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('monthly_payment_value')), findsOneWidget);

    await tester.tap(find.text('DSR'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('dsr_max_price_value')), findsOneWidget);

    await tester.tap(find.text('Transfer'));
    await tester.pumpAndSettle();
    expect(find.text('0.01% stimulus applied'), findsOneWidget);

    await tester.tap(find.text('Yield'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('yield_net_pct_value')), findsOneWidget);
  });

  testWidgets('BfBottomNavBar renders 5 tabs and triggers onTap callback', (tester) async {
    int tapped = -1;
    await tester.pumpWidget(
      _wrap(
        Align(
          alignment: Alignment.bottomCenter,
          child: BfBottomNavBar(
            currentIndex: 0,
            onTap: (idx) => tapped = idx,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    for (var i = 0; i < 5; i++) {
      expect(find.byKey(Key('bottom_nav_tab_$i')), findsOneWidget);
    }

    await tester.tap(find.byKey(const Key('bottom_nav_tab_3')));
    await tester.pumpAndSettle();
    expect(tapped, 3);
  });
}
