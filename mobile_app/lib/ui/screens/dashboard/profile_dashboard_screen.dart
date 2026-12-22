import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/services/analytics_service.dart';
import '../../../core/services/supabase_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../providers/app_state_provider.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/banking_data_provider.dart';
import '../../../providers/subscription_provider.dart';
import '../../widgets/common_widgets.dart';
import '../auth/auth_screen.dart';
import '../banks/location_selector_sheet.dart';
import '../subscription/premium_screen.dart';

class ProfileDashboardScreen extends StatelessWidget {
  const ProfileDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final appState = context.watch<AppStateProvider>();
    final banking = context.watch<BankingDataProvider>();
    final sub = context.watch<SubscriptionProvider>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Dashboard'),
        actions: [
          if (auth.isAuthenticated)
            IconButton(
              tooltip: 'Sign out',
              onPressed: () async {
                await auth.signOut();
                if (!context.mounted) return;
                await banking.loadUserHistory(null);
              },
              icon: const Icon(Icons.logout_rounded),
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 32),
        children: [
          // User Profile Card
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 28,
                    backgroundColor: BrandColors.navy,
                    child: Text(
                      auth.displayName.isNotEmpty
                          ? auth.displayName[0].toUpperCase()
                          : 'G',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          auth.displayName,
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          auth.emailOrPhone,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        const SizedBox(height: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: sub.isPro
                                ? BrandColors.lightSoftOrange
                                : BrandColors.lightSoftBlue,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            sub.isPro ? 'Pro Member' : 'Free Plan',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              color: sub.isPro
                                  ? BrandColors.orange
                                  : BrandColors.navy,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (!auth.isAuthenticated)
                    ElevatedButton(
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const AuthScreen()),
                      ),
                      child: const Text('Sign In'),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),

          // Activity Stats Grid
          Row(
            children: [
              Expanded(
                child: StatTile(
                  label: 'Saved Banks',
                  value: '${banking.savedBanks.length}',
                  icon: Icons.bookmark_rounded,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: StatTile(
                  label: 'Comparisons',
                  value: '${banking.comparisons.length}',
                  valueColor: BrandColors.orange,
                  icon: Icons.compare_arrows_rounded,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: StatTile(
                  label: 'EMI History',
                  value: '${banking.emiHistory.length}',
                  valueColor: BrandColors.green,
                  icon: Icons.calculate_rounded,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: StatTile(
                  label: 'Portal Clicks',
                  value: '${banking.applicationHistory.length}',
                  icon: Icons.open_in_new_rounded,
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),

          // Optional Pro Subscription Banner
          Card(
            color: BrandColors.navy,
            child: ListTile(
              contentPadding: const EdgeInsets.all(16),
              leading: const Icon(
                Icons.workspace_premium_rounded,
                color: BrandColors.orangeLight,
                size: 32,
              ),
              title: Text(
                sub.isPro
                    ? 'Bank Bridge India Pro Active'
                    : 'Upgrade to Pro (Optional)',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                ),
              ),
              subtitle: const Text(
                'Advanced comparison reports, downloadable summaries & financial planning tools.',
                style: TextStyle(color: Colors.white70, fontSize: 12.5),
              ),
              trailing: const Icon(Icons.chevron_right_rounded, color: Colors.white),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const PremiumScreen()),
              ),
            ),
          ),
          const SizedBox(height: 18),

          // Saved Banks Preview
          const SectionHeader(title: 'Saved Banks'),
          const SizedBox(height: 8),
          if (banking.savedBanks.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Text('Bookmark banks from the Directory to see them here.'),
              ),
            )
          else
            Card(
              child: Column(
                children: banking.savedBanks
                    .map(
                      (s) => ListTile(
                        leading: const Icon(
                          Icons.account_balance_rounded,
                          color: BrandColors.navy,
                        ),
                        title: Text(s.bankName),
                        subtitle: Text(s.category.toUpperCase()),
                        trailing: Text(
                          AppFormatters.date(s.createdAt),
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ),
                    )
                    .toList(),
              ),
            ),
          const SizedBox(height: 16),

          // EMI History Preview
          const SectionHeader(title: 'Recent EMI Calculations'),
          const SizedBox(height: 8),
          if (banking.emiHistory.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Text('Save any calculation from the EMI tab to build your history.'),
              ),
            )
          else
            Card(
              child: Column(
                children: banking.emiHistory
                    .take(5)
                    .map(
                      (h) => ListTile(
                        leading: const Icon(
                          Icons.calculate_rounded,
                          color: BrandColors.green,
                        ),
                        title: Text(
                          '${h.loanType} • ${AppFormatters.inr(h.monthlyEmi)}/mo',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Text(
                          '${AppFormatters.compactInr(h.principalAmount)} @ ${h.annualInterestRate.toStringAsFixed(2)}% • ${h.tenureMonths} mo',
                        ),
                      ),
                    )
                    .toList(),
              ),
            ),
          const SizedBox(height: 16),

          // Saved Loan Comparisons
          if (banking.comparisons.isNotEmpty) ...[
            const SectionHeader(title: 'Saved Loan Comparisons'),
            const SizedBox(height: 8),
            Card(
              child: Column(
                children: banking.comparisons
                    .take(5)
                    .map(
                      (c) => ListTile(
                        leading: const Icon(
                          Icons.compare_arrows_rounded,
                          color: BrandColors.orange,
                        ),
                        title: Text(
                          '${c.loanType} • ${c.preferredBankName}',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Text(
                          'Best ${c.lowestRate.toStringAsFixed(2)}% • EMI ${AppFormatters.inr(c.estimatedEmi)}/mo',
                        ),
                      ),
                    )
                    .toList(),
              ),
            ),
            const SizedBox(height: 16),
          ],

          // Application Portal Link History
          if (banking.applicationHistory.isNotEmpty) ...[
            const SectionHeader(title: 'Application Portal History'),
            const SizedBox(height: 8),
            Card(
              child: Column(
                children: banking.applicationHistory
                    .take(5)
                    .map(
                      (a) => ListTile(
                        leading: const Icon(
                          Icons.open_in_new_rounded,
                          color: BrandColors.navy,
                        ),
                        title: Text('${a.bankName} (${a.loanType})'),
                        subtitle: Text(
                          'Opened official portal • ${AppFormatters.dateTime(a.createdAt)}',
                        ),
                      ),
                    )
                    .toList(),
              ),
            ),
            const SizedBox(height: 16),
          ],

          // Settings
          const SectionHeader(title: 'Settings & Connections'),
          const SizedBox(height: 8),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.location_on_outlined),
                  title: const Text('Default Location'),
                  subtitle: Text(appState.locationLabel),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => showLocationSelectorSheet(context),
                ),
                const Divider(height: 1),
                SwitchListTile(
                  secondary: const Icon(Icons.dark_mode_outlined),
                  title: const Text('Dark Theme'),
                  value: appState.isDarkMode,
                  onChanged: (v) => appState.toggleDarkMode(v),
                ),
                const Divider(height: 1),
                SwitchListTile(
                  secondary: const Icon(Icons.analytics_outlined),
                  title: const Text('Privacy-Conscious Analytics'),
                  subtitle: const Text('Anonymous feature usage via PostHog'),
                  value: appState.analyticsOptIn,
                  onChanged: (v) => appState.setAnalyticsOptIn(v),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: Icon(
                    SupabaseService.instance.isReady
                        ? Icons.cloud_done_outlined
                        : Icons.cloud_off_outlined,
                    color: SupabaseService.instance.isReady
                        ? BrandColors.green
                        : BrandColors.orange,
                  ),
                  title: const Text('Backend Status'),
                  subtitle: Text(
                    [
                      'Supabase: ${SupabaseService.instance.isReady ? "Connected" : "Fallback catalogue"}',
                      'Firebase Auth: ${auth.isFirebaseReady ? "Ready" : "Not configured"}',
                      'PostHog: ${AnalyticsService.instance.isConfigured ? "Active" : "Standby"}',
                    ].join('\n'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
