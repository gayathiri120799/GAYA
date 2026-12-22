import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/services/supabase_service.dart';
import '../models/user_data_models.dart';

/// Persists user data to Supabase PostgreSQL (RLS owner-only) when signed in
/// and configured, backed by SharedPreferences for instant offline access.
class UserDataRepository {
  static const String _kSavedBanks = 'bbi_saved_banks';
  static const String _kEmiHistory = 'bbi_emi_history';
  static const String _kComparisons = 'bbi_loan_comparisons';
  static const String _kAppHistory = 'bbi_application_history';

  String _scopedKey(String base, String? userId) =>
      userId != null && userId.isNotEmpty ? '${base}_$userId' : '${base}_guest';

  Future<List<T>> _readLocalList<T>(
    String key,
    T Function(Map<String, dynamic>) fromJson,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(key);
    if (raw == null || raw.isEmpty) return [];
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      return list
          .map((e) => fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> _writeLocalList(String key, List<Map<String, dynamic>> items) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(key, jsonEncode(items));
  }

  // ---------------------------------------------------------------------------
  // Saved Banks
  // ---------------------------------------------------------------------------
  Future<List<SavedBankRecord>> loadSavedBanks(String? userId) async {
    final client = SupabaseService.instance.client;
    if (userId != null && SupabaseService.instance.isReady && client != null) {
      try {
        final rows = await client
            .from('saved_banks')
            .select()
            .eq('user_id', userId)
            .order('created_at', ascending: false);
        final records = (rows as List<dynamic>)
            .map((e) => SavedBankRecord.fromJson(e as Map<String, dynamic>))
            .toList();
        await _writeLocalList(
          _scopedKey(_kSavedBanks, userId),
          records.map((e) => e.toJson()).toList(),
        );
        return records;
      } catch (e) {
        debugPrint('Supabase loadSavedBanks fallback: $e');
      }
    }
    return _readLocalList(
      _scopedKey(_kSavedBanks, userId),
      SavedBankRecord.fromJson,
    );
  }

  Future<List<SavedBankRecord>> toggleSavedBank({
    required String? userId,
    required SavedBankRecord record,
    required List<SavedBankRecord> current,
  }) async {
    final exists = current.any((e) => e.bankName == record.bankName);
    final updated = exists
        ? current.where((e) => e.bankName != record.bankName).toList()
        : [record, ...current];

    await _writeLocalList(
      _scopedKey(_kSavedBanks, userId),
      updated.map((e) => e.toJson()).toList(),
    );

    final client = SupabaseService.instance.client;
    if (userId != null && SupabaseService.instance.isReady && client != null) {
      try {
        if (exists) {
          await client
              .from('saved_banks')
              .delete()
              .eq('user_id', userId)
              .eq('bank_name', record.bankName);
        } else {
          await client.from('saved_banks').upsert({
            'user_id': userId,
            'bank_name': record.bankName,
            'category': record.category,
            'official_website': record.officialWebsite,
            'state': record.state,
            'district': record.district,
          }, onConflict: 'user_id,bank_name');
        }
      } catch (e) {
        debugPrint('Supabase toggleSavedBank sync skipped: $e');
      }
    }
    return updated;
  }

  // ---------------------------------------------------------------------------
  // EMI Calculation History
  // ---------------------------------------------------------------------------
  Future<List<EmiHistoryRecord>> loadEmiHistory(String? userId) async {
    final client = SupabaseService.instance.client;
    if (userId != null && SupabaseService.instance.isReady && client != null) {
      try {
        final rows = await client
            .from('emi_calculations')
            .select()
            .eq('user_id', userId)
            .order('created_at', ascending: false)
            .limit(40);
        final records = (rows as List<dynamic>)
            .map((e) => EmiHistoryRecord.fromJson(e as Map<String, dynamic>))
            .toList();
        await _writeLocalList(
          _scopedKey(_kEmiHistory, userId),
          records.map((e) => e.toJson()).toList(),
        );
        return records;
      } catch (e) {
        debugPrint('Supabase loadEmiHistory fallback: $e');
      }
    }
    return _readLocalList(
      _scopedKey(_kEmiHistory, userId),
      EmiHistoryRecord.fromJson,
    );
  }

  Future<List<EmiHistoryRecord>> addEmiHistory({
    required String? userId,
    required EmiHistoryRecord record,
    required List<EmiHistoryRecord> current,
    DateTime? firstPaymentDate,
    DateTime? lastPaymentDate,
  }) async {
    final updated = [record, ...current].take(40).toList();
    await _writeLocalList(
      _scopedKey(_kEmiHistory, userId),
      updated.map((e) => e.toJson()).toList(),
    );

    final client = SupabaseService.instance.client;
    if (userId != null && SupabaseService.instance.isReady && client != null) {
      try {
        await client.from('emi_calculations').insert({
          'user_id': userId,
          'bank_name': record.bankName,
          'loan_type': record.loanType,
          'principal_amount': record.principalAmount,
          'annual_interest_rate': record.annualInterestRate,
          'tenure_months': record.tenureMonths,
          'monthly_emi': record.monthlyEmi,
          'total_interest': record.totalInterest,
          'total_repayment': record.totalRepayment,
          if (firstPaymentDate != null)
            'first_payment_date': firstPaymentDate.toIso8601String().split('T').first,
          if (lastPaymentDate != null)
            'last_payment_date': lastPaymentDate.toIso8601String().split('T').first,
        });
      } catch (e) {
        debugPrint('Supabase addEmiHistory sync skipped: $e');
      }
    }
    return updated;
  }

  // ---------------------------------------------------------------------------
  // Saved Loan Comparisons
  // ---------------------------------------------------------------------------
  Future<List<SavedComparisonRecord>> loadComparisons(String? userId) async {
    final client = SupabaseService.instance.client;
    if (userId != null && SupabaseService.instance.isReady && client != null) {
      try {
        final rows = await client
            .from('loan_comparisons')
            .select()
            .eq('user_id', userId)
            .order('created_at', ascending: false)
            .limit(40);
        final records = (rows as List<dynamic>)
            .map((e) => SavedComparisonRecord.fromJson(e as Map<String, dynamic>))
            .toList();
        await _writeLocalList(
          _scopedKey(_kComparisons, userId),
          records.map((e) => e.toJson()).toList(),
        );
        return records;
      } catch (e) {
        debugPrint('Supabase loadComparisons fallback: $e');
      }
    }
    return _readLocalList(
      _scopedKey(_kComparisons, userId),
      SavedComparisonRecord.fromJson,
    );
  }

  Future<List<SavedComparisonRecord>> addComparison({
    required String? userId,
    required SavedComparisonRecord record,
    required List<SavedComparisonRecord> current,
    List<Map<String, dynamic>> comparedBanks = const [],
  }) async {
    final updated = [record, ...current].take(40).toList();
    await _writeLocalList(
      _scopedKey(_kComparisons, userId),
      updated.map((e) => e.toJson()).toList(),
    );

    final client = SupabaseService.instance.client;
    if (userId != null && SupabaseService.instance.isReady && client != null) {
      try {
        await client.from('loan_comparisons').insert({
          'user_id': userId,
          'loan_type': record.loanType,
          'state': record.state,
          'district': record.district,
          'loan_amount': record.loanAmount,
          'tenure_months': record.tenureMonths,
          'preferred_bank_name': record.preferredBankName,
          'lowest_rate': record.lowestRate,
          'estimated_emi': record.estimatedEmi,
          'compared_banks': comparedBanks,
        });
      } catch (e) {
        debugPrint('Supabase addComparison sync skipped: $e');
      }
    }
    return updated;
  }

  // ---------------------------------------------------------------------------
  // Application Portal Redirect History
  // ---------------------------------------------------------------------------
  Future<List<ApplicationHistoryRecord>> loadApplicationHistory(
    String? userId,
  ) async {
    final client = SupabaseService.instance.client;
    if (userId != null && SupabaseService.instance.isReady && client != null) {
      try {
        final rows = await client
            .from('application_history')
            .select()
            .eq('user_id', userId)
            .order('created_at', ascending: false)
            .limit(40);
        final records = (rows as List<dynamic>)
            .map(
              (e) => ApplicationHistoryRecord.fromJson(e as Map<String, dynamic>),
            )
            .toList();
        await _writeLocalList(
          _scopedKey(_kAppHistory, userId),
          records.map((e) => e.toJson()).toList(),
        );
        return records;
      } catch (e) {
        debugPrint('Supabase loadApplicationHistory fallback: $e');
      }
    }
    return _readLocalList(
      _scopedKey(_kAppHistory, userId),
      ApplicationHistoryRecord.fromJson,
    );
  }

  Future<List<ApplicationHistoryRecord>> addApplicationHistory({
    required String? userId,
    required ApplicationHistoryRecord record,
    required List<ApplicationHistoryRecord> current,
  }) async {
    final updated = [record, ...current].take(40).toList();
    await _writeLocalList(
      _scopedKey(_kAppHistory, userId),
      updated.map((e) => e.toJson()).toList(),
    );

    final client = SupabaseService.instance.client;
    if (userId != null && SupabaseService.instance.isReady && client != null) {
      try {
        await client.from('application_history').insert({
          'user_id': userId,
          'bank_name': record.bankName,
          'bank_category': record.bankCategory,
          'loan_type': record.loanType,
          'portal_url': record.portalUrl,
          'is_direct_product_url': record.isDirectProductUrl,
          'indicative_rate': record.indicativeRate,
          'state': record.state,
          'district': record.district,
          'redirect_status': 'redirected_to_official_bank',
        });
      } catch (e) {
        debugPrint('Supabase addApplicationHistory sync skipped: $e');
      }
    }
    return updated;
  }

  // ---------------------------------------------------------------------------
  // User Profile & Subscription Status
  // ---------------------------------------------------------------------------
  Future<UserProfileModel?> fetchProfile(String userId, {String? email}) async {
    final client = SupabaseService.instance.client;
    if (!SupabaseService.instance.isReady || client == null) return null;
    try {
      final row = await client
          .from('user_profiles')
          .select()
          .eq('user_id', userId)
          .maybeSingle();
      if (row == null) return null;
      return UserProfileModel.fromJson(row, email: email);
    } catch (e) {
      debugPrint('Supabase fetchProfile error: $e');
      return null;
    }
  }

  Future<void> upsertProfile(UserProfileModel profile) async {
    final client = SupabaseService.instance.client;
    if (!SupabaseService.instance.isReady || client == null) return;
    try {
      await client
          .from('user_profiles')
          .upsert(profile.toUpsertJson(), onConflict: 'user_id');
    } catch (e) {
      debugPrint('Supabase upsertProfile error: $e');
    }
  }

  Future<void> syncSubscriptionStatus({
    required String userId,
    required bool isPro,
    String? productId,
    DateTime? expiresAt,
  }) async {
    final client = SupabaseService.instance.client;
    if (!SupabaseService.instance.isReady || client == null) return;
    try {
      await client.from('subscription_status').upsert({
        'user_id': userId,
        'tier': isPro ? 'pro' : 'free',
        'is_active': isPro,
        'product_id': productId,
        'store': 'play_store',
        'expires_at': expiresAt?.toUtc().toIso8601String(),
        'last_synced_at': DateTime.now().toUtc().toIso8601String(),
      }, onConflict: 'user_id');
    } catch (e) {
      debugPrint('Supabase syncSubscriptionStatus skipped: $e');
    }
  }
}
