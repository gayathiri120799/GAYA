import 'package:flutter/foundation.dart';
import '../../core/constants/seed_data.dart';
import '../../core/services/supabase_service.dart';
import '../../data/models/bank_model.dart';

class BankRepository {
  BankRepository();

  Future<({List<BankModel> banks, bool fromSupabase})> fetchMainBanks() async {
    final client = SupabaseService.instance.client;
    if (SupabaseService.instance.isReady && client != null) {
      try {
        final rows = await client
            .from('banks')
            .select()
            .eq('active', true)
            .inFilter('category', ['public', 'private'])
            .order('name');
        final parsed = (rows as List<dynamic>)
            .map((e) => BankModel.fromSupabaseBank(e as Map<String, dynamic>))
            .toList();
        if (parsed.isNotEmpty) {
          return (banks: parsed, fromSupabase: true);
        }
      } catch (e) {
        debugPrint('Supabase banks fetch fallback: $e');
      }
    }

    return (
      banks: BankBridgeSeedData.banks.map(BankModel.fromSeed).toList(),
      fromSupabase: false,
    );
  }

  Future<({List<BankModel> rrbs, bool fromSupabase})> fetchRrbs({
    String? state,
  }) async {
    final client = SupabaseService.instance.client;
    if (SupabaseService.instance.isReady && client != null) {
      try {
        var query = client
            .from('regional_rural_banks')
            .select()
            .eq('is_active', true);
        if (state != null && state.isNotEmpty) {
          query = query.eq('state', state);
        }
        final rows = await query.order('name');
        final parsed = (rows as List<dynamic>)
            .map((e) => BankModel.fromSupabaseRrb(e as Map<String, dynamic>))
            .toList();
        if (parsed.isNotEmpty) {
          return (rrbs: parsed, fromSupabase: true);
        }
      } catch (e) {
        debugPrint('Supabase RRB fetch fallback: $e');
      }
    }

    final list = (state != null && state.isNotEmpty)
        ? (BankBridgeSeedData.rrbByState[state] ?? const <SeedBank>[])
        : BankBridgeSeedData.allRrbs;
    return (
      rrbs: list.map(BankModel.fromSeed).toList(),
      fromSupabase: false,
    );
  }

  Future<List<BankBranchModel>> fetchBranches({
    required String bankName,
    String? state,
    String? district,
  }) async {
    final client = SupabaseService.instance.client;
    if (SupabaseService.instance.isReady && client != null) {
      try {
        var query = client
            .from('bank_branches')
            .select()
            .eq('is_active', true)
            .eq('bank_name', bankName);
        if (state != null && state.isNotEmpty) {
          query = query.eq('state', state);
        }
        if (district != null && district.isNotEmpty) {
          query = query.eq('district', district);
        }
        final rows = await query.order('branch_name');
        final parsed = (rows as List<dynamic>)
            .map((e) => BankBranchModel.fromJson(e as Map<String, dynamic>))
            .toList();
        if (parsed.isNotEmpty) return parsed;
      } catch (e) {
        debugPrint('Supabase branches fetch fallback: $e');
      }
    }

    // Helpful structured fallback indicating official branch locator is on bank site
    if (state != null && district != null && state.isNotEmpty && district.isNotEmpty) {
      return [
        BankBranchModel(
          bankName: bankName,
          branchName: '$district Region (Check Official Branch Locator)',
          state: state,
          district: district,
          branchType: 'main',
          address: 'Connect Supabase & import RBI IFSC dataset for exact street addresses.',
        ),
      ];
    }
    return const [];
  }
}
