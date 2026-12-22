import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/financial_math.dart';
import '../../../core/utils/formatters.dart';
import '../../../providers/app_state_provider.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/banking_data_provider.dart';
import '../../widgets/common_widgets.dart';
import '../emi/emi_calculator_screen.dart';

class EligibilityResultScreen extends StatelessWidget {
  const EligibilityResultScreen({
    super.key,
    required this.loanType,
    required this.bankName,
    required this.bankCategory,
    required this.officialWebsite,
    this.loanApplicationUrl,
    required this.indicativeRate,
    required this.assessment,
  });

  final String loanType;
  final String bankName;
  final String bankCategory;
  final String officialWebsite;
  final String? loanApplicationUrl;
  final double indicativeRate;
  final EligibilityAssessment assessment;

  @override
  Widget build(BuildContext context) {
    final banking = context.read<BankingDataProvider>();
    final auth = context.read<AuthProvider>();
    final appState = context.read<AppStateProvider>();

    final Color scoreColor = assessment.score >= 75
        ? BrandColors.green
        : assessment.score >= 55
            ? BrandColors.orange
            : BrandColors.red;

    return Scaffold(
      appBar: AppBar(title: const Text('Eligibility Result')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(22),
              child: Column(
                children: [
                  SizedBox(
                    width: 132,
                    height: 132,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        CircularProgressIndicator(
                          value: assessment.score / 100.0,
                          strokeWidth: 12,
                          backgroundColor: scoreColor.withValues(alpha: 0.14),
                          valueColor: AlwaysStoppedAnimation(scoreColor),
                        ),
                        Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                '${assessment.score}%',
                                style: TextStyle(
                                  fontSize: 32,
                                  fontWeight: FontWeight.w900,
                                  color: scoreColor,
                                ),
                              ),
                              const Text(
                                'Indicative',
                                style: TextStyle(fontSize: 11),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    assessment.statusLabel,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                          color: scoreColor,
                        ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    assessment.summary,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: StatTile(
                  label: 'Preferred Bank',
                  value: bankName,
                  icon: Icons.account_balance,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: StatTile(
                  label: 'Lowest Rate',
                  value: AppFormatters.percent(indicativeRate),
                  valueColor: BrandColors.green,
                  icon: Icons.percent,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: StatTile(
                  label: 'Est. Max Loan',
                  value: AppFormatters.compactInr(assessment.estimatedMaxLoan),
                  valueColor: BrandColors.navy,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: StatTile(
                  label: 'Existing FOIR',
                  value: '${assessment.foirPercent.toStringAsFixed(0)}%',
                  valueColor: assessment.foirPercent <= 45
                      ? BrandColors.green
                      : BrandColors.red,
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Score Breakdown & Explanation',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 10),
                  ...assessment.explanations.map(
                    (line) => Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(Icons.check_circle_outline_rounded,
                              size: 18, color: scoreColor),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              line,
                              style: Theme.of(context).textTheme.bodyMedium,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Official Bank KYC & Apply Action
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [BrandColors.navyDark, BrandColors.navy],
              ),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Ready to Apply Officially?',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Continue to $bankName\'s official HTTPS portal. The bank performs its own KYC, document checks, and final loan approval decision. No personal data is transmitted in the link.',
                  style: const TextStyle(color: Colors.white70, fontSize: 13, height: 1.4),
                ),
                const SizedBox(height: 14),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: BrandColors.green,
                    foregroundColor: Colors.white,
                    minimumSize: const Size(double.infinity, 50),
                  ),
                  onPressed: () async {
                    final ok = await banking.openOfficialPortal(
                      userId: auth.userId,
                      bankName: bankName,
                      bankCategory: bankCategory,
                      officialWebsite: officialWebsite,
                      loanApplicationUrl: loanApplicationUrl,
                      loanType: loanType,
                      indicativeRate: indicativeRate,
                      state: appState.selectedState,
                      district: appState.selectedDistrict,
                    );
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          ok
                              ? 'Redirected to $bankName\'s official KYC/application portal.'
                              : 'Could not open official bank portal.',
                        ),
                      ),
                    );
                  },
                  icon: const Icon(Icons.verified_user_outlined),
                  label: const Text('KYC & Apply Loan'),
                ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    side: const BorderSide(color: Colors.white54),
                  ),
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => EmiCalculatorScreen(
                        initialLoanType: loanType,
                        initialRate: indicativeRate,
                        initialAmount: assessment.estimatedMaxLoan > 0
                            ? assessment.estimatedMaxLoan
                            : 500000,
                      ),
                    ),
                  ),
                  icon: const Icon(Icons.calculate_outlined),
                  label: const Text('Calculate EMI for This Estimate'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          const NoticeBanner(
            tone: NoticeTone.warning,
            title: 'Important Disclaimer',
            message:
                'This score is an estimate — not a loan approval or credit decision. Bank Bridge India does not conduct Aadhaar verification.',
          ),
        ],
      ),
    );
  }
}
