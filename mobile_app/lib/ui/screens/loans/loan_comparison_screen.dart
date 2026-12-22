import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import '../../../core/constants/seed_data.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/models/user_data_models.dart';
import '../../../providers/app_state_provider.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/banking_data_provider.dart';
import '../../../providers/subscription_provider.dart';
import '../../widgets/common_widgets.dart';
import '../subscription/premium_screen.dart';
import 'eligibility_screen.dart';

class LoanComparisonScreen extends StatefulWidget {
  const LoanComparisonScreen({super.key, required this.loanType});
  final String loanType;

  @override
  State<LoanComparisonScreen> createState() => _LoanComparisonScreenState();
}

class _LoanComparisonScreenState extends State<LoanComparisonScreen> {
  late String _loanType;
  late double _amount;
  int _tenureMonths = 60;
  bool _includeStateRrbs = true;

  @override
  void initState() {
    super.initState();
    _loanType = widget.loanType;
    _amount = _defaultAmount(_loanType);
  }

  double _defaultAmount(String type) {
    switch (type) {
      case 'Home':
        return 2500000;
      case 'Education':
        return 800000;
      case 'Vehicle':
        return 700000;
      case 'Business':
        return 1000000;
      case 'Agriculture':
        return 300000;
      case 'Gold':
        return 200000;
      default:
        return 500000;
    }
  }

