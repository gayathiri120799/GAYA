import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/seed_data.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../providers/app_state_provider.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/banking_data_provider.dart';
import '../../../providers/subscription_provider.dart';
import '../../widgets/common_widgets.dart';
import '../banks/bank_detail_screen.dart';
import '../banks/location_selector_sheet.dart';
import '../loans/eligibility_screen.dart';
import '../loans/loan_comparison_screen.dart';
import '../subscription/premium_screen.dart';

class HomeDashboardScreen extends StatelessWidget {
  const HomeDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppStateProvider>();
    final auth = context.watch<AuthProvider>();
    final banking = context.watch<BankingDataProvider>();
    final sub = context.watch<SubscriptionProvider>();
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final featuredBanks = banking.mainBanks.take(5).toList();
    final stateRrbs = banking.rrbsForState(appState.selectedState);

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            const BrandLogoMark(size: 36),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Bank Bridge India'),
                  Text(
                    'Hi, ${auth.displayName.split(' ').first}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: sub.isPro ? 'Pro active' : 'Upgrade to Pro',
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const PremiumScreen()),
            ),
            icon: Icon(
              sub.isPro ? Icons.workspace_premium : Icons.workspace_premium_outlined,
              color: BrandColors.orange,
            ),
          ),
          IconButton(
            tooltip: 'Toggle theme',
            onPressed: () => appState.toggleDarkMode(!isDark),
            icon: Icon(isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => banking.initializeCatalog(userId: auth.userId),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
          children: [
            // Hero Banner
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [BrandColors.navyDark, BrandColors.navy, BrandColors.navyLight],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(22),
                boxShadow: [
                  BoxShadow(
                    color: BrandColors.navy.withValues(alpha: 0.25),
                    blurRadius: 18,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  InkWell(
                    borderRadius: BorderRadius.circular(999),
                    onTap: () => showLocationSelectorSheet(context),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.25),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.location_on_rounded,
                            color: BrandColors.orangeLight,
                            size: 16,
                          ),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              appState.locationLabel,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          const SizedBox(width: 4),
                          const Icon(
                            Icons.keyboard_arrow_down_rounded,
                            color: Colors.white70,
                            size: 16,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'Connecting Every Bank,\nEmpowering Every Indian',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      height: 1.2,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Discover Public, Private & Regional Rural Banks, compare indicative loan rates, check eligibility & calculate EMI.',
                    style: TextStyle(color: Colors.white70, fontSize: 13.5, height: 1.4),
                  ),
                  const SizedBox(height: 16),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: BrandColors.orange,
                          foregroundColor: Colors.white,
                        ),
                        onPressed: () => appState.setTab(1),
                        icon: const Icon(Icons.search_rounded, size: 18),
                        label: const Text('Find Banks'),
                      ),
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          side: const BorderSide(color: Colors.white54),
                        ),
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const LoanComparisonScreen(loanType: 'Home'),
                          ),
                        ),
                        icon: const Icon(Icons.compare_arrows_rounded, size: 18),
                        label: const Text('Compare Rates'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),

            // Live coverage stats strip
            Row(
              children: [
                Expanded(
                  child: StatTile(
                    label: 'Public / Private',
                    value: '${banking.mainBanks.length}',
                    icon: Icons.account_balance,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: StatTile(
                    label: 'Active RRBs',
                    value: '${banking.allRrbs.length}',
                    valueColor: BrandColors.green,
                    icon: Icons.agriculture,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: StatTile(
                    label: 'Loan Types',
                    value: '${BankBridgeSeedData.loanCategories.length}',
                    valueColor: BrandColors.orange,
                    icon: Icons.payments,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),

            // Quick Actions Grid
            const SectionHeader(title: 'Quick Financial Tools'),
            const SizedBox(height: 12),
            GridView.count(
              crossAxisCount: 2,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              childAspectRatio: 1.48,
              children: [
                _QuickActionTile(
                  icon: Icons.account_balance_rounded,
                  color: BrandColors.navy,
                  title: 'Bank Directory',
                  subtitle: 'Public, Private & RRBs',
                  onTap: () => appState.setTab(1),
                ),
                _QuickActionTile(
                  icon: Icons.compare_arrows_rounded,
                  color: BrandColors.orange,
                  title: 'Compare Loans',
                  subtitle: 'Find lowest rate',
                  onTap: () => appState.setTab(2),
                ),
                _QuickActionTile(
                  icon: Icons.verified_outlined,
                  color: BrandColors.green,
                  title: 'Check Eligibility',
                  subtitle: 'Score, FOIR & max loan',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const EligibilityScreen(loanType: 'Personal'),
                    ),
                  ),
                ),
                _QuickActionTile(
                  icon: Icons.calculate_rounded,
                  color: const Color(0xFF285EB0),
                  title: 'EMI Calculator',
                  subtitle: 'Schedule & daily interest',
                  onTap: () => appState.setTab(3),
                ),
              ],
            ),
            const SizedBox(height: 20),

            // Regional Rural Banks in selected state
            if (stateRrbs.isNotEmpty) ...[
              SectionHeader(
                title: 'RRBs in ${appState.selectedState}',
                actionLabel: 'All RRBs',
                onAction: () => appState.setTab(1),
              ),
              const SizedBox(height: 10),
              ...stateRrbs.map(
                (rrb) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: BankListCard(
                    bank: rrb,
                    highlightLoanType: 'Agriculture',
                    isSaved: banking.isBankSaved(rrb.name),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => BankDetailScreen(bank: rrb)),
                    ),
                    onToggleSave: () => banking.toggleSavedBank(
                      userId: auth.userId,
                      bank: rrb,
                      state: appState.selectedState,
                      district: appState.selectedDistrict,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
            ],

            // Popular Banks
            SectionHeader(
              title: 'Popular Indian Banks',
              actionLabel: 'View all',
              onAction: () => appState.setTab(1),
            ),
            const SizedBox(height: 10),
            if (banking.isLoading)
              const Padding(
                padding: EdgeInsets.all(24),
                child: Center(child: CircularProgressIndicator()),
              )
            else
              ...featuredBanks.map(
                (bank) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: BankListCard(
                    bank: bank,
                    isSaved: banking.isBankSaved(bank.name),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => BankDetailScreen(bank: bank)),
                    ),
                    onToggleSave: () => banking.toggleSavedBank(
                      userId: auth.userId,
                      bank: bank,
                      state: appState.selectedState,
                      district: appState.selectedDistrict,
                    ),
                  ),
                ),
              ),

            const SizedBox(height: 10),
            // Personal Snapshot if user has saved items
            if (banking.savedBanks.isNotEmpty ||
                banking.emiHistory.isNotEmpty ||
                banking.comparisons.isNotEmpty) ...[
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Your Activity',
                        style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: StatTile(
                              label: 'Saved Banks',
                              value: '${banking.savedBanks.length}',
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: StatTile(
                              label: 'EMI Checks',
                              value: '${banking.emiHistory.length}',
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: StatTile(
                              label: 'Comparisons',
                              value: '${banking.comparisons.length}',
                            ),
                          ),
                        ],
                      ),
                      if (banking.emiHistory.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        Text(
                          'Last EMI: ${banking.emiHistory.first.loanType} • ${AppFormatters.inr(banking.emiHistory.first.monthlyEmi)}/mo',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
            ],

            // Source & security reminder
            NoticeBanner(
              tone: NoticeTone.warning,
              title: 'Security & Indicative Rates Notice',
              message:
                  'Displayed interest rates are indicative reference values. Never enter net-banking passwords, card PINs, Aadhaar numbers, or bank OTPs in Bank Bridge India. Always complete KYC and final applications on the bank\'s official HTTPS portal.',
            ),
            const SizedBox(height: 8),
            Center(
              child: Text(
                banking.isFromSupabase
                    ? 'Connected to live Supabase PostgreSQL database'
                    : 'Using bundled Bank Bridge India catalogue (configure Supabase for cloud sync)',
                style: Theme.of(context).textTheme.bodySmall,
                textAlign: TextAlign.center,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _QuickActionTile extends StatelessWidget {
  const _QuickActionTile({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(icon, color: color, size: 22),
              ),
              const SizedBox(height: 10),
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
