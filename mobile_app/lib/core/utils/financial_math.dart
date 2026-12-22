import 'dart:math' as math;

class AmortizationRow {
  const AmortizationRow({
    required this.number,
    required this.paymentDate,
    required this.emi,
    required this.interest,
    required this.principal,
    required this.balance,
  });

  final int number;
  final DateTime paymentDate;
  final double emi;
  final double interest;
  final double principal;
  final double balance;
}

class EmiCalculationSummary {
  const EmiCalculationSummary({
    required this.principal,
    required this.annualRate,
    required this.monthlyRatePercent,
    required this.tenureMonths,
    required this.monthlyEmi,
    required this.totalInterest,
    required this.totalRepayment,
    required this.firstPaymentDate,
    required this.lastPaymentDate,
    required this.schedule,
  });

  final double principal;
  final double annualRate;
  final double monthlyRatePercent;
  final int tenureMonths;
  final double monthlyEmi;
  final double totalInterest;
  final double totalRepayment;
  final DateTime firstPaymentDate;
  final DateTime lastPaymentDate;
  final List<AmortizationRow> schedule;
}

class DailyInterestEstimate {
  const DailyInterestEstimate({
    required this.principal,
    required this.annualRate,
    required this.days,
    required this.interest,
    required this.totalPayable,
    required this.startDate,
    required this.payDate,
  });

  final double principal;
  final double annualRate;
  final int days;
  final double interest;
  final double totalPayable;
  final DateTime startDate;
  final DateTime payDate;
}

class EligibilityAssessment {
  const EligibilityAssessment({
    required this.score,
    required this.statusLabel,
    required this.summary,
    required this.estimatedMaxLoan,
    required this.maxRecommendedEmi,
    required this.foirPercent,
    required this.ageEligible,
    required this.explanations,
  });

  final int score;
  final String statusLabel;
  final String summary;
  final double estimatedMaxLoan;
  final double maxRecommendedEmi;
  final double foirPercent;
  final bool ageEligible;
  final List<String> explanations;
}

/// Core financial calculation utilities matching Bank Bridge India formulas.
class FinancialMath {
  const FinancialMath._();

  static DateTime addMonths(DateTime date, int months) {
    final totalMonths = date.year * 12 + (date.month - 1) + months;
    final targetYear = totalMonths ~/ 12;
    final targetMonth = (totalMonths % 12) + 1;
    final maxDay = DateTime(targetYear, targetMonth + 1, 0).day;
    final targetDay = math.min(date.day, maxDay);
    return DateTime(targetYear, targetMonth, targetDay);
  }

  /// Standard reducing-balance monthly EMI formula (same as index.html).
  static double calculateMonthlyEmi({
    required double principal,
    required double annualRatePercent,
    required int tenureMonths,
  }) {
    if (principal <= 0 || tenureMonths <= 0) return 0;
    if (annualRatePercent <= 0) return principal / tenureMonths;

    final monthlyRate = annualRatePercent / 1200.0;
    final factor = math.pow(1 + monthlyRate, tenureMonths).toDouble();
    return (principal * monthlyRate * factor) / (factor - 1);
  }

  static EmiCalculationSummary buildSchedule({
    required double principal,
    required double annualRatePercent,
    required int tenureMonths,
    DateTime? firstPaymentDate,
  }) {
    final first = firstPaymentDate ??
        DateTime(DateTime.now().year, DateTime.now().month + 1, 1);
    final monthlyRate = annualRatePercent / 1200.0;
    final emi = calculateMonthlyEmi(
      principal: principal,
      annualRatePercent: annualRatePercent,
      tenureMonths: tenureMonths,
    );

    double balance = principal;
    double cumulativeInterest = 0;
    double cumulativePayment = 0;
    final rows = <AmortizationRow>[];

    for (var i = 1; i <= tenureMonths; i++) {
      final monthlyInterest = balance * monthlyRate;
      double principalComponent = emi - monthlyInterest;
      if (i == tenureMonths || principalComponent > balance) {
        principalComponent = balance;
      }
      balance = math.max(0, balance - principalComponent);
      final payment =
          i == tenureMonths ? principalComponent + monthlyInterest : emi;
      cumulativeInterest += monthlyInterest;
      cumulativePayment += payment;

      rows.add(
        AmortizationRow(
          number: i,
          paymentDate: addMonths(first, i - 1),
          emi: payment,
          interest: monthlyInterest,
          principal: principalComponent,
          balance: balance,
        ),
      );
    }

    return EmiCalculationSummary(
      principal: principal,
      annualRate: annualRatePercent,
      monthlyRatePercent: annualRatePercent / 12.0,
      tenureMonths: tenureMonths,
      monthlyEmi: emi,
      totalInterest: cumulativeInterest,
      totalRepayment: cumulativePayment,
      firstPaymentDate: first,
      lastPaymentDate: addMonths(first, tenureMonths - 1),
      schedule: rows,
    );
  }

