import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/subscription_provider.dart';
import '../../widgets/common_widgets.dart';

class PremiumScreen extends StatelessWidget {
  const PremiumScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final sub = context.watch<SubscriptionProvider>();
    final auth = context.watch<AuthProvider>();
    final packages = sub.offerings?.current?.availablePackages ?? const [];

    return Scaffold(
      appBar: AppBar(title: const Text('Bank Bridge India Pro')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
        children: [
          Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [BrandColors.navyDark, BrandColors.navy, BrandColors.navyLight],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(22),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.workspace_premium_rounded,
                  color: BrandColors.orangeLight,
                  size: 42,
                ),
                const SizedBox(height: 12),
                Text(
                  sub.isPro
                      ? 'You are a Pro Member!'
                      : 'Optional Pro Financial Tools',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 23,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Essential bank discovery, basic loan comparison, eligibility checks, and EMI calculations are always FREE.',
                  style: TextStyle(color: Colors.white70, fontSize: 13.5, height: 1.4),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Included with Pro',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 12),
                  const _ProFeatureRow(
                    title: 'Advanced Multi-Bank Comparisons',
                    subtitle: 'Export & share side-by-side loan comparison summaries.',
                  ),
                  const _ProFeatureRow(
                    title: 'Detailed EMI Reports',
                    subtitle: 'Complete repayment schedule sharing and long-tenure planning.',
                  ),
                  const _ProFeatureRow(
                    title: 'Cloud Financial Planning Archive',
                    subtitle: 'Extended history synced across devices via Supabase.',
                  ),
                  const _ProFeatureRow(
                    title: 'Priority Feature Releases',
                    subtitle: 'First access to new calculators & RBI rate updates.',
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),
          if (!sub.isConfigured)
            NoticeBanner(
              tone: NoticeTone.info,
              title: 'RevenueCat Configuration Pending',
              message: sub.statusMessage ??
                  'Set REVENUECAT_ANDROID_API_KEY in .env.json and configure Google Play products to enable live billing.',
            )
          else if (sub.isPro)
            NoticeBanner(
              tone: NoticeTone.success,
              title: 'Active Subscription',
              message:
                  'Product: ${sub.activeProductId ?? "pro"}${sub.expiresAt != null ? "\nRenews / expires: ${sub.expiresAt}" : ""}',
            )
          else if (packages.isEmpty)
            const NoticeBanner(
              tone: NoticeTone.warning,
              title: 'No offerings available yet',
              message:
                  'Create a current Offering with monthly/annual packages in the RevenueCat dashboard.',
            )
          else
            ...packages.map(
              (pkg) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Card(
                  child: ListTile(
                    title: Text(
                      pkg.storeProduct.title,
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                    subtitle: Text(pkg.storeProduct.description),
                    trailing: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: BrandColors.orange,
                      ),
                      onPressed: sub.isLoading
                          ? null
                          : () => sub.purchase(pkg, userId: auth.userId),
                      child: Text(pkg.storeProduct.priceString),
                    ),
                  ),
                ),
              ),
            ),
          if (sub.statusMessage != null && sub.isConfigured) ...[
            const SizedBox(height: 10),
            Text(sub.statusMessage!, textAlign: TextAlign.center),
          ],
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: sub.isLoading || !sub.isConfigured
                ? null
                : () => sub.restore(userId: auth.userId),
            icon: const Icon(Icons.restore_rounded),
            label: const Text('Restore Purchases'),
          ),
        ],
      ),
    );
  }
}

class _ProFeatureRow extends StatelessWidget {
  const _ProFeatureRow({required this.title, required this.subtitle});
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.check_circle_rounded, color: BrandColors.green, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
                Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
