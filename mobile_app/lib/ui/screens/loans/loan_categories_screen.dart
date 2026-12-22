import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/seed_data.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../providers/banking_data_provider.dart';
import '../../widgets/common_widgets.dart';
import 'eligibility_screen.dart';
import 'loan_comparison_screen.dart';
import 'loan_detail_screen.dart';

class LoanCategoriesScreen extends StatelessWidget {
  const LoanCategoriesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final banking = context.watch<BankingDataProvider>();
    final categories = BankBridgeSeedData.loanCategories.values.toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Loan Options'),
        actions: [
          TextButton.icon(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => const EligibilityScreen(loanType: 'Personal'),
              ),
            ),
            icon: const Icon(Icons.verified_outlined, color: BrandColors.green, size: 18),
            label: const Text('Eligibility'),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
        children: [
          const NoticeBanner(
            tone: NoticeTone.info,
            title: 'Indicative Rate Comparison',
            message:
                'Select any loan category to inspect qualification, documents, lowest indicative interest rate, and compare monthly EMIs across banks.',
          ),
          const SizedBox(height: 16),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 0.94,
            ),
            itemCount: categories.length,
            itemBuilder: (context, index) {
              final cat = categories[index];
              final best = banking.lowestRateBank(cat.name);
              final lowestRate = best?.rateForLoan(cat.name);

              return Card(
                child: InkWell(
                  borderRadius: BorderRadius.circular(18),
                  onTap: () {
                    banking.selectLoanType(cat.name);
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => LoanDetailScreen(category: cat),
                      ),
                    );
                  },
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                color: BrandColors.lightSoftBlue,
                                borderRadius: BorderRadius.circular(13),
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                cat.icon,
                                style: const TextStyle(fontSize: 23),
                              ),
                            ),
                            if (lowestRate != null)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: BrandColors.lightSoftGreen,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  '${lowestRate.toStringAsFixed(2)}%',
                                  style: const TextStyle(
                                    color: BrandColors.green,
                                    fontWeight: FontWeight.w800,
                                    fontSize: 11.5,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const Spacer(),
                        Text(
                          '${cat.name} Loan',
                          style: Theme.of(context).textTheme.titleMedium,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 3),
                        Text(
                          'Max: ${AppFormatters.compactInr(cat.maxAmount)}',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        const SizedBox(height: 10),
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton(
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size(0, 34),
                              padding: const EdgeInsets.symmetric(horizontal: 8),
                            ),
                            onPressed: () {
                              banking.selectLoanType(cat.name);
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) =>
                                      LoanComparisonScreen(loanType: cat.name),
                                ),
                              );
                            },
                            child: const Text(
                              'Compare',
                              style: TextStyle(fontSize: 12.5),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