  /// Simple daily interest estimate (matches calculateDateInterest in index.html).
  static DailyInterestEstimate calculateSimpleDailyInterest({
    required double outstandingPrincipal,
    required double annualRatePercent,
    required DateTime startDate,
    required DateTime plannedPayDate,
  }) {
    final start = DateTime(startDate.year, startDate.month, startDate.day);
    final pay = DateTime(
      plannedPayDate.year,
      plannedPayDate.month,
      plannedPayDate.day,
    );
    final days = math.max(0, pay.difference(start).inDays);
    final interest =
        outstandingPrincipal * (annualRatePercent / 100.0) * (days / 365.0);
    return DailyInterestEstimate(
      principal: outstandingPrincipal,
      annualRate: annualRatePercent,
      days: days,
      interest: interest,
      totalPayable: outstandingPrincipal + interest,
      startDate: start,
      payDate: pay,
    );
  }

  /// Maximum loan principal supported by a given monthly EMI budget.
  static double maxPrincipalForEmi({
    required double maxMonthlyEmi,
    required double annualRatePercent,
    required int tenureMonths,
  }) {
    if (maxMonthlyEmi <= 0 || tenureMonths <= 0) return 0;
    if (annualRatePercent <= 0) return maxMonthlyEmi * tenureMonths;
    final r = annualRatePercent / 1200.0;
    final factor = math.pow(1 + r, tenureMonths).toDouble();
    return maxMonthlyEmi * (factor - 1) / (r * factor);
  }

