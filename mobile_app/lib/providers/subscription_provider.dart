import 'package:flutter/foundation.dart';
import 'package:purchases_flutter/purchases_flutter.dart';
import '../core/services/subscription_service.dart';
import '../data/repositories/user_data_repository.dart';

class SubscriptionProvider extends ChangeNotifier {
  SubscriptionProvider({required UserDataRepository userDataRepository})
      : _userDataRepository = userDataRepository;

  final UserDataRepository _userDataRepository;

  bool _isPro = false;
  bool _isConfigured = false;
  bool _loading = false;
  String? _activeProductId;
  DateTime? _expiresAt;
  Offerings? _offerings;
  String? _statusMessage;

  bool get isPro => _isPro;
  bool get isConfigured => _isConfigured;
  bool get isLoading => _loading;
  String? get activeProductId => _activeProductId;
  DateTime? get expiresAt => _expiresAt;
  Offerings? get offerings => _offerings;
  String? get statusMessage => _statusMessage;

  Future<void> refresh({String? userId}) async {
    _loading = true;
    notifyListeners();
    final snap = await SubscriptionService.instance.fetchSnapshot();
    _applySnapshot(snap, userId: userId);
    _loading = false;
    notifyListeners();
  }

  Future<bool> purchase(Package package, {String? userId}) async {
    _loading = true;
    _statusMessage = null;
    notifyListeners();
    try {
      final snap = await SubscriptionService.instance.purchasePackage(package);
      _applySnapshot(snap, userId: userId);
      return snap.isPro;
    } catch (e) {
      _statusMessage = 'Purchase cancelled or failed: $e';
      return false;
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<bool> restore({String? userId}) async {
    _loading = true;
    _statusMessage = null;
    notifyListeners();
    try {
      final snap = await SubscriptionService.instance.restorePurchases();
      _applySnapshot(snap, userId: userId);
      _statusMessage = snap.isPro
          ? 'Pro subscription restored successfully.'
          : 'No active Pro subscription found.';
      return snap.isPro;
    } catch (e) {
      _statusMessage = 'Restore failed: $e';
      return false;
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  void _applySnapshot(SubscriptionSnapshot snap, {String? userId}) {
    _isPro = snap.isPro;
    _isConfigured = snap.isConfigured;
    _activeProductId = snap.activeProductId;
    _expiresAt = snap.expirationDate;
    _offerings = snap.offerings ?? _offerings;
    _statusMessage = snap.statusMessage;

    if (userId != null && snap.isConfigured) {
      _userDataRepository.syncSubscriptionStatus(
        userId: userId,
        isPro: snap.isPro,
        productId: snap.activeProductId,
        expiresAt: snap.expirationDate,
      );
    }
  }
}
