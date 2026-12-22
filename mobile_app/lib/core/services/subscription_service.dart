import 'package:flutter/foundation.dart';
import 'package:purchases_flutter/purchases_flutter.dart';
import '../config/app_config.dart';

class SubscriptionSnapshot {
  const SubscriptionSnapshot({
    required this.isPro,
    required this.isConfigured,
    this.activeProductId,
    this.expirationDate,
    this.offerings,
    this.statusMessage,
  });

  final bool isPro;
  final bool isConfigured;
  final String? activeProductId;
  final DateTime? expirationDate;
  final Offerings? offerings;
  final String? statusMessage;
}

/// Optional RevenueCat integration for Bank Bridge India Pro features.
/// Core bank discovery, basic loan comparison, and EMI calculations stay free.
class SubscriptionService {
  SubscriptionService._();

  static final SubscriptionService instance = SubscriptionService._();
  bool _initialized = false;

  bool get isConfigured => AppConfig.isRevenueCatConfigured && _initialized;

  Future<void> initialize({String? appUserId}) async {
    if (!AppConfig.isRevenueCatConfigured || _initialized) return;
    try {
      await Purchases.setLogLevel(kDebugMode ? LogLevel.debug : LogLevel.error);
      final configuration = PurchasesConfiguration(AppConfig.revenueCatAndroidKey)
        ..appUserID = appUserId;
      await Purchases.configure(configuration);
      _initialized = true;
    } catch (e) {
      debugPrint('RevenueCat initialization skipped: $e');
    }
  }

  Future<void> logIn(String appUserId) async {
    if (!_initialized) return;
    try {
      await Purchases.logIn(appUserId);
    } catch (e) {
      debugPrint('RevenueCat logIn error: $e');
    }
  }

  Future<void> logOut() async {
    if (!_initialized) return;
    try {
      await Purchases.logOut();
    } catch (e) {
      debugPrint('RevenueCat logOut error: $e');
    }
  }

  Future<SubscriptionSnapshot> fetchSnapshot() async {
    if (!_initialized) {
      return const SubscriptionSnapshot(
        isPro: false,
        isConfigured: false,
        statusMessage:
            'RevenueCat Android API key is not configured yet. Essential banking tools remain free.',
      );
    }

    try {
      final customerInfo = await Purchases.getCustomerInfo();
      final entitlement =
          customerInfo.entitlements.active[AppConfig.revenueCatEntitlementId];
      final offerings = await Purchases.getOfferings();
      DateTime? expires;
      if (entitlement?.expirationDate != null) {
        expires = DateTime.tryParse(entitlement!.expirationDate!);
      }
      return SubscriptionSnapshot(
        isPro: entitlement != null,
        isConfigured: true,
        activeProductId: entitlement?.productIdentifier,
        expirationDate: expires,
        offerings: offerings,
      );
    } catch (e) {
      return SubscriptionSnapshot(
        isPro: false,
        isConfigured: true,
        statusMessage: 'Unable to reach subscription service: $e',
      );
    }
  }

  Future<SubscriptionSnapshot> purchasePackage(Package package) async {
    final customerInfo = await Purchases.purchasePackage(package);
    final entitlement =
        customerInfo.entitlements.active[AppConfig.revenueCatEntitlementId];
    DateTime? expires;
    if (entitlement?.expirationDate != null) {
      expires = DateTime.tryParse(entitlement!.expirationDate!);
    }
    return SubscriptionSnapshot(
      isPro: entitlement != null,
      isConfigured: true,
      activeProductId: entitlement?.productIdentifier,
      expirationDate: expires,
    );
  }

  Future<SubscriptionSnapshot> restorePurchases() async {
    final customerInfo = await Purchases.restorePurchases();
    final entitlement =
        customerInfo.entitlements.active[AppConfig.revenueCatEntitlementId];
    DateTime? expires;
    if (entitlement?.expirationDate != null) {
      expires = DateTime.tryParse(entitlement!.expirationDate!);
    }
    return SubscriptionSnapshot(
      isPro: entitlement != null,
      isConfigured: true,
      activeProductId: entitlement?.productIdentifier,
      expirationDate: expires,
    );
  }
}
