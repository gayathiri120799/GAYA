import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/services/analytics_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../../providers/app_state_provider.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/banking_data_provider.dart';
import '../../widgets/common_widgets.dart';
import 'bank_detail_screen.dart';
import 'location_selector_sheet.dart';

class BankDirectoryScreen extends StatefulWidget {
  const BankDirectoryScreen({super.key});

  @override
  State<BankDirectoryScreen> createState() => _BankDirectoryScreenState();
}

class _BankDirectoryScreenState extends State<BankDirectoryScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _category = 'all'; // all | public | private | rrb | all_rrbs
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppStateProvider>();
    final auth = context.watch<AuthProvider>();
    final banking = context.watch<BankingDataProvider>();

    final sourceList = switch (_category) {
      'public' => banking.publicBanks,
      'private' => banking.privateBanks,
      'rrb' => banking.rrbsForState(appState.selectedState),
      'all_rrbs' => banking.allRrbs,
      _ => [
          ...banking.publicBanks,
          ...banking.privateBanks,
          ...banking.rrbsForState(appState.selectedState),
        ],
    };

    final filtered = sourceList.where((bank) {
      if (_query.isEmpty) return true;
      final q = _query.toLowerCase();
      return bank.name.toLowerCase().contains(q) ||
          (bank.state ?? '').toLowerCase().contains(q) ||
          bank.categoryLabel.toLowerCase().contains(q);
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Discover Banks'),
        actions: [
          TextButton.icon(
            onPressed: () => showLocationSelectorSheet(context),
            icon: const Icon(Icons.location_on_rounded, color: BrandColors.orange, size: 18),
            label: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 110),
              child: Text(
                appState.selectedDistrict,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 6),
            child: Column(
              children: [
                TextField(
                  controller: _searchController,
                  onChanged: (v) => setState(() => _query = v.trim()),
                  decoration: InputDecoration(
                    hintText: 'Search SBI, HDFC, Tamil Nadu Grama Bank…',
                    prefixIcon: const Icon(Icons.search_rounded),
                    suffixIcon: _query.isNotEmpty
                        ? IconButton(
                            onPressed: () {
                              _searchController.clear();
                              setState(() => _query = '');
                            },
                            icon: const Icon(Icons.close_rounded),
                          )
                        : null,
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  height: 38,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: [
                      _FilterChipButton(
                        label: 'All (${banking.mainBanks.length + banking.rrbsForState(appState.selectedState).length})',
                        selected: _category == 'all',
                        onSelected: () => _selectCategory('all', appState),
                      ),
                      _FilterChipButton(
                        label: 'Public (${banking.publicBanks.length})',
                        selected: _category == 'public',
                        onSelected: () => _selectCategory('public', appState),
                      ),
                      _FilterChipButton(
                        label: 'Private (${banking.privateBanks.length})',
                        selected: _category == 'private',
                        onSelected: () => _selectCategory('private', appState),
                      ),
                      _FilterChipButton(
                        label: 'State RRBs (${banking.rrbsForState(appState.selectedState).length})',
                        selected: _category == 'rrb',
                        onSelected: () => _selectCategory('rrb', appState),
                      ),
                      _FilterChipButton(
                        label: 'All RRBs (${banking.allRrbs.length})',
                        selected: _category == 'all_rrbs',
                        onSelected: () => _selectCategory('all_rrbs', appState),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: filtered.isEmpty
                ? EmptyStateView(
                    icon: Icons.account_balance_outlined,
                    title: 'No matching banks found',
                    subtitle: _category == 'rrb'
                        ? 'No RRB is mapped specifically for ${appState.selectedState}. Try "All RRBs" to browse all ${banking.allRrbs.length} records.'
                        : 'Try clearing your search or selecting another category.',
                    actionLabel: _category == 'rrb' ? 'View All RRBs' : 'Reset Filter',
                    onAction: () => setState(() {
                      _category = _category == 'rrb' ? 'all_rrbs' : 'all';
                      _searchController.clear();
                      _query = '';
                    }),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
                    itemCount: filtered.length + 1,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      if (index == 0) {
                        return Text(
                          'Showing ${filtered.length} bank(s) • ${appState.locationLabel}',
                          style: Theme.of(context).textTheme.bodySmall,
                        );
                      }
                      final bank = filtered[index - 1];
                      return BankListCard(
                        bank: bank,
                        highlightLoanType:
                            bank.category == 'rrb' ? 'Agriculture' : 'Home',
                        isSaved: banking.isBankSaved(bank.name),
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => BankDetailScreen(bank: bank),
                          ),
                        ),
                        onToggleSave: () => banking.toggleSavedBank(
                          userId: auth.userId,
                          bank: bank,
                          state: appState.selectedState,
                          district: appState.selectedDistrict,
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  void _selectCategory(String value, AppStateProvider appState) {
    setState(() => _category = value);
    AnalyticsService.instance.trackBankSearch(
      state: appState.selectedState,
      district: appState.selectedDistrict,
      category: value,
    );
  }
}

class _FilterChipButton extends StatelessWidget {
  const _FilterChipButton({
    required this.label,
    required this.selected,
    required this.onSelected,
  });

  final String label;
  final bool selected;
  final VoidCallback onSelected;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        onSelected: (_) => onSelected(),
        selectedColor: BrandColors.navy,
        labelStyle: TextStyle(
          fontSize: 12.5,
          fontWeight: FontWeight.w700,
          color: selected ? Colors.white : BrandColors.navy,
        ),
      ),
    );
  }
}
