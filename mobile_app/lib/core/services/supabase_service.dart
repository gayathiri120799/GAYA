import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../config/app_config.dart';
import 'firebase_auth_service.dart';

/// Supabase PostgreSQL client service with Firebase JWT Third-Party Auth bridge.
///
/// Only the public Supabase URL and publishable/anon key are used here.
/// Never pass a service-role key to Flutter.
class SupabaseService {
  SupabaseService._();

  static final SupabaseService instance = SupabaseService._();
  bool _initialized = false;
  String? _initError;

  bool get isReady => _initialized;
  String? get initError => _initError;
  SupabaseClient? get client => _initialized ? Supabase.instance.client : null;

  Future<void> initialize() async {
    if (_initialized) return;
    if (!AppConfig.isSupabaseConfigured) {
      _initError =
          'Supabase URL / anon key not provided. Running with the bundled Bank Bridge India catalogue until configured.';
      return;
    }

    try {
      await Supabase.initialize(
        url: AppConfig.supabaseUrl,
        publishableKey: AppConfig.supabaseAnonKey,
        // Forward the active Firebase ID token so Supabase RLS evaluates
        // public.requesting_user_id() securely.
        accessToken: () async => FirebaseAuthService.instance.getIdToken(),
        debug: kDebugMode,
      );
      _initialized = true;
      _initError = null;
    } catch (e) {
      _initialized = false;
      _initError = 'Could not connect to Supabase: $e';
      debugPrint('Supabase initialization skipped: $e');
    }
  }

  /// Syncs the authenticated Firebase user row into public.users so FK
  /// relationships for saved_banks, emi_calculations, etc. succeed.
  Future<void> syncAuthenticatedUser({
    required String userId,
    String? email,
    String? phone,
    required String authProvider,
    required bool emailVerified,
  }) async {
    if (!_initialized || client == null) return;
    try {
      await client!.from('users').upsert({
        'id': userId,
        'email': email,
        'phone': phone,
        'auth_provider': authProvider,
        'email_verified': emailVerified,
        'last_login_at': DateTime.now().toUtc().toIso8601String(),
      }, onConflict: 'id');
    } catch (e) {
      debugPrint('Supabase user sync skipped: $e');
    }
  }
}