  @override
  Widget build(BuildContext context) {
    final banking = context.watch<BankingDataProvider>();
    final appState = context.watch<AppStateProvider>();
    final auth = context.watch<AuthProvider>();
    final sub = context.watch<SubscriptionProvider>();
    final maxAllowed = banking.loanMaxAmount(_loanType);
    if (_amount > maxAllowed) _amount = maxAllowed;

    final entries = banking.compareRates(
      loanType: _loanType,
      loanAmount: _amount,
      tenureMonths: _tenureMonths,
      state: _includeStateRrbs ? appState.selectedState : null,
    );
    final best = entries.isNotEmpty ? entries.first : null;

    return Scaffold(
      appBar: AppBar(
        title: Text('$_loanType Loan Rates'),
        actions: [
          IconButton(
            tooltip: 'Save comparison',
            onPressed: best == null
                ? null
                : () async {
                    await banking.saveComparison(
                      userId: auth.userId,
                      loanType: _loanType,
                      state: appState.selectedState,
                      district: appState.selectedDistrict,
                      loanAmount: _amount,
                      tenureMonths: _tenureMonths,
                      entries: entries,
                    );
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Loan comparison saved to your dashboard.'),
                      ),
                    );
                  },
            icon: const Icon(Icons.bookmark_add_outlined),
          ),
          IconButton(
            tooltip: 'Share comparison report',
            onPressed: best == null
                ? null
                : () {
                    if (!sub.isPro && sub.isConfigured) {
                      Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const PremiumScreen()),
                      );
                      return;
                    }
                    _shareComparison(entries);
                  },
            icon: const Icon(Icons.ios_share_rounded),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 30),
        children: [
          // Controls Card
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  DropdownButtonFormField<String>(
                    initialValue: _loanType,
                    decoration: const InputDecoration(
                      labelText: 'Loan Category',
                      prefixIcon: Icon(Icons.category_outlined),
                    ),
                    items: BankBridgeSeedData.loanCategories.keys
                        .map((k) => DropdownMenuItem(value: k, child: Text('$k Loan')))
                        .toList(),
                    onChanged: (v) {
                      if (v == null) return;
                      setState(() {
                        _loanType = v;
                        _amount = _defaultAmount(v);
                      });
                    },
                  ),
                  const SizedBox(height: 14),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Loan Amount',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                      Text(
                        AppFormatters.inr(_amount),
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          color: BrandColors.navy,
                          fontSize: 15,
                        ),
                      ),
                    ],
                  ),
                  Slider(
                    value: _amount,
                    min: 50000,
                    max: maxAllowed,
                    divisions: 40,
                    activeColor: BrandColors.orange,
                    onChanged: (v) => setState(() => _amount = (v / 10000).round() * 10000.0),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Repayment Tenure',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                      Text(
                        '${(_tenureMonths / 12).toStringAsFixed(_tenureMonths % 12 == 0 ? 0 : 1)} yrs ($_tenureMonths mo)',
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          color: BrandColors.navy,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    children: [12, 36, 60, 84, 120, 180, 240, 360].map((m) {
                      final selected = _tenureMonths == m;
                      return ChoiceChip(
                        label: Text('${m ~/ 12}Y'),
                        selected: selected,
                        onSelected: (_) => setState(() => _tenureMonths = m),
                        selectedColor: BrandColors.navy,
                        labelStyle: TextStyle(
                          color: selected ? Colors.white : BrandColors.navy,
                          fontWeight: FontWeight.w700,
                        ),
                      );
                    }).toList(),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text('Include ${appState.selectedState} RRBs'),
                    value: _includeStateRrbs,
                    onChanged: (v) => setState(() => _includeStateRrbs = v),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),

          if (best != null)
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [BrandColors.green, BrandColors.greenLight],
                ),
                borderRadius: BorderRadius.circular(18),
              ),
              child: Row(
                children: [
                  const Icon(Icons.star_rounded, color: Colors.white, size: 32),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'PREFERABLE • LOWEST INDICATIVE RATE',
                          style: TextStyle(
                            color: Colors.white70,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.7,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          '${best.bankName} — ${AppFormatters.percent(best.annualRate)} p.a.',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          'Est. EMI: ${AppFormatters.inr(best.monthlyEmi)}/mo • Total Interest: ${AppFormatters.compactInr(best.totalInterest)}',
                          style: const TextStyle(color: Colors.white, fontSize: 12.5),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 12),

          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: BrandColors.orange,
                  ),
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => EligibilityScreen(
                        loanType: _loanType,
                        preferredBankName: best?.bankName,
                        lowestRate: best?.annualRate,
                      ),
                    ),
                  ),
                  icon: const Icon(Icons.verified_outlined, size: 18),
                  label: const Text('Check Eligibility'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          const NoticeBanner(
            tone: NoticeTone.warning,
            title: 'Estimates vs Actual Bank Offers',
            message:
                'PREFERABLE indicates the lowest displayed indicative rate only. Actual sanctioned interest rates depend on credit score, income, and bank policy.',
          ),
          const SizedBox(height: 14),

          // Ranked comparison cards
          ...List.generate(entries.length, (i) {
            final item = entries[i];
            final isDark = Theme.of(context).brightness == Brightness.dark;
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Card(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                  side: BorderSide(
                    color: item.isPreferable
                        ? BrandColors.green
                        : (isDark ? BrandColors.darkBorder : BrandColors.lightBorder),
                    width: item.isPreferable ? 1.8 : 1,
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(15),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          CircleAvatar(
                            radius: 14,
                            backgroundColor: item.isPreferable
                                ? BrandColors.green
                                : BrandColors.navy.withValues(alpha: 0.12),
                            child: Text(
                              '${i + 1}',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                color: item.isPreferable
                                    ? Colors.white
                                    : BrandColors.navy,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              item.bankName,
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                          ),
                          if (item.isPreferable)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 9,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: BrandColors.green,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: const Text(
                                'PREFERABLE',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: _MetricPair(
                              label: 'Annual Rate',
                              value: AppFormatters.percent(item.annualRate),
                              highlight: item.isPreferable,
                            ),
                          ),
                          Expanded(
                            child: _MetricPair(
                              label: 'Est. EMI / mo',
                              value: AppFormatters.inr(item.monthlyEmi),
                            ),
                          ),
                          Expanded(
                            child: _MetricPair(
                              label: 'Total Interest',
                              value: AppFormatters.compactInr(item.totalInterest),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(0, 40),
                          ),
                          onPressed: () => banking.openOfficialPortal(
                            userId: auth.userId,
                            bankName: item.bankName,
                            bankCategory: item.bankCategory,
                            officialWebsite: item.officialWebsite,
                            loanApplicationUrl: item.loanApplicationUrl,
                            loanType: _loanType,
                            indicativeRate: item.annualRate,
                            state: appState.selectedState,
                            district: appState.selectedDistrict,
                          ),
                          icon: const Icon(Icons.open_in_new_rounded, size: 16),
                          label: const Text('KYC & Apply on Official Portal'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
        ],
      ),
    );
  }

  void _shareComparison(List<LoanComparisonEntry> entries) {
    final buffer = StringBuffer()
      ..writeln('Bank Bridge India — $_loanType Loan Comparison')
      ..writeln(
          'Amount: ${AppFormatters.inr(_amount)} | Tenure: $_tenureMonths months')
      ..writeln('Indicative rates only — verify with the bank.\n');
    for (var i = 0; i < entries.length && i < 10; i++) {
      final e = entries[i];
      buffer.writeln(
        '${i + 1}. ${e.bankName} — ${e.annualRate.toStringAsFixed(2)}% | EMI ${AppFormatters.inr(e.monthlyEmi)}/mo${e.isPreferable ? " [PREFERABLE]" : ""}',
      );
    }
    Share.share(buffer.toString(), subject: 'Bank Bridge India Loan Comparison');
  }
}

class _MetricPair extends StatelessWidget {
  const _MetricPair({
    required this.label,
    required this.value,
    this.highlight = false,
  });

  final String label;
  final String value;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: Theme.of(context).textTheme.bodySmall),
        const SizedBox(height: 2),
        Text(
          value,
          style: TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: 14.5,
            color: highlight ? BrandColors.green : null,
          ),
        ),
      ],
    );
  }
}
