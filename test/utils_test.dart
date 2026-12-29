import 'package:bfproperty/core/l10n/app_localizations.dart';
import 'package:bfproperty/core/utils/currency_formatter.dart';
import 'package:bfproperty/core/utils/loan_calculator.dart';
import 'package:bfproperty/core/utils/thai_provinces.dart';
import 'package:bfproperty/core/utils/validators.dart';
import 'package:bfproperty/models/exchange_rates.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('CurrencyFormatter converts and formats THB/USD/CNY with live rates', () {
    expect(CurrencyFormatter.format(3500000, 'THB'), '฿3,500,000');
    expect(CurrencyFormatter.format(1000000, 'USD'), r'$29,400');
    expect(CurrencyFormatter.format(1000000, 'CNY'), '¥206,000');
    expect(
      CurrencyFormatter.format(
        1000000,
        'USD',
        customRates: const {'THB': 1.0, 'USD': 0.03, 'CNY': 0.2},
      ),
      r'$30,000',
    );
    expect(CurrencyFormatter.formatCompact(4500000, 'THB'), '฿4.50M');
    expect(CurrencyFormatter.convert(-10, 'THB'), 0);

    final parsed = ExchangeRates.fromJson({
      'base': 'THB',
      'rates': {'THB': 1.0, 'USD': 0.029369, 'CNY': 0.196796},
      'thb_per_unit': {'THB': 1.0, 'USD': 34.0495, 'CNY': 5.0814},
      'source': 'open.er-api.com',
      'is_live': true,
      'updated_at': '2026-12-29T00:02:31Z',
    });
    expect(parsed.isLive, isTrue);
    expect(parsed.source, 'open.er-api.com');
    expect(parsed.rateLine('USD'), '1 USD = ฿34.05');
    expect(parsed.rateLine('CNY'), '1 CNY = ฿5.08');
  });

  test('LoanCalculator computes PMT and handles 0% interest', () {
    final res = LoanCalculator.calculate(
      propertyPrice: 3000000,
      downPaymentPercent: 20,
      annualInterestPercent: 6,
      years: 30,
    );
    expect(res.loanAmount, 2400000);
    expect(res.monthlyPayment, closeTo(14389.21, 1.0));
    expect(res.firstMonthInterest, closeTo(12000, 1.0));

    final zero = LoanCalculator.calculate(
      propertyPrice: 1200000,
      downPaymentPercent: 0,
      annualInterestPercent: 0,
      years: 10,
    );
    expect(zero.monthlyPayment, closeTo(10000, 0.01));
    expect(zero.totalInterest, 0);
  });

  test('Validators reject bad input and accept valid input', () {
    expect(Validators.email('bad'), isNotNull);
    expect(Validators.email('good@example.com'), isNull);
    expect(Validators.password('123', minLength: 8), isNotNull);
    expect(Validators.password('Password123!', minLength: 8), isNull);
    expect(Validators.positiveNumber('0'), isNotNull);
    expect(Validators.positiveNumber('250'), isNull);
  });

  test('ThaiProvinces has all 77 unique provinces and canonical amenities', () {
    expect(ThaiProvinces.all.length, 77);
    expect(ThaiProvinces.all.toSet().length, 77);
    expect(ThaiProvinces.all, contains('บึงกาฬ'));
    expect(ThaiProvinces.furnitureOptions.length, 9);
    expect(ThaiProvinces.centralServices.length, 5);
  });

  test('AppLocalizations maintains exact key parity across TH, EN, and ZH', () {
    final enKeys = AppLocalizations.keysFor('en');
    final thKeys = AppLocalizations.keysFor('th');
    final zhKeys = AppLocalizations.keysFor('zh');
    expect(thKeys, equals(enKeys));
    expect(zhKeys, equals(enKeys));

    const l10n = AppLocalizations(Locale('th'));
    expect(l10n.propertyTypeLabel(3), 'คอนโด');
    expect(l10n.sizeUnit(3), 'ตร.ม.');
  });
}
