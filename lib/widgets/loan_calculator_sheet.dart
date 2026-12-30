import 'package:flutter/material.dart';

import '../core/l10n/app_localizations.dart';
import '../core/theme/app_theme.dart';
import '../core/utils/currency_formatter.dart';
import '../core/utils/loan_calculator.dart';

class LoanCalculatorSheet extends StatefulWidget {
  final double initialPrice;
  final String currency;
  final Map<String, double>? rates;

  const LoanCalculatorSheet({
    super.key,
    required this.initialPrice,
    required this.currency,
    this.rates,
  });

  @override
  State<LoanCalculatorSheet> createState() => _LoanCalculatorSheetState();
}

class _LoanCalculatorSheetState extends State<LoanCalculatorSheet> {
  static const _termPresets = [15, 20, 25, 30];
  late final TextEditingController _priceCtrl;
  double _downPct = 15;
  double _interest = 5.5;
  int _years = 30;

  @override
  void initState() {
    super.initState();
    _priceCtrl = TextEditingController(
      text: widget.initialPrice.round().toString(),
    );
  }

  @override
  void dispose() {
    _priceCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final price = double.tryParse(_priceCtrl.text.trim()) ?? widget.initialPrice;
    final res = LoanCalculator.calculate(
      propertyPrice: price,
      downPaymentPercent: _downPct,
      annualInterestPercent: _interest,
      years: _years,
    );
    final totalCost = (res.loanAmount + res.totalInterest).clamp(1, double.infinity);
    final principalFrac = (res.loanAmount / totalCost).clamp(0.0, 1.0);
    final principalPct = (principalFrac * 100).round();
    final interestPct = 100 - principalPct;

    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 16,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 14),
                decoration: BoxDecoration(
                  color: Colors.grey.withValues(alpha: 0.35),
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
            Text(
              l10n.tr('loanCalculator'),
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _priceCtrl,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(labelText: '${l10n.tr('price')} (THB)'),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 14),
            Text(l10n.tr('loanYearsPreset'), style: Theme.of(context).textTheme.labelMedium),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              children: _termPresets
                  .map(
                    (yr) => ChoiceChip(
                      label: Text('$yr'),
                      selected: _years == yr,
                      onSelected: (_) => setState(() => _years = yr),
                    ),
                  )
                  .toList(),
            ),
            const SizedBox(height: 14),
            Text('${l10n.tr('downPayment')}: ${_downPct.round()}%'),
            Slider(
              value: _downPct,
              min: 0,
              max: 80,
              divisions: 80,
              onChanged: (v) => setState(() => _downPct = v),
            ),
            Text('${l10n.tr('interestRate')}: ${_interest.toStringAsFixed(1)}%'),
            Slider(
              value: _interest,
              min: 0,
              max: 15,
              divisions: 150,
              onChanged: (v) => setState(() => _interest = v),
            ),
            Text('${l10n.tr('loanYears')}: $_years'),
            Slider(
              value: _years.toDouble(),
              min: 1,
              max: 35,
              divisions: 34,
              onChanged: (v) => setState(() => _years = v.round()),
            ),
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppTheme.teal.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppTheme.teal.withValues(alpha: 0.45)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l10n.tr('monthlyPayment')),
                  const SizedBox(height: 4),
                  Text(
                    CurrencyFormatter.format(
                      res.monthlyPayment,
                      widget.currency,
                      customRates: widget.rates,
                    ),
                    key: const Key('monthly_payment_value'),
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                          color: AppTheme.teal,
                          fontWeight: FontWeight.w700,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('${l10n.tr('principal')} ($principalPct%)', style: Theme.of(context).textTheme.bodySmall),
                Text('${l10n.tr('interest')} ($interestPct%)', style: Theme.of(context).textTheme.bodySmall),
              ],
            ),
            const SizedBox(height: 6),
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: Row(
                children: [
                  Expanded(
                    flex: principalPct.clamp(1, 99),
                    child: Container(height: 9, color: AppTheme.navy),
                  ),
                  Expanded(
                    flex: interestPct.clamp(1, 99),
                    child: Container(height: 9, color: const Color(0xFFF59E0B)),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _StatTile(
                    label: l10n.tr('loanAmount'),
                    value: CurrencyFormatter.format(
                      res.loanAmount,
                      widget.currency,
                      customRates: widget.rates,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _StatTile(
                    label: l10n.tr('totalInterest'),
                    value: CurrencyFormatter.format(
                      res.totalInterest,
                      widget.currency,
                      customRates: widget.rates,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  final String label;
  final String value;
  const _StatTile({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 2),
          Text(
            value,
            style: const TextStyle(
              fontWeight: FontWeight.w600,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}
