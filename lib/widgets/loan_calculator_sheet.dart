import 'package:flutter/material.dart';

import '../core/l10n/app_localizations.dart';
import '../core/theme/app_theme.dart';
import '../core/utils/currency_formatter.dart';
import '../core/utils/financial_tools.dart';
import '../core/utils/loan_calculator.dart';
import '../models/growth_models.dart';

enum _FinancialMode { mortgage, dsr, transfer, yield }

class LoanCalculatorSheet extends StatefulWidget {
  final double initialPrice;
  final String currency;
  final Map<String, double>? rates;
  final List<BankInterestRate> bankRates;

  const LoanCalculatorSheet({
    super.key,
    required this.initialPrice,
    required this.currency,
    this.rates,
    this.bankRates = const [],
  });

  @override
  State<LoanCalculatorSheet> createState() => _LoanCalculatorSheetState();
}

class _LoanCalculatorSheetState extends State<LoanCalculatorSheet> {
  static const _termPresets = [15, 20, 25, 30];
  _FinancialMode _mode = _FinancialMode.mortgage;
  late final TextEditingController _priceCtrl;
  late final TextEditingController _incomeCtrl;
  late final TextEditingController _debtCtrl;
  late final TextEditingController _rentCtrl;
  late final TextEditingController _appraisedCtrl;
  double _downPct = 15;
  double _interest = 5.5;
  int _years = 30;
  double _dsrPercent = 40;
  bool _useStampDuty = false;
  bool _useGovStimulus = true;
  bool _splitHalf = true;
  double _vacancyRate = 8;
  String _selectedBankCode = 'CUSTOM';
  bool _usePromo = true;
  bool _showCompare = false;

  @override
  void initState() {
    super.initState();
    final p = widget.initialPrice > 0 ? widget.initialPrice : 3000000;
    _priceCtrl = TextEditingController(text: p.round().toString());
    _appraisedCtrl = TextEditingController(text: p.round().toString());
    _incomeCtrl = TextEditingController(text: '85000');
    _debtCtrl = TextEditingController(text: '10000');
    _rentCtrl = TextEditingController(text: ((p * 0.005).round()).clamp(8000, 500000).toString());
    if (widget.bankRates.isNotEmpty) {
      _selectedBankCode = widget.bankRates.first.code;
      _interest = widget.bankRates.first.promoRate3y;
    }
  }

  @override
  void dispose() {
    _priceCtrl.dispose();
    _appraisedCtrl.dispose();
    _incomeCtrl.dispose();
    _debtCtrl.dispose();
    _rentCtrl.dispose();
    super.dispose();
  }

