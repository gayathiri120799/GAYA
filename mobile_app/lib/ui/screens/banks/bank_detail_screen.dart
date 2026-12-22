import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/services/url_launcher_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/models/bank_model.dart';
import '../../../providers/app_state_provider.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/banking_data_provider.dart';
import '../../widgets/common_widgets.dart';
import '../loans/loan_comparison_screen.dart';

class BankDetailScreen extends StatefulWidget {
  const BankDetailScreen({super.key, required this.bank});
  final BankModel bank;

  @override
  State<BankDetailScreen> createState() => _BankDetailScreenState();
}

class _BankDetailScreenState extends State<BankDetailScreen> {
  List<BankBranchModel> _branches = [];
  bool _loadingBranches = true;

  @override
  void initState() {
    super.initState();
    _loadBranches();
  }

  Future<void> _loadBranches() async {
    final app = context.read<AppStateProvider>();
    final banking = context.read<BankingDataProvider>();
    final list = await banking.loadBranches(
      bankName: widget.bank.name,
      state: app.selectedState,
      district: app.selectedDistrict,
    );
    if (!mounted) return;
    setState(() {
      _branches = list;
      _loadingBranches = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final banking = context.watch<BankingDataProvider>();
    final appState = context.watch<AppStateProvider>();
    final auth = context.watch<AuthProvider>();
    final isSaved = banking.isBankSaved(widget.bank.name);
    final bank = widget.bank;

    return Scaffold(
      appBar: AppBar(
        title: Text(bank.name, overflow: TextOverflow.ellipsis),
        actions: [
          IconButton(
            tooltip: isSaved ? 'Remove saved bank' : 'Save bank',
            onPressed: () => banking.toggleSavedBank(
              userId: auth.userId,
              bank: bank,
              state: appState.selectedState,
              district: appState.selectedDistrict,
            ),
            icon: Icon(
              isSaved ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
              color: isSaved ? BrandColors.orange : null,
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
        children: [
          // Header Card
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [BrandColors.navy, BrandColors.navyLight],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    bank.categoryLabel,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  bank.name,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  bank.state != null
                      ? 'Operating State: ${bank.state}'
                      : 'Location selected: ${appState.locationLabel}',
                  style: const TextStyle(color: Colors.white70, fontSize: 13),
                ),
                if (bank.description != null && bank.description!.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Text(
                    bank.description!,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 13,
                      height: 1.4,
                    ),
                  ),
                ],
                const SizedBox(height: 14),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: BrandColors.green,
                        foregroundColor: Colors.white,
                      ),
                      onPressed: () => _openPortal(context, loanType: 'Personal'),
                      icon: const Icon(Icons.verified_user_outlined, size: 18),
                      label: const Text('KYC & Apply Loan'),
                    ),
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        side: const BorderSide(color: Colors.white60),
                      ),
                      onPressed: () => _openOfficialWebsite(context),
                      icon: const Icon(Icons.open_in_new_rounded, size: 17),
                      label: const Text('Net Banking / Site'),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          const NoticeBanner(
            tone: NoticeTone.info,
            title: 'Official Bank Portal Notice',
            message:
                'Bank Bridge India does not collect Aadhaar numbers, bank OTPs, or issue loan approvals. Tapping "KYC & Apply Loan" opens this bank\'s official HTTPS website directly.',
          ),
          const SizedBox(height: 18),

          // Banking Services Overview (matching index.html bankInfo)
          const SectionHeader(title: 'Services Overview'),
          const SizedBox(height: 10),
          Card(
            child: Column(
              children: [
                _InfoRow(
                  icon: Icons.account_balance_wallet_outlined,
                  title: 'Accounts & Deposits',
                  subtitle: 'Savings, Current, FD, RD and retail banking services.',
                ),
                const Divider(height: 1),
                _InfoRow(
                  icon: Icons.computer_rounded,
                  title: 'Digital & Mobile Banking',
                  subtitle: 'Internet banking and mobile apps, subject to bank terms.',
                ),
                const Divider(height: 1),
                _InfoRow(
                  icon: Icons.credit_card_rounded,
                  title: 'Cards & Payments',
                  subtitle: 'UPI, debit/credit cards, NEFT/RTGS/IMPS transfers.',
                ),
                const Divider(height: 1),
                _InfoRow(
                  icon: Icons.language_rounded,
                  title: 'Official Website',
                  subtitle: bank.officialWebsite,
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Indicative Loan Rates
          const SectionHeader(title: 'Indicative Loan Interest Rates'),
          const SizedBox(height: 10),
          Card(
            child: Column(
              children: bank.rates.entries.map((entry) {
                return ListTile(
                  dense: true,
                  title: Text(
                    '${entry.key} Loan',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: const Text('Tap to compare across all banks'),
                  trailing: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: BrandColors.lightSoftBlue,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      AppFormatters.percent(entry.value),
                      style: const TextStyle(
                        color: BrandColors.navy,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => LoanComparisonScreen(loanType: entry.key),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 20),

          // Branches section
          SectionHeader(title: 'Branches (${appState.selectedDistrict})'),
          const SizedBox(height: 10),
          if (_loadingBranches)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: CircularProgressIndicator(),
              ),
            )
          else if (_branches.isEmpty)
            const NoticeBanner(
              tone: NoticeTone.warning,
              title: 'Branch directory sync',
              message:
                  'No local branch records matched this district yet. Visit the bank\'s official website for exact IFSC codes and branch addresses.',
            )
          else
            ..._branches.map(
              (branch) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Card(
                  child: ListTile(
                    leading: const Icon(
                      Icons.location_on_rounded,
                      color: BrandColors.orange,
                    ),
                    title: Text(
                      branch.branchName,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text(
                      [
                        '${branch.district}, ${branch.state}',
                        if (branch.ifscCode != null) 'IFSC: ${branch.ifscCode}',
                        if (branch.address != null) branch.address!,
                      ].join('\n'),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _openOfficialWebsite(BuildContext context) async {
    final ok = await UrlLauncherService.openSecureHttps(widget.bank.officialWebsite);
    if (!ok && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not open the official website link.')),
      );
    }
  }

  Future<void> _openPortal(BuildContext context, {required String loanType}) async {
    final banking = context.read<BankingDataProvider>();
    final auth = context.read<AuthProvider>();
    final app = context.read<AppStateProvider>();
    final ok = await banking.openOfficialPortal(
      userId: auth.userId,
      bankName: widget.bank.name,
      bankCategory: widget.bank.category,
      officialWebsite: widget.bank.officialWebsite,
      loanApplicationUrl: widget.bank.loanApplicationUrl,
      loanType: loanType,
      indicativeRate: widget.bank.rateForLoan(loanType),
      state: app.selectedState,
      district: app.selectedDistrict,
    );
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? 'Opening ${widget.bank.name}\'s official portal for KYC & application.'
              : 'Unable to open bank portal URL.',
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon, color: BrandColors.navy),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
      subtitle: Text(subtitle),
    );
  }
}
