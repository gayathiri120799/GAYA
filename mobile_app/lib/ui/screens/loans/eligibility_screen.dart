import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/seed_data.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/financial_math.dart';
import '../../../core/utils/validators.dart';
import '../../../providers/banking_data_provider.dart';
import '../../widgets/common_widgets.dart';
import 'eligibility_result_screen.dart';

class EligibilityScreen extends StatefulWidget {
  const EligibilityScreen({
    super.key,
    required this.loanType,
    this.preferredBankName,
    this.lowestRate,
  });

  final String loanType;
  final String? preferredBankName;
  final double? lowestRate;

  @override
  State<EligibilityScreen> createState() => _EligibilityScreenState();
}

class _EligibilityScreenState extends State<EligibilityScreen> {
  final _formKey = GlobalKey<FormState>();
  final _ageController = TextEditingController(text: '28');
  final _incomeController = TextEditingController(text: '50000');
  final _existingEmiController = TextEditingController(text: '5000');

  late String _loanType;
  String _applicantType = 'Salaried Employee';
  String _creditHistory = 'Good';
  String _identityDocs = 'Available';
  String _addressProof = 'Available';

  static const _applicantTypes = [
    'Student',
    'Salaried Employee',
    'Government Employee',
    'Business Professional',
    'Self Employed',
    'Farmer / Agriculturist',
  ];

  static const _creditOptions = [
    'Good',
    'Average',
    'Limited Credit History',
    'Needs Improvement',
  ];

  static const _docOptions = [
    'Available',
    'Partially Available',
    'Not Available',
  ];

  @override
  void initState() {
    super.initState();
    _loanType = widget.loanType;
  }

  @override
  void dispose() {
    _ageController.dispose();
    _incomeController.dispose();
    _existingEmiController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final banking = context.watch<BankingDataProvider>();
    final bestBank = banking.lowestRateBank(_loanType);
    final bankName = widget.preferredBankName ?? bestBank?.name ?? 'State Bank of India';
    final rate = widget.lowestRate ?? bestBank?.rateForLoan(_loanType) ?? 8.50;

    return Scaffold(
      appBar: AppBar(title: const Text('Loan Eligibility Check')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 32),
          children: [
            NoticeBanner(
              tone: NoticeTone.info,
              title: 'Preliminary Estimate Only',
              message:
                  'Comparing for $_loanType Loan (indicative best rate ${rate.toStringAsFixed(2)}% at $bankName). Final approval is made solely by the bank.',
            ),
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    DropdownButtonFormField<String>(
                      initialValue: _loanType,
                      decoration: const InputDecoration(
                        labelText: 'Loan Category',
                        prefixIcon: Icon(Icons.account_balance_wallet_outlined),
                      ),
                      items: BankBridgeSeedData.loanCategories.keys
                          .map((k) => DropdownMenuItem(value: k, child: Text('$k Loan')))
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setState(() => _loanType = v);
                      },
                    ),
                    const SizedBox(height: 14),
                    DropdownButtonFormField<String>(
                      initialValue: _applicantType,
                      decoration: const InputDecoration(
                        labelText: 'Applicant Type',
                        prefixIcon: Icon(Icons.work_outline_rounded),
                      ),
                      items: _applicantTypes
                          .map((t) => DropdownMenuItem(value: t, child: Text(t)))
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setState(() => _applicantType = v);
                      },
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _ageController,
                      keyboardType: TextInputType.number,
                      validator: AppValidators.age,
                      decoration: const InputDecoration(
                        labelText: 'Age (years)',
                        prefixIcon: Icon(Icons.cake_outlined),
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _incomeController,
                      keyboardType: TextInputType.number,
                      validator: (v) => AppValidators.positiveAmount(v),
                      decoration: const InputDecoration(
                        labelText: 'Monthly Net Income (₹)',
                        prefixIcon: Icon(Icons.currency_rupee_rounded),
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _existingEmiController,
                      keyboardType: TextInputType.number,
                      validator: (v) {
                        final parsed = double.tryParse((v ?? '').trim());
                        if (parsed == null || parsed < 0) {
                          return 'Enter 0 or your total existing monthly EMIs.';
                        }
                        return null;
                      },
                      decoration: const InputDecoration(
                        labelText: 'Existing Monthly Loan EMIs (₹)',
                        helperText: 'Enter 0 if you have no active loan EMIs.',
                        prefixIcon: Icon(Icons.receipt_long_outlined),
                      ),
                    ),
                    const SizedBox(height: 14),
                    DropdownButtonFormField<String>(
                      initialValue: _creditHistory,
                      decoration: const InputDecoration(
                        labelText: 'Credit History',
                        prefixIcon: Icon(Icons.trending_up_rounded),
                      ),
                      items: _creditOptions
                          .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setState(() => _creditHistory = v);
                      },
                    ),
                    const SizedBox(height: 14),
                    DropdownButtonFormField<String>(
                      initialValue: _identityDocs,
                      decoration: const InputDecoration(
                        labelText: 'Identity Documents (readiness)',
                        prefixIcon: Icon(Icons.badge_outlined),
                      ),
                      items: _docOptions
                          .map((d) => DropdownMenuItem(value: d, child: Text(d)))
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setState(() => _identityDocs = v);
                      },
                    ),
                    const SizedBox(height: 14),
                    DropdownButtonFormField<String>(
                      initialValue: _addressProof,
                      decoration: const InputDecoration(
                        labelText: 'Address Proof (readiness)',
                        prefixIcon: Icon(Icons.home_outlined),
                      ),
                      items: _docOptions
                          .map((d) => DropdownMenuItem(value: d, child: Text(d)))
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setState(() => _addressProof = v);
                      },
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 18),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: BrandColors.green,
                minimumSize: const Size(double.infinity, 52),
              ),
              onPressed: () {
                if (!_formKey.currentState!.validate()) return;
                final age = int.parse(_ageController.text.trim());
                final income = double.parse(_incomeController.text.trim());
                final existingEmi = double.parse(_existingEmiController.text.trim());
                final assessment = FinancialMath.evaluateEligibility(
                  loanType: _loanType,
                  categoryMaxAmount: banking.loanMaxAmount(_loanType),
                  lowestAnnualRate: rate,
                  age: age,
                  monthlyIncome: income,
                  existingMonthlyEmi: existingEmi,
                  applicantType: _applicantType,
                  creditHistory: _creditHistory,
                  identityDocs: _identityDocs,
                  addressProof: _addressProof,
                );
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => EligibilityResultScreen(
                      loanType: _loanType,
                      bankName: bankName,
                      bankCategory: bestBank?.category ?? 'public',
                      officialWebsite:
                          bestBank?.officialWebsite ?? 'https://sbi.co.in/',
                      loanApplicationUrl: bestBank?.loanApplicationUrl,
                      indicativeRate: rate,
                      assessment: assessment,
                    ),
                  ),
                );
              },
              icon: const Icon(Icons.analytics_outlined),
              label: const Text('Calculate Eligibility Score'),
            ),
            const SizedBox(height: 10),
            const NoticeBanner(
              tone: NoticeTone.warning,
              title: 'Privacy Note',
              message:
                  'Do NOT enter Aadhaar numbers, PAN numbers, bank OTPs, or passwords. This check runs entirely on-device.',
            ),
          ],
        ),
      ),
    );
  }
}