  /// Enhanced indicative eligibility calculation combining the website's
  /// profile factors with age, monthly income, existing EMI obligations & FOIR.
  static EligibilityAssessment evaluateEligibility({
    required String loanType,
    required double categoryMaxAmount,
    required double lowestAnnualRate,
    required int age,
    required double monthlyIncome,
    required double existingMonthlyEmi,
    required String applicantType,
    required String creditHistory,
    required String identityDocs,
    required String addressProof,
    int defaultTenureMonths = 60,
  }) {
    int score = 50;
    final explanations = <String>[];

    // 1. Age check
    final bool ageEligible = age >= 21 && age <= 65;
    if (age >= 23 && age <= 58) {
      score += 12;
      explanations.add('Age ($age yrs): Well within typical bank lending age range (21–65).');
    } else if (ageEligible) {
      score += 6;
      explanations.add('Age ($age yrs): Eligible, though longer tenures may be limited.');
    } else if (age >= 18) {
      score -= 8;
      explanations.add('Age ($age yrs): Below 21 or above 65 — many banks require a co-applicant.');
    } else {
      score -= 25;
      explanations.add('Age ($age yrs): Applicants must be at least 18 years old.');
    }

    // 2. Income & Existing Obligations (FOIR — Fixed Obligation to Income Ratio)
    final safeIncome = math.max(0.0, monthlyIncome);
    final foirPercent =
        safeIncome > 0 ? (existingMonthlyEmi / safeIncome) * 100.0 : 100.0;
    final availableForNewEmi =
        math.max(0.0, (safeIncome * 0.50) - existingMonthlyEmi);

    if (safeIncome >= 100000) {
      score += 14;
      explanations.add('Income: Strong monthly income band supports higher loan capacity.');
    } else if (safeIncome >= 50000) {
      score += 10;
      explanations.add('Income: Healthy monthly income for standard retail loan limits.');
    } else if (safeIncome >= 25000) {
      score += 5;
      explanations.add('Income: Moderate income; loan amount may be sized conservatively.');
    } else {
      score -= 8;
      explanations.add('Income: Low monthly income; banks may ask for a co-applicant or lower amount.');
    }

    if (foirPercent <= 25) {
      score += 10;
      explanations.add(
        'Existing Obligations: Low FOIR (${foirPercent.toStringAsFixed(0)}%) leaves comfortable repayment room.',
      );
    } else if (foirPercent <= 45) {
      score += 4;
      explanations.add(
        'Existing Obligations: Moderate FOIR (${foirPercent.toStringAsFixed(0)}%). Keep EMIs under 50% of income.',
      );
    } else {
      score -= 14;
      explanations.add(
        'Existing Obligations: High FOIR (${foirPercent.toStringAsFixed(0)}%) significantly reduces new loan capacity.',
      );
    }

    // 3. Credit history
    switch (creditHistory) {
      case 'Good':
        score += 10;
        explanations.add('Credit History: Good history helps qualify for lower indicative rates.');
      case 'Average':
        score += 3;
        explanations.add('Credit History: Average profile; lenders may review income stability closely.');
      case 'Limited Credit History':
        explanations.add('Credit History: Limited history; secured options or co-applicant may help.');
      default:
        score -= 12;
        explanations.add('Credit History: Needs improvement — improving repayments boosts approval odds.');
    }

    // 4. Documents readiness
    if (identityDocs == 'Available' && addressProof == 'Available') {
      score += 6;
      explanations.add('Documents: Identity and address proofs ready for bank-side KYC.');
    } else if (identityDocs == 'Not Available' || addressProof == 'Not Available') {
      score -= 10;
      explanations.add('Documents: Missing identity or address proof will delay bank KYC verification.');
    } else {
      explanations.add('Documents: Partial documents — gather remaining proofs before applying.');
    }

    // 5. Applicant type note
    if (applicantType == 'Student' && loanType == 'Education') {
      score += 5;
      explanations.add('Applicant Fit: Student profile aligns with Education Loan (parent co-applicant usual).');
    } else if (applicantType == 'Farmer / Agriculturist' &&
        loanType == 'Agriculture') {
      score += 6;
      explanations.add('Applicant Fit: Agriculturist profile aligns with Agriculture Loan schemes.');
    } else if (applicantType == 'Government Employee' ||
        applicantType == 'Salaried Employee') {
      score += 4;
      explanations.add('Applicant Fit: Salaried/government income is generally viewed favorably.');
    }

    final clampedScore = score.clamp(0, 100);
    final rawMaxLoan = maxPrincipalForEmi(
      maxMonthlyEmi: availableForNewEmi,
      annualRatePercent: lowestAnnualRate,
      tenureMonths: defaultTenureMonths,
    );
    final estimatedMaxLoan = math.min(categoryMaxAmount, rawMaxLoan);

    String statusLabel;
    String summary;
    if (clampedScore >= 75 && ageEligible) {
      statusLabel = 'Good Preliminary Eligibility';
      summary =
          'Your indicative profile looks strong for a $loanType Loan. Final eligibility, rate, and sanction are decided solely by the bank.';
    } else if (clampedScore >= 55 && age >= 18) {
      statusLabel = 'Possible Eligibility';
      summary =
          'You may qualify subject to bank credit policy, KYC, and document verification. Reducing existing EMIs can improve capacity.';
    } else {
      statusLabel = 'More Verification Required';
      summary =
          'Your indicative profile may face stricter lender checks. Consider a co-applicant, smaller amount, or longer tenure before applying.';
    }

    return EligibilityAssessment(
      score: clampedScore,
      statusLabel: statusLabel,
      summary: summary,
      estimatedMaxLoan: estimatedMaxLoan,
      maxRecommendedEmi: availableForNewEmi,
      foirPercent: foirPercent.clamp(0, 100),
      ageEligible: ageEligible,
      explanations: explanations,
    );
  }
}
