import 'dart:math' as math;

class MortgageResult {
  final double downPayment;
  final double loanAmount;
  final double monthlyPayment;
  final double firstMonthInterest;
  final double firstMonthPrincipal;
  final double totalInterest;

  const MortgageResult({
    required this.downPayment,
    required this.loanAmount,
    required this.monthlyPayment,
    required this.firstMonthInterest,
    required this.firstMonthPrincipal,
    required this.totalInterest,
  });
}

MortgageResult calculateMortgagePayment({
  required double propertyPrice,
  required double downPaymentPercent,
  required double interestRatePercent,
  required int years,
}) {
  final price = math.max(0.0, propertyPrice);
  final downPct = downPaymentPercent.clamp(0.0, 80.0);
  final rate = math.max(0.0, interestRatePercent);
  final yrs = years.clamp(1, 40);

  final downPayment = price * (downPct / 100.0);
  final loanAmount = math.max(0.0, price - downPayment);
  final months = yrs * 12;
  final monthlyRate = rate / 100.0 / 12.0;

  if (loanAmount == 0) {
    return MortgageResult(
      downPayment: downPayment,
      loanAmount: 0,
      monthlyPayment: 0,
      firstMonthInterest: 0,
      firstMonthPrincipal: 0,
      totalInterest: 0,
    );
  }

  final monthlyPayment = monthlyRate == 0
      ? loanAmount / months
      : (loanAmount * monthlyRate * math.pow(1 + monthlyRate, months)) /
          (math.pow(1 + monthlyRate, months) - 1);
  final firstMonthInterest = loanAmount * monthlyRate;
  final firstMonthPrincipal = math.max(0.0, monthlyPayment - firstMonthInterest);
  final totalInterest = math.max(0.0, monthlyPayment * months - loanAmount);

  return MortgageResult(
    downPayment: downPayment,
    loanAmount: loanAmount,
    monthlyPayment: monthlyPayment,
    firstMonthInterest: firstMonthInterest,
    firstMonthPrincipal: firstMonthPrincipal,
    totalInterest: totalInterest,
  );
}

class AffordabilityResult {
  final int maxMonthlyPayment;
  final int availableDebtCapacity;
  final int maxLoanAmount;
  final int maxPropertyPrice;
  final double dsrUsedPercent;

  const AffordabilityResult({
    required this.maxMonthlyPayment,
    required this.availableDebtCapacity,
    required this.maxLoanAmount,
    required this.maxPropertyPrice,
    required this.dsrUsedPercent,
  });
}

AffordabilityResult calculateAffordability({
  required double monthlyIncome,
  required double monthlyDebt,
  double dsrPercent = 40.0,
  required double interestRatePercent,
  required int years,
  double downPaymentPercent = 15.0,
}) {
  final income = math.max(0.0, monthlyIncome);
  final debt = math.max(0.0, monthlyDebt);
  final dsr = dsrPercent.clamp(10.0, 80.0);
  final rate = math.max(0.0, interestRatePercent);
  final yrs = years.clamp(1, 40);
  final downPct = downPaymentPercent.clamp(0.0, 80.0);

  final maxTotalDebt = income * (dsr / 100.0);
  final maxMonthlyPayment = math.max(0.0, maxTotalDebt - debt);
  final months = yrs * 12;
  final monthlyRate = rate / 100.0 / 12.0;

  double maxLoanAmount = 0;
  if (maxMonthlyPayment > 0) {
    if (monthlyRate == 0) {
      maxLoanAmount = maxMonthlyPayment * months;
    } else {
      final factor = math.pow(1 + monthlyRate, months).toDouble();
      maxLoanAmount = maxMonthlyPayment * ((factor - 1) / (monthlyRate * factor));
    }
  }

  final loanRatio = math.max(0.2, 1.0 - downPct / 100.0);
  final maxPropertyPrice = maxLoanAmount / loanRatio;
  final dsrUsedPercent =
      income > 0 ? math.min(100.0, ((debt + maxMonthlyPayment) / income) * 100.0) : 0.0;

  return AffordabilityResult(
    maxMonthlyPayment: maxMonthlyPayment.round(),
    availableDebtCapacity: maxTotalDebt.round(),
    maxLoanAmount: maxLoanAmount.round(),
    maxPropertyPrice: maxPropertyPrice.round(),
    dsrUsedPercent: (dsrUsedPercent * 10).round() / 10.0,
  );
}

class LandTransferFeeResult {
  final int transferFeeTotal;
  final int transferFeeBuyer;
  final int transferFeeSeller;
  final int mortgageFee;
  final int stampDuty;
  final int specificBusinessTax;
  final int buyerTotal;
  final int sellerTaxAndFeeTotal;
  final int grandTotal;
  final bool stimulusApplied;

  const LandTransferFeeResult({
    required this.transferFeeTotal,
    required this.transferFeeBuyer,
    required this.transferFeeSeller,
    required this.mortgageFee,
    required this.stampDuty,
    required this.specificBusinessTax,
    required this.buyerTotal,
    required this.sellerTaxAndFeeTotal,
    required this.grandTotal,
    required this.stimulusApplied,
  });
}

