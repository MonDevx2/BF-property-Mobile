import 'dart:math';

class LoanResult {
  final double downPayment;
  final double loanAmount;
  final double monthlyPayment;
  final double firstMonthInterest;
  final double firstMonthPrincipal;
  final double totalInterest;

  const LoanResult({
    required this.downPayment,
    required this.loanAmount,
    required this.monthlyPayment,
    required this.firstMonthInterest,
    required this.firstMonthPrincipal,
    required this.totalInterest,
  });
}

class LoanCalculator {
  LoanCalculator._();

  static LoanResult calculate({
    required double propertyPrice,
    required double downPaymentPercent,
    required double annualInterestPercent,
    required int years,
  }) {
    final price = max(0.0, propertyPrice);
    final downPct = downPaymentPercent.clamp(0.0, 99.0);
    final rate = max(0.0, annualInterestPercent);
    final termYears = years.clamp(1, 40);

    final downPayment = price * (downPct / 100.0);
    final loanAmount = max(0.0, price - downPayment);
    final totalMonths = termYears * 12;
    final monthlyRate = rate / 100.0 / 12.0;

    if (loanAmount == 0) {
      return LoanResult(
        downPayment: downPayment,
        loanAmount: 0,
        monthlyPayment: 0,
        firstMonthInterest: 0,
        firstMonthPrincipal: 0,
        totalInterest: 0,
      );
    }

    final monthlyPayment = monthlyRate == 0
        ? loanAmount / totalMonths
        : loanAmount *
            (monthlyRate * pow(1 + monthlyRate, totalMonths)) /
            (pow(1 + monthlyRate, totalMonths) - 1);

    final firstMonthInterest = loanAmount * monthlyRate;
    final firstMonthPrincipal = max(0.0, monthlyPayment - firstMonthInterest);
    final totalInterest = max(0.0, (monthlyPayment * totalMonths) - loanAmount);

    return LoanResult(
      downPayment: downPayment,
      loanAmount: loanAmount,
      monthlyPayment: monthlyPayment,
      firstMonthInterest: firstMonthInterest,
      firstMonthPrincipal: firstMonthPrincipal,
      totalInterest: totalInterest,
    );
  }
}
