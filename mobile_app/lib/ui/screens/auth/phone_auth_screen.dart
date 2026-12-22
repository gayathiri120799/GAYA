import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/services/analytics_service.dart';
import '../../../core/services/firebase_auth_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/validators.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/banking_data_provider.dart';
import '../../widgets/common_widgets.dart';

class PhoneAuthScreen extends StatefulWidget {
  const PhoneAuthScreen({super.key});

  @override
  State<PhoneAuthScreen> createState() => _PhoneAuthScreenState();
}

class _PhoneAuthScreenState extends State<PhoneAuthScreen> {
  final _phoneController = TextEditingController();
  final _otpController = TextEditingController();
  String? _verificationId;
  int? _resendToken;
  bool _sending = false;
  bool _verifying = false;
  String? _message;

  @override
  void dispose() {
    _phoneController.dispose();
    _otpController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    return Scaffold(
      appBar: AppBar(title: const Text('Mobile OTP Sign-In')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const NoticeBanner(
            tone: NoticeTone.info,
            title: 'App Sign-In Only (Not Bank KYC)',
            message:
                'Phone OTP confirms access to your mobile number for Bank Bridge India only. Bank KYC is always performed separately on the selected bank\'s official portal.',
          ),
          const SizedBox(height: 16),
          if (!auth.isFirebaseReady) ...[
            NoticeBanner(
              tone: NoticeTone.warning,
              title: 'Firebase Phone Auth Setup Required',
              message: auth.firebaseSetupNote ??
                  'Configure Firebase Phone Authentication and SHA-1/SHA-256 fingerprints in Firebase Console.',
            ),
            const SizedBox(height: 16),
          ],
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextField(
                    controller: _phoneController,
                    keyboardType: TextInputType.phone,
                    maxLength: 10,
                    decoration: const InputDecoration(
                      labelText: '10-digit Indian Mobile Number',
                      prefixText: '+91 ',
                      prefixIcon: Icon(Icons.phone_android_rounded),
                    ),
                  ),
                  const SizedBox(height: 10),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: BrandColors.navy,
                    ),
                    onPressed: _sending ? null : _sendOtp,
                    child: _sending
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : Text(_verificationId == null ? 'Send OTP' : 'Resend OTP'),
                  ),
                  if (_verificationId != null) ...[
                    const SizedBox(height: 18),
                    TextField(
                      controller: _otpController,
                      keyboardType: TextInputType.number,
                      maxLength: 6,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 22,
                        letterSpacing: 8,
                        fontWeight: FontWeight.w800,
                      ),
                      decoration: const InputDecoration(
                        labelText: '6-digit SMS OTP',
                      ),
                    ),
                    const SizedBox(height: 10),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: BrandColors.orange,
                      ),
                      onPressed: _verifying ? null : _verifyOtp,
                      child: _verifying
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Text('Verify & Sign In'),
                    ),
                  ],
                  if (_message != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      _message!,
                      style: const TextStyle(fontSize: 13, height: 1.4),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _sendOtp() async {
    final err = AppValidators.indianMobile(_phoneController.text);
    if (err != null) {
      setState(() => _message = err);
      return;
    }
    setState(() {
      _sending = true;
      _message = null;
    });
    final e164 = AppValidators.normalizePhoneE164(_phoneController.text);
    try {
      await FirebaseAuthService.instance.verifyPhoneNumber(
        phoneNumberE164: e164,
        resendToken: _resendToken,
        onCompleted: (cred) async {
          setState(() => _message = 'Phone verified automatically.');
        },
        onFailed: (e) {
          if (!mounted) return;
          setState(() {
            _sending = false;
            _message = FirebaseAuthService.friendlyError(e);
          });
        },
        onCodeSent: (verificationId, resendToken) {
          if (!mounted) return;
          setState(() {
            _sending = false;
            _verificationId = verificationId;
            _resendToken = resendToken;
            _message = 'OTP sent to $e164. Enter the 6-digit code above.';
          });
        },
        onTimeout: (verificationId) {
          if (!mounted) return;
          setState(() => _verificationId = verificationId);
        },
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _sending = false;
        _message = FirebaseAuthService.friendlyError(e);
      });
    }
  }

  Future<void> _verifyOtp() async {
    if (_verificationId == null || _otpController.text.trim().length != 6) {
      setState(() => _message = 'Enter the 6-digit OTP code.');
      return;
    }
    setState(() {
      _verifying = true;
      _message = null;
    });
    try {
      final cred = await FirebaseAuthService.instance.signInWithPhoneCode(
        verificationId: _verificationId!,
        smsCode: _otpController.text.trim(),
      );
      await AnalyticsService.instance.trackLogin('phone_otp');
      if (!mounted) return;
      await context.read<BankingDataProvider>().loadUserHistory(cred.user?.uid);
      if (mounted) {
        Navigator.of(context)
          ..pop()
          ..pop();
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _verifying = false;
        _message = FirebaseAuthService.friendlyError(e);
      });
    }
  }
}