LandTransferFeeResult calculateLandTransferFees({
  required double salePrice,
  required double appraisedValue,
  double loanAmount = 0,
  required bool useStampDuty,
  required bool useGovStimulus,
  required bool splitTransferHalf,
}) {
  final sale = math.max(0.0, salePrice);
  final appraised = math.max(0.0, appraisedValue);
  final loan = math.max(0.0, loanAmount);
  final taxBase = math.max(sale, appraised);

  final stimulusApplied =
      useGovStimulus && sale > 0 && sale <= 7000000 && appraised <= 7000000;

  final transferRate = stimulusApplied ? 0.0001 : 0.02;
  final mortgageRate = stimulusApplied ? 0.0001 : 0.01;

  final transferFeeTotal = (appraised * transferRate).round();
  final transferFeeBuyer =
      splitTransferHalf ? (transferFeeTotal / 2).round() : transferFeeTotal;
  final transferFeeSeller = transferFeeTotal - transferFeeBuyer;

  final rawMortgageFee = (loan * mortgageRate).round();
  final mortgageFee =
      stimulusApplied ? rawMortgageFee : math.min(200000, rawMortgageFee);

  final specificBusinessTax = useStampDuty ? 0 : (taxBase * 0.033).round();
  final stampDuty = useStampDuty ? (taxBase * 0.005).round() : 0;

  final buyerTotal = transferFeeBuyer + mortgageFee;
  final sellerTaxAndFeeTotal = transferFeeSeller + specificBusinessTax + stampDuty;

  return LandTransferFeeResult(
    transferFeeTotal: transferFeeTotal,
    transferFeeBuyer: transferFeeBuyer,
    transferFeeSeller: transferFeeSeller,
    mortgageFee: mortgageFee,
    stampDuty: stampDuty,
    specificBusinessTax: specificBusinessTax,
    buyerTotal: buyerTotal,
    sellerTaxAndFeeTotal: sellerTaxAndFeeTotal,
    grandTotal: buyerTotal + sellerTaxAndFeeTotal,
    stimulusApplied: stimulusApplied,
  );
}

class RentalYieldResult {
  final int grossAnnualRent;
  final int effectiveAnnualRent;
  final int annualExpenses;
  final int netOperatingIncome;
  final double grossYieldPercent;
  final double netYieldPercent;
  final int monthlyCashFlow;
  final int annualCashFlow;
  final int cashInvested;
  final double cashOnCashPercent;
  final double? paybackYears;

  const RentalYieldResult({
    required this.grossAnnualRent,
    required this.effectiveAnnualRent,
    required this.annualExpenses,
    required this.netOperatingIncome,
    required this.grossYieldPercent,
    required this.netYieldPercent,
    required this.monthlyCashFlow,
    required this.annualCashFlow,
    required this.cashInvested,
    required this.cashOnCashPercent,
    required this.paybackYears,
  });
}

RentalYieldResult calculateRentalYield({
  required double propertyPrice,
  required double monthlyRent,
  required double annualCommonFee,
  required double annualMaintenanceAndTax,
  required double vacancyRatePercent,
  required double downPaymentPercent,
  required double interestRatePercent,
  required int years,
}) {
  final price = math.max(0.0, propertyPrice);
  final rent = math.max(0.0, monthlyRent);
  final commonFee = math.max(0.0, annualCommonFee);
  final maint = math.max(0.0, annualMaintenanceAndTax);
  final vacancy = vacancyRatePercent.clamp(0.0, 50.0);

  final grossAnnualRent = rent * 12;
  final effectiveAnnualRent = grossAnnualRent * (1 - vacancy / 100.0);
  final annualExpenses = commonFee + maint;
  final noi = effectiveAnnualRent - annualExpenses;

  final grossYieldPercent = price > 0 ? (grossAnnualRent / price) * 100.0 : 0.0;
  final netYieldPercent = price > 0 ? (noi / price) * 100.0 : 0.0;

  final mort = calculateMortgagePayment(
    propertyPrice: price,
    downPaymentPercent: downPaymentPercent,
    interestRatePercent: interestRatePercent,
    years: years,
  );
  final monthlyCashFlow = (noi / 12.0) - mort.monthlyPayment;
  final annualCashFlow = monthlyCashFlow * 12.0;
  final cashInvested = math.max(0.0, mort.downPayment);
  final cashOnCashPercent =
      cashInvested > 0 ? (annualCashFlow / cashInvested) * 100.0 : 0.0;
  final paybackYears = noi > 0 && price > 0 ? price / noi : null;

  return RentalYieldResult(
    grossAnnualRent: grossAnnualRent.round(),
    effectiveAnnualRent: effectiveAnnualRent.round(),
    annualExpenses: annualExpenses.round(),
    netOperatingIncome: noi.round(),
    grossYieldPercent: (grossYieldPercent * 100).round() / 100.0,
    netYieldPercent: (netYieldPercent * 100).round() / 100.0,
    monthlyCashFlow: monthlyCashFlow.round(),
    annualCashFlow: annualCashFlow.round(),
    cashInvested: cashInvested.round(),
    cashOnCashPercent: (cashOnCashPercent * 100).round() / 100.0,
    paybackYears: paybackYears != null ? (paybackYears * 10).round() / 10.0 : null,
  );
}