  void _selectBank(BankInterestRate bank) {
    setState(() {
      _selectedBankCode = bank.code;
      _interest = _usePromo ? bank.promoRate3y : bank.effectiveRate;
      if (_years > bank.maxTermYears) {
        _years = bank.maxTermYears;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final langCode = Localizations.localeOf(context).languageCode;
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

    final affordability = calculateAffordability(
      monthlyIncome: double.tryParse(_incomeCtrl.text.trim()) ?? 0,
      monthlyDebt: double.tryParse(_debtCtrl.text.trim()) ?? 0,
      dsrPercent: _dsrPercent,
      interestRatePercent: _interest,
      years: _years,
      downPaymentPercent: _downPct,
    );
    final transfer = calculateLandTransferFees(
      salePrice: price,
      appraisedValue: double.tryParse(_appraisedCtrl.text.trim()) ?? price,
      loanAmount: res.loanAmount,
      useStampDuty: _useStampDuty,
      useGovStimulus: _useGovStimulus,
      splitTransferHalf: _splitHalf,
    );
    final yieldRes = calculateRentalYield(
      propertyPrice: price,
      monthlyRent: double.tryParse(_rentCtrl.text.trim()) ?? 0,
      annualCommonFee: 24000,
      annualMaintenanceAndTax: 12000,
      vacancyRatePercent: _vacancyRate,
      downPaymentPercent: _downPct,
      interestRatePercent: _interest,
      years: _years,
    );

    BankInterestRate? selectedBank;
    for (final b in widget.bankRates) {
      if (b.code == _selectedBankCode) {
        selectedBank = b;
        break;
      }
    }

    final comparisons = widget.bankRates.map((bank) {
      final appliedRate = _usePromo ? bank.promoRate3y : bank.effectiveRate;
      final calc = LoanCalculator.calculate(
        propertyPrice: price,
        downPaymentPercent: _downPct,
        annualInterestPercent: appliedRate,
        years: _years > bank.maxTermYears ? bank.maxTermYears : _years,
      );
      return (bank: bank, appliedRate: appliedRate, monthly: calc.monthlyPayment);
    }).toList()
      ..sort((a, b) => a.monthly.compareTo(b.monthly));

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
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: SegmentedButton<_FinancialMode>(
                key: const Key('financial_mode_selector'),
                showSelectedIcon: false,
                segments: [
                  ButtonSegment(
                    value: _FinancialMode.mortgage,
                    label: Text(l10n.tr('finTabMortgage'), maxLines: 1, overflow: TextOverflow.ellipsis),
                  ),
                  ButtonSegment(
                    value: _FinancialMode.dsr,
                    label: Text(l10n.tr('finTabDsr'), maxLines: 1, overflow: TextOverflow.ellipsis),
                  ),
                  ButtonSegment(
                    value: _FinancialMode.transfer,
                    label: Text(l10n.tr('finTabTransfer'), maxLines: 1, overflow: TextOverflow.ellipsis),
                  ),
                  ButtonSegment(
                    value: _FinancialMode.yield,
                    label: Text(l10n.tr('finTabYield'), maxLines: 1, overflow: TextOverflow.ellipsis),
                  ),
                ],
                selected: {_mode},
                style: const ButtonStyle(
                  visualDensity: VisualDensity.compact,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  padding: WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: 6)),
                ),
                onSelectionChanged: (s) => setState(() => _mode = s.first),
              ),
            ),
            if (_mode == _FinancialMode.dsr) ...[
              const SizedBox(height: 14),
              TextField(
                controller: _incomeCtrl,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(labelText: l10n.tr('finMonthlyIncome')),
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _debtCtrl,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(labelText: l10n.tr('finMonthlyDebt')),
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 10),
              Text('${l10n.tr('finDsrLimit')}: ${_dsrPercent.round()}%'),
              Slider(
                value: _dsrPercent,
                min: 20,
                max: 70,
                divisions: 10,
                onChanged: (v) => setState(() => _dsrPercent = v),
              ),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppTheme.teal.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppTheme.teal.withValues(alpha: 0.45)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(l10n.tr('finMaxPropertyPrice')),
                    Text(
                      CurrencyFormatter.format(
                        affordability.maxPropertyPrice.toDouble(),
                        widget.currency,
                        customRates: widget.rates,
                      ),
                      key: const Key('dsr_max_price_value'),
                      style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                            color: AppTheme.teal,
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: _StatTile(
                      label: l10n.tr('finMaxMonthly'),
                      value: CurrencyFormatter.format(
                        affordability.maxMonthlyPayment.toDouble(),
                        widget.currency,
                        customRates: widget.rates,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _StatTile(
                      label: l10n.tr('loanAmount'),
                      value: CurrencyFormatter.format(
                        affordability.maxLoanAmount.toDouble(),
                        widget.currency,
                        customRates: widget.rates,
                      ),
                    ),
                  ),
                ],
              ),
            ] else if (_mode == _FinancialMode.transfer) ...[
              const SizedBox(height: 14),
              TextField(
                controller: _priceCtrl,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(labelText: l10n.tr('finSalePrice')),
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _appraisedCtrl,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(labelText: l10n.tr('finAppraisedValue')),
                onChanged: (_) => setState(() {}),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(l10n.tr('finGovStimulus'), style: const TextStyle(fontSize: 13)),
                value: _useGovStimulus,
                onChanged: (v) => setState(() => _useGovStimulus = v),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(l10n.tr('finSplitHalf'), style: const TextStyle(fontSize: 13)),
                value: _splitHalf,
                onChanged: (v) => setState(() => _splitHalf = v),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(l10n.tr('finStampDutyToggle'), style: const TextStyle(fontSize: 13)),
                value: _useStampDuty,
                onChanged: (v) => setState(() => _useStampDuty = v),
              ),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppTheme.navy.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      transfer.stimulusApplied
                          ? l10n.tr('finStimulusApplied')
                          : l10n.tr('finStandardRates'),
                      style: TextStyle(
                        fontSize: 12,
                        color: transfer.stimulusApplied ? const Color(0xFF059669) : Colors.grey.shade700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Expanded(
                          child: _StatTile(
                            label: l10n.tr('finBuyerTotal'),
                            value: CurrencyFormatter.format(
                              transfer.buyerTotal.toDouble(),
                              widget.currency,
                              customRates: widget.rates,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _StatTile(
                            label: l10n.tr('finSellerTotal'),
                            value: CurrencyFormatter.format(
                              transfer.sellerTaxAndFeeTotal.toDouble(),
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
            ] else if (_mode == _FinancialMode.yield) ...[
              const SizedBox(height: 14),
              TextField(
                controller: _priceCtrl,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(labelText: '${l10n.tr('price')} (THB)'),
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _rentCtrl,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(labelText: l10n.tr('finMonthlyRent')),
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 8),
              Text('${l10n.tr('finVacancyRate')}: ${_vacancyRate.round()}%'),
              Slider(
                value: _vacancyRate,
                min: 0,
                max: 40,
                divisions: 40,
                onChanged: (v) => setState(() => _vacancyRate = v),
              ),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppTheme.teal.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(l10n.tr('finNetYield')),
                    Text(
                      '${yieldRes.netYieldPercent.toStringAsFixed(2)}% / yr',
                      key: const Key('yield_net_pct_value'),
                      style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                            color: AppTheme.teal,
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: _StatTile(
                      label: l10n.tr('finGrossYield'),
                      value: '${yieldRes.grossYieldPercent.toStringAsFixed(2)}%',
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _StatTile(
                      label: l10n.tr('finMonthlyCashFlow'),
                      value: CurrencyFormatter.format(
                        yieldRes.monthlyCashFlow.toDouble(),
                        widget.currency,
                        customRates: widget.rates,
                      ),
                    ),
                  ),
                ],
              ),
            ] else ...[
            if (widget.bankRates.isNotEmpty) ...[
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      l10n.tr('selectBankRate'),
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                  ),
                  SegmentedButton<bool>(
                    segments: [
                      ButtonSegment<bool>(value: true, label: Text(l10n.tr('promo3y'))),
                      ButtonSegment<bool>(value: false, label: Text(l10n.tr('longTermRate'))),
                    ],
                    selected: {_usePromo},
                    style: const ButtonStyle(
                      visualDensity: VisualDensity.compact,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    onSelectionChanged: (sel) {
                      final nextPromo = sel.first;
                      setState(() {
                        _usePromo = nextPromo;
                        if (selectedBank != null) {
                          _interest = nextPromo
                              ? selectedBank.promoRate3y
                              : selectedBank.effectiveRate;
                        }
                      });
                    },
                  ),
                ],
              ),
              const SizedBox(height: 8),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final bank in widget.bankRates) ...[
                      ChoiceChip(
                        key: Key('bank_chip_${bank.code}'),
                        avatar: CircleAvatar(
                          radius: 6,
                          backgroundColor: Color(bank.brandColorValue),
                        ),
                        label: Text(
                          '${bank.code} ${(_usePromo ? bank.promoRate3y : bank.effectiveRate).toStringAsFixed(2)}%',
                        ),
                        selected: _selectedBankCode == bank.code,
                        onSelected: (_) => _selectBank(bank),
                      ),
                      const SizedBox(width: 6),
                    ],
                    ChoiceChip(
                      label: Text(l10n.tr('customRate')),
                      selected: _selectedBankCode == 'CUSTOM',
                      onSelected: (_) => setState(() => _selectedBankCode = 'CUSTOM'),
                    ),
                  ],
                ),
              ),
              if (selectedBank != null) ...[
                const SizedBox(height: 8),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Theme.of(context)
                        .colorScheme
                        .surfaceContainerHighest
                        .withValues(alpha: 0.45),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: Color(selectedBank.brandColorValue).withValues(alpha: 0.45),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        selectedBank.localizedName(langCode),
                        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'MRR ${selectedBank.mrrRate.toStringAsFixed(3)}% · '
                        '${l10n.tr('maxLtv')} ${selectedBank.maxLtvPercent}% · '
                        '${l10n.tr('maxTerm')} ${selectedBank.maxTermYears}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      if (selectedBank.localizedNote(langCode).isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          selectedBank.localizedNote(langCode),
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 11),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ],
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
            Text('${l10n.tr('interestRate')}: ${_interest.toStringAsFixed(2)}%'),
            Slider(
              value: _interest.clamp(0.0, 15.0),
              min: 0,
              max: 15,
              divisions: 300,
              onChanged: (v) => setState(() {
                _selectedBankCode = 'CUSTOM';
                _interest = v;
              }),
            ),
            Text('${l10n.tr('loanYears')}: $_years'),
            Slider(
              value: _years.toDouble().clamp(1.0, 40.0),
              min: 1,
              max: 40,
              divisions: 39,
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
            if (comparisons.isNotEmpty) ...[
              const SizedBox(height: 12),
              InkWell(
                key: const Key('compare_all_banks_toggle'),
                borderRadius: BorderRadius.circular(10),
                onTap: () => setState(() => _showCompare = !_showCompare),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '${l10n.tr('compareAllBanks')} (${comparisons.length})',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      Icon(_showCompare ? Icons.expand_less : Icons.expand_more),
                    ],
                  ),
                ),
              ),
              if (_showCompare) ...[
                for (var i = 0; i < comparisons.length; i++)
                  InkWell(
                    onTap: () => _selectBank(comparisons[i].bank),
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 6),
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(10),
                        color: _selectedBankCode == comparisons[i].bank.code
                            ? AppTheme.navy.withValues(alpha: 0.08)
                            : Theme.of(context)
                                .colorScheme
                                .surfaceContainerHighest
                                .withValues(alpha: 0.35),
                      ),
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 5,
                            backgroundColor: Color(comparisons[i].bank.brandColorValue),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Flexible(
                                      child: Text(
                                        comparisons[i].bank.localizedName(langCode),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12.5),
                                      ),
                                    ),
                                    if (i == 0) ...[
                                      const SizedBox(width: 6),
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFF059669),
                                          borderRadius: BorderRadius.circular(999),
                                        ),
                                        child: Text(
                                          l10n.tr('lowestPayment'),
                                          style: const TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.w700),
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                                Text(
                                  '${comparisons[i].appliedRate.toStringAsFixed(2)}% · MRR ${comparisons[i].bank.mrrRate.toStringAsFixed(3)}%',
                                  style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 11),
                                ),
                              ],
                            ),
                          ),
                          Text(
                            CurrencyFormatter.format(
                              comparisons[i].monthly,
                              widget.currency,
                              customRates: widget.rates,
                            ),
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              color: AppTheme.teal,
                              fontFeatures: [FontFeature.tabularFigures()],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                Text(
                  l10n.tr('bankDisclaimer'),
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 11),
                ),
              ],
            ],
            ],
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
              fontWeight: FontWeight.w700,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}
