import 'package:bank_bridge_india/core/constants/seed_data.dart';
import 'package:bank_bridge_india/core/services/url_launcher_service.dart';
import 'package:bank_bridge_india/core/utils/financial_math.dart';
import 'package:bank_bridge_india/core/utils/validators.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('FinancialMath', () {
    test('calculates reducing-balance EMI accurately', () {
      // ₹10,00,000 at 8.5% p.a. for 60 months ≈ ₹20,516.53
      final emi = FinancialMath.calculateMonthlyEmi(
        principal: 1000000,
        annualRatePercent: 8.5,
        tenureMonths: 60,
      );
      expect(emi, closeTo(20516.53, 0.5));
    });

    test('amortization schedule ends at zero balance', () {
      final summary = FinancialMath.buildSchedule(
        principal: 500000,
        annualRatePercent: 9.0,
        tenureMonths: 36,
        firstPaymentDate: DateTime(2027, 1, 1),
      );
      expect(summary.schedule.length, 36);
      expect(summary.schedule.last.balance, closeTo(0.0, 0.01));
      expect(summary.totalInterest, greaterThan(0));
      expect(summary.totalRepayment, closeTo(500000 + summary.totalInterest, 1));
    });

    test('calculates simple daily interest matching website formula', () {
      final estimate = FinancialMath.calculateSimpleDailyInterest(
        outstandingPrincipal: 100000,
        annualRatePercent: 10.0,
        startDate: DateTime(2026, 1, 1),
        plannedPayDate: DateTime(2026, 1, 31),
      );
      expect(estimate.days, 30);
      expect(estimate.interest, closeTo(100000 * 0.10 * 30 / 365, 0.01));
    });

    test('evaluates eligibility with FOIR and age check', () {
      final strong = FinancialMath.evaluateEligibility(
        loanType: 'Home',
        categoryMaxAmount: 10000000,
        lowestAnnualRate: 7.5,
        age: 30,
        monthlyIncome: 120000,
        existingMonthlyEmi: 10000,
        applicantType: 'Salaried Employee',
        creditHistory: 'Good',
        identityDocs: 'Available',
        addressProof: 'Available',
      );
      expect(strong.ageEligible, isTrue);
      expect(strong.score, greaterThanOrEqualTo(75));
      expect(strong.estimatedMaxLoan, greaterThan(0));

      final strained = FinancialMath.evaluateEligibility(
        loanType: 'Personal',
        categoryMaxAmount: 2500000,
        lowestAnnualRate: 10.5,
        age: 19,
        monthlyIncome: 20000,
        existingMonthlyEmi: 12000,
        applicantType: 'Student',
        creditHistory: 'Needs Improvement',
        identityDocs: 'Not Available',
        addressProof: 'Not Available',
      );
      expect(strained.score, lessThan(55));
    });
  });

  group('Seed data integrity', () {
    test('preserves all public, private, RRB, and loan records from index.html', () {
      final publicCount =
          BankBridgeSeedData.banks.where((b) => b.category == 'public').length;
      final privateCount =
          BankBridgeSeedData.banks.where((b) => b.category == 'private').length;
      expect(publicCount, 7);
      expect(privateCount, 6);
      expect(BankBridgeSeedData.allRrbs.length, 33);
      expect(BankBridgeSeedData.loanCategories.length, 9);
    });

    test('deduplicates Haryana Fatehabad district', () {
      final haryana = BankBridgeSeedData.districts['Haryana']!;
      expect(haryana.where((d) => d == 'Fatehabad').length, 1);
    });
  });

  group('UrlLauncherService & Validators', () {
    test('resolves direct official bank URL without appending PII', () {
      final link = UrlLauncherService.resolveLoanPortal(
        bankName: 'State Bank of India',
        officialWebsite: 'https://sbi.co.in/',
        loanType: 'Personal',
      );
      expect(link.isDirectProductUrl, isTrue);
      expect(link.url, startsWith('https://'));
      expect(link.url.contains('?'), isFalse);
    });

    test('validates Indian mobile and email formats', () {
      expect(AppValidators.email('user@example.com'), isNull);
      expect(AppValidators.email('bad-email'), isNotNull);
      expect(AppValidators.indianMobile('9876543210'), isNull);
      expect(AppValidators.indianMobile('12345'), isNotNull);
      expect(AppValidators.normalizePhoneE164('9876543210'), '+919876543210');
    });
  });
}
