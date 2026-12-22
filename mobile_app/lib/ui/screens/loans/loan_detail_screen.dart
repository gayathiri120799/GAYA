import 'package:flutter/material.dart';
import '../../../core/constants/seed_data.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../widgets/common_widgets.dart';
import 'eligibility_screen.dart';
import 'loan_comparison_screen.dart';

class LoanDetailScreen extends StatelessWidget {
  const LoanDetailScreen({super.key, required this.category});
  final SeedLoanCategory category;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('${category.name} Loan')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [BrandColors.navyDark, BrandColors.navy],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              children: [
                Text(category.icon, style: const TextStyle(fontSize: 42)),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${category.name} Loan',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Max displayed amount: ${AppFormatters.inr(category.maxAmount)}',
                        style: const TextStyle(color: Colors.white70, fontSize: 13),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: BrandColors.orange,
                  ),
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) =>
                          LoanComparisonScreen(loanType: category.name),
                    ),
                  ),
                  icon: const Icon(Icons.compare_arrows_rounded, size: 18),
                  label: const Text('Compare Rates'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: BrandColors.green,
                  ),
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => EligibilityScreen(loanType: category.name),
                    ),
                  ),
                  icon: const Icon(Icons.verified_outlined, size: 18),
                  label: const Text('Eligibility'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          _BulletCard(
            title: 'Qualification',
            icon: Icons.school_outlined,
            items: category.qualification,
          ),
          const SizedBox(height: 12),
          _BulletCard(
            title: 'Eligibility Criteria',
            icon: Icons.fact_check_outlined,
            items: category.criteria,
          ),
          const SizedBox(height: 12),
          _BulletCard(
            title: 'Documents Required',
            icon: Icons.description_outlined,
            items: category.documents,
          ),
          const SizedBox(height: 12),
          _BulletCard(
            title: 'Common Purposes',
            icon: Icons.account_balance_wallet_outlined,
            items: category.purpose,
          ),
          const SizedBox(height: 16),
          const NoticeBanner(
            tone: NoticeTone.warning,
            title: 'Indicative Information',
            message:
                'Loan terms, maximum limits, and required documents vary by lender. Verify exact eligibility directly on the bank\'s official website.',
          ),
        ],
      ),
    );
  }
}

class _BulletCard extends StatelessWidget {
  const _BulletCard({
    required this.title,
    required this.icon,
    required this.items,
  });

  final String title;
  final IconData icon;
  final List<String> items;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: BrandColors.navy, size: 20),
                const SizedBox(width: 8),
                Text(title, style: Theme.of(context).textTheme.titleMedium),
              ],
            ),
            const SizedBox(height: 10),
            ...items.map(
              (item) => Padding(
                padding: const EdgeInsets.only(bottom: 7),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Padding(
                      padding: EdgeInsets.only(top: 6),
                      child: Icon(Icons.circle, size: 6, color: BrandColors.orange),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        item,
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
    );
  }
}
