import 'package:flutter/foundation.dart';
import 'package:posthog_flutter/posthog_flutter.dart';
import '../config/app_config.dart';

/// Privacy-conscious PostHog analytics wrapper.
/// Never sends Aadhaar, PAN, OTP, phone numbers, passwords, or exact incomes.
class AnalyticsService {
  AnalyticsService._();

  static final AnalyticsService instance = AnalyticsService._();
  bool _initialized = false;
  bool _enabled = true;

  bool get isConfigured => AppConfig.isPosthogConfigured && _initialized;

  Future<void> initialize() async {
    if (!AppConfig.isPosthogConfigured || _initialized) return;
    try {
      final config = PostHogConfig(AppConfig.posthogApiKey)
        ..host = AppConfig.posthogHost
        ..captureApplicationLifecycleEvents = true
        ..personProfiles = PostHogPersonProfiles.identifiedOnly
        ..debug = kDebugMode;
      await Posthog().setup(config);
      _initialized = true;
    } catch (e) {
      debugPrint('PostHog initialization skipped: $e');
    }
  }

  void setEnabled(bool enabled) {
    _enabled = enabled;
    if (!_initialized) return;
    if (enabled) {
      Posthog().enable();
    } else {
      Posthog().disable();
    }
  }

  Future<void> identifyUser(String userId) async {
    if (!_initialized || !_enabled) return;
    try {
      await Posthog().identify(userId: userId);
    } catch (e) {
      debugPrint('PostHog identify error: $e');
    }
  }

  Future<void> reset() async {
    if (!_initialized) return;
    try {
      await Posthog().reset();
    } catch (e) {
      debugPrint('PostHog reset error: $e');
    }
  }

  Future<void> capture(
    String eventName, {
    Map<String, Object>? properties,
  }) async {
    if (!_enabled) return;
    if (!_initialized) {
      if (kDebugMode) {
        debugPrint('[Analytics] $eventName ${properties ?? {}}');
      }
      return;
    }
    try {
      await Posthog().capture(eventName: eventName, properties: properties);
    } catch (e) {
      debugPrint('PostHog capture error ($eventName): $e');
    }
  }

  Future<void> trackAppOpened() => capture('app_opened');

  Future<void> trackRegistered(String method) =>
      capture('user_registered', properties: {'method': method});

  Future<void> trackLogin(String method) =>
      capture('user_logged_in', properties: {'method': method});

  Future<void> trackBankSearch({
    required String state,
    required String district,
    required String category,
  }) =>
      capture('bank_searched', properties: {
        'state': state,
        'district': district,
        'category': category,
      });

  Future<void> trackLoanComparison({
    required String loanType,
    required double lowestRate,
    required String preferredBank,
  }) =>
      capture('loan_compared', properties: {
        'loan_type': loanType,
        'lowest_rate': lowestRate,
        'preferred_bank': preferredBank,
      });

  Future<void> trackEmiCalculated({
    required String loanType,
    required int tenureMonths,
    required double annualRate,
  }) =>
      capture('emi_calculated', properties: {
        'loan_type': loanType,
        'tenure_months': tenureMonths,
        'annual_rate': annualRate,
      });

  Future<void> trackApplicationPortalClick({
    required String bankName,
    required String loanType,
    required bool isDirectPortal,
  }) =>
      capture('application_portal_clicked', properties: {
        'bank_name': bankName,
        'loan_type': loanType,
        'is_direct_portal': isDirectPortal,
      });
}
