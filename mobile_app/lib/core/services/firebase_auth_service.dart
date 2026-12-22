import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import '../config/app_config.dart';

/// Firebase Authentication service supporting email/password, password reset,
/// phone OTP, auth state persistence, and ID token export for Supabase RLS.
class FirebaseAuthService {
  FirebaseAuthService._();

  static final FirebaseAuthService instance = FirebaseAuthService._();

  bool _initialized = false;
  String? _initError;

  bool get isReady => _initialized;
  String? get initError => _initError;

  FirebaseAuth? get _auth => _initialized ? FirebaseAuth.instance : null;
  User? get currentUser => _auth?.currentUser;

  Stream<User?> get authStateChanges =>
      _auth?.authStateChanges() ?? const Stream<User?>.empty();

  Future<void> initialize() async {
    if (_initialized) return;
    try {
      if (AppConfig.hasFirebaseDartDefines) {
        await Firebase.initializeApp(
          options: const FirebaseOptions(
            apiKey: AppConfig.firebaseApiKey,
            appId: AppConfig.firebaseAppId,
            messagingSenderId: AppConfig.firebaseMessagingSenderId,
            projectId: AppConfig.firebaseProjectId,
          ),
        );
      } else {
        // Uses android/app/google-services.json when added by the developer.
        await Firebase.initializeApp();
      }
      _initialized = true;
      _initError = null;
    } catch (e) {
      _initialized = false;
      _initError =
          'Firebase is not configured yet. Add android/app/google-services.json or supply FIREBASE_* values via --dart-define-from-file=.env.json.';
      debugPrint('Firebase initialization skipped: $e');
    }
  }

  Future<String?> getIdToken() async {
    try {
      return await _auth?.currentUser?.getIdToken();
    } catch (_) {
      return null;
    }
  }

  void _requireReady() {
    if (!_initialized || _auth == null) {
      throw StateError(
        _initError ?? 'Firebase Authentication is not configured.',
      );
    }
  }

  Future<UserCredential> registerWithEmail({
    required String email,
    required String password,
    required String fullName,
  }) async {
    _requireReady();
    final credential = await _auth!.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    await credential.user?.updateDisplayName(fullName.trim());
    await credential.user?.reload();
    return credential;
  }

  Future<UserCredential> signInWithEmail({
    required String email,
    required String password,
  }) async {
    _requireReady();
    return _auth!.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
  }

  Future<void> sendPasswordReset(String email) async {
    _requireReady();
    await _auth!.sendPasswordResetEmail(email: email.trim());
  }

  Future<void> verifyPhoneNumber({
    required String phoneNumberE164,
    required void Function(PhoneAuthCredential credential) onCompleted,
    required void Function(FirebaseAuthException error) onFailed,
    required void Function(String verificationId, int? resendToken) onCodeSent,
    required void Function(String verificationId) onTimeout,
    int? resendToken,
  }) async {
    _requireReady();
    await _auth!.verifyPhoneNumber(
      phoneNumber: phoneNumberE164,
      forceResendingToken: resendToken,
      verificationCompleted: onCompleted,
      verificationFailed: onFailed,
      codeSent: onCodeSent,
      codeAutoRetrievalTimeout: onTimeout,
    );
  }

  Future<UserCredential> signInWithPhoneCode({
    required String verificationId,
    required String smsCode,
  }) async {
    _requireReady();
    final credential = PhoneAuthProvider.credential(
      verificationId: verificationId,
      smsCode: smsCode.trim(),
    );
    return _auth!.signInWithCredential(credential);
  }

  Future<void> signOut() async {
    if (!_initialized) return;
    await _auth?.signOut();
  }

  static String friendlyError(Object error) {
    if (error is FirebaseAuthException) {
      switch (error.code) {
        case 'invalid-email':
          return 'The email address format is invalid.';
        case 'user-disabled':
          return 'This account has been disabled.';
        case 'user-not-found':
        case 'wrong-password':
        case 'invalid-credential':
          return 'Incorrect email or password. Please try again.';
        case 'email-already-in-use':
          return 'An account already exists for this email address.';
        case 'weak-password':
          return 'Password is too weak. Use at least 8 characters with letters and numbers.';
        case 'too-many-requests':
          return 'Too many attempts. Please wait a moment before trying again.';
        case 'network-request-failed':
          return 'No internet connection. Please check your network.';
        case 'invalid-verification-code':
          return 'Invalid SMS OTP code. Please check and try again.';
        case 'session-expired':
          return 'OTP session expired. Please request a new OTP.';
        default:
          return error.message ?? 'Authentication failed (${error.code}).';
      }
    }
    return error.toString().replaceFirst('Bad state: ', '');
  }
}
