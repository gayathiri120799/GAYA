import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import '../core/services/analytics_service.dart';
import '../core/services/firebase_auth_service.dart';
import '../core/services/subscription_service.dart';
import '../core/services/supabase_service.dart';
import '../data/models/user_data_models.dart';
import '../data/repositories/user_data_repository.dart';

class AuthProvider extends ChangeNotifier {
  AuthProvider({required UserDataRepository userDataRepository})
      : _userDataRepository = userDataRepository;

  final UserDataRepository _userDataRepository;
  StreamSubscription<User?>? _authSub;

  User? _user;
  UserProfileModel? _profile;
  bool _loading = false;
  String? _error;

  User? get user => _user;
  UserProfileModel? get profile => _profile;
  bool get isAuthenticated => _user != null;
  bool get isLoading => _loading;
  String? get error => _error;
  bool get isFirebaseReady => FirebaseAuthService.instance.isReady;
  String? get firebaseSetupNote => FirebaseAuthService.instance.initError;

  String? get userId => _user?.uid;
  String get displayName =>
      _profile?.fullName ??
      _user?.displayName ??
      _user?.email?.split('@').first ??
      'Guest User';
  String get emailOrPhone =>
      _user?.email ?? _user?.phoneNumber ?? 'Browse mode (not signed in)';

  void startListening() {
    _user = FirebaseAuthService.instance.currentUser;
    if (_user != null) {
      unawaited(_syncUser(_user!));
    }
    _authSub?.cancel();
    _authSub = FirebaseAuthService.instance.authStateChanges.listen((user) {
      _user = user;
      if (user != null) {
        unawaited(_syncUser(user));
      } else {
        _profile = null;
      }
      notifyListeners();
    });
  }

  Future<void> _syncUser(User user, {String authProvider = 'firebase_email'}) async {
    await SupabaseService.instance.syncAuthenticatedUser(
      userId: user.uid,
      email: user.email,
      phone: user.phoneNumber,
      authProvider: user.phoneNumber != null && user.email == null
          ? 'firebase_phone'
          : authProvider,
      emailVerified: user.emailVerified,
    );
    await AnalyticsService.instance.identifyUser(user.uid);
    await SubscriptionService.instance.logIn(user.uid);

    final loaded = await _userDataRepository.fetchProfile(
      user.uid,
      email: user.email,
    );
    _profile = loaded ??
        UserProfileModel(
          userId: user.uid,
          fullName: user.displayName,
          email: user.email,
          phone: user.phoneNumber,
        );
    notifyListeners();
  }

  Future<bool> registerWithEmail({
    required String fullName,
    required String email,
    required String password,
  }) async {
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      final cred = await FirebaseAuthService.instance.registerWithEmail(
        email: email,
        password: password,
        fullName: fullName,
      );
      _user = cred.user;
      if (_user != null) {
        await _syncUser(_user!);
        await saveProfile(fullName: fullName);
      }
      await AnalyticsService.instance.trackRegistered('email');
      return true;
    } catch (e) {
      _error = FirebaseAuthService.friendlyError(e);
      return false;
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<bool> signInWithEmail({
    required String email,
    required String password,
  }) async {
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      final cred = await FirebaseAuthService.instance.signInWithEmail(
        email: email,
        password: password,
      );
      _user = cred.user;
      if (_user != null) {
        await _syncUser(_user!);
      }
      await AnalyticsService.instance.trackLogin('email');
      return true;
    } catch (e) {
      _error = FirebaseAuthService.friendlyError(e);
      return false;
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<bool> sendPasswordReset(String email) async {
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      await FirebaseAuthService.instance.sendPasswordReset(email);
      return true;
    } catch (e) {
      _error = FirebaseAuthService.friendlyError(e);
      return false;
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<void> saveProfile({
    String? fullName,
    String? phone,
    String? state,
    String? district,
    int? age,
    String? employmentType,
    double? monthlyIncome,
    double? existingEmiObligations,
  }) async {
    final uid = userId;
    if (uid == null) return;
    final updated = UserProfileModel(
      userId: uid,
      fullName: fullName ?? _profile?.fullName ?? _user?.displayName,
      email: _user?.email,
      phone: phone ?? _profile?.phone ?? _user?.phoneNumber,
      preferredState: state ?? _profile?.preferredState,
      preferredDistrict: district ?? _profile?.preferredDistrict,
      age: age ?? _profile?.age,
      employmentType: employmentType ?? _profile?.employmentType,
      monthlyIncome: monthlyIncome ?? _profile?.monthlyIncome,
      existingEmiObligations:
          existingEmiObligations ?? _profile?.existingEmiObligations,
    );
    _profile = updated;
    notifyListeners();
    await _userDataRepository.upsertProfile(updated);
  }

  Future<void> signOut() async {
    await FirebaseAuthService.instance.signOut();
    await AnalyticsService.instance.reset();
    await SubscriptionService.instance.logOut();
    _user = null;
    _profile = null;
    _error = null;
    notifyListeners();
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _authSub?.cancel();
    super.dispose();
  }
}
