import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/seed_data.dart';
import '../../../core/services/analytics_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../../providers/app_state_provider.dart';

Future<void> showLocationSelectorSheet(BuildContext context) async {
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => const _LocationSelectorSheet(),
  );
}

class _LocationSelectorSheet extends StatefulWidget {
  const _LocationSelectorSheet();

  @override
  State<_LocationSelectorSheet> createState() => _LocationSelectorSheetState();
}

class _LocationSelectorSheetState extends State<_LocationSelectorSheet> {
  late String _region;
  late String _state;
  late String _district;

  @override
  void initState() {
    super.initState();
    final app = context.read<AppStateProvider>();
    _region = app.selectedRegion;
    _state = app.selectedState;
    _district = app.selectedDistrict;
  }

  @override
  Widget build(BuildContext context) {
    final regions = BankBridgeSeedData.regions.keys.toList();
    final states = BankBridgeSeedData.regions[_region] ?? const <String>[];
    if (!states.contains(_state) && states.isNotEmpty) {
      _state = states.first;
    }
    final districts = BankBridgeSeedData.districts[_state] ?? const <String>[];
    if (!districts.contains(_district) && districts.isNotEmpty) {
      _district = districts.first;
    }

    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        4,
        20,
        MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Select Your Location',
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          const SizedBox(height: 6),
          Text(
            'Find Public, Private, and Regional Rural Banks operating in your state and district.',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 13),
          ),
          const SizedBox(height: 18),
          DropdownButtonFormField<String>(
            initialValue: _region,
            decoration: const InputDecoration(
              labelText: 'Region',
              prefixIcon: Icon(Icons.public_rounded),
            ),
            items: regions
                .map((r) => DropdownMenuItem(value: r, child: Text(r)))
                .toList(),
            onChanged: (value) {
              if (value == null) return;
              final nextStates = BankBridgeSeedData.regions[value] ?? const [];
              final nextState = nextStates.isNotEmpty ? nextStates.first : '';
              final nextDistricts =
                  BankBridgeSeedData.districts[nextState] ?? const [];
              setState(() {
                _region = value;
                _state = nextState;
                _district = nextDistricts.isNotEmpty ? nextDistricts.first : '';
              });
            },
          ),
          const SizedBox(height: 14),
          DropdownButtonFormField<String>(
            initialValue: states.contains(_state) ? _state : null,
            decoration: const InputDecoration(
              labelText: 'State / Union Territory',
              prefixIcon: Icon(Icons.map_outlined),
            ),
            isExpanded: true,
            items: states
                .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                .toList(),
            onChanged: (value) {
              if (value == null) return;
              final nextDistricts =
                  BankBridgeSeedData.districts[value] ?? const [];
              setState(() {
                _state = value;
                _district = nextDistricts.isNotEmpty ? nextDistricts.first : '';
              });
            },
          ),
          const SizedBox(height: 14),
          DropdownButtonFormField<String>(
            initialValue: districts.contains(_district) ? _district : null,
            decoration: const InputDecoration(
              labelText: 'District',
              prefixIcon: Icon(Icons.location_city_rounded),
            ),
            isExpanded: true,
            items: districts
                .map((d) => DropdownMenuItem(value: d, child: Text(d)))
                .toList(),
            onChanged: (value) {
              if (value == null) return;
              setState(() => _district = value);
            },
          ),
          const SizedBox(height: 20),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: BrandColors.orange,
              foregroundColor: Colors.white,
            ),
            onPressed: () async {
              await context.read<AppStateProvider>().setLocation(
                    region: _region,
                    state: _state,
                    district: _district,
                  );
              await AnalyticsService.instance.trackBankSearch(
                state: _state,
                district: _district,
                category: 'location_selected',
              );
              if (context.mounted) Navigator.of(context).pop();
            },
            icon: const Icon(Icons.check_circle_outline_rounded),
            label: const Text('Apply Location'),
          ),
        ],
      ),
    );
  }
}
