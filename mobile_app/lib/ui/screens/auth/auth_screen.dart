import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/validators.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/banking_data_provider.dart';
import '../../../providers/subscription_provider.dart';
import '../../widgets/common_widgets.dart';
import 'phone_auth_screen.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key, this.initialRegister = false});
  final bool initialRegister;

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  late bool _isRegister;
  bool _obscurePassword = true;

  @override
  void initState() {
    super.initState();
    _isRegister = widget.initialRegister;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    return Scaffold(
      appBar: AppBar(title: Text(_isRegister ? 'Create Account' : 'Sign In')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
          children: [
            const Center(child: BrandLogoMark(size: 64)),
            const SizedBox(height: 14),
            Text(
              _isRegister ? 'Join Bank Bridge India' : 'Welcome Back',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: 6),
            Text(
              'Sign in with Firebase Authentication to sync saved banks, loan comparisons, EMI history & portal clicks with Supabase.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 13),
            ),
            const SizedBox(height: 18),
            if (!auth.isFirebaseReady) ...[
              NoticeBanner(
                tone: NoticeTone.warning,
                title: 'Firebase Configuration Needed',
                message: auth.firebaseSetupNote ??
                    'Add android/app/google-services.json from Firebase Console to enable live authentication. You can still browse all banking tools right away.',
              ),
              const SizedBox(height: 16),
            ],
            if (auth.error != null) ...[
              NoticeBanner(
                tone: NoticeTone.warning,
                title: 'Authentication Error',
                message: auth.error!,
              ),
              const SizedBox(height: 14),
            ],
            Card(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (_isRegister) ...[
                      TextFormField(
                        controller: _nameController,
                        textCapitalization: TextCapitalization.words,
                        validator: AppValidators.name,
                        decoration: const InputDecoration(
                          labelText: 'Full Name',
                          prefixIcon: Icon(Icons.person_outline_rounded),
                        ),
                      ),
                      const SizedBox(height: 14),
                    ],
                    TextFormField(
                      controller: _emailController,
                      keyboardType: TextInputType.emailAddress,
                      validator: AppValidators.email,
                      decoration: const InputDecoration(
                        labelText: 'Email Address',
                        prefixIcon: Icon(Icons.email_outlined),
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _passwordController,
                      obscureText: _obscurePassword,
                      validator: AppValidators.password,
                      decoration: InputDecoration(
                        labelText: 'Password',
                        prefixIcon: const Icon(Icons.lock_outline_rounded),
                        suffixIcon: IconButton(
                          onPressed: () => setState(
                            () => _obscurePassword = !_obscurePassword,
                          ),
                          icon: Icon(
                            _obscurePassword
                                ? Icons.visibility_outlined
                                : Icons.visibility_off_outlined,
                          ),
                        ),
                      ),
                    ),
                    if (!_isRegister)
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton(
                          onPressed: auth.isLoading ? null : _handleForgotPassword,
                          child: const Text('Forgot password?'),
                        ),
                      ),
                    const SizedBox(height: 10),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: BrandColors.navy,
                        minimumSize: const Size(double.infinity, 50),
                      ),
                      onPressed: auth.isLoading ? null : _handleSubmit,
                      child: auth.isLoading
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.4,
                                color: Colors.white,
                              ),
                            )
                          : Text(_isRegister ? 'Create Account' : 'Sign In'),
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const PhoneAuthScreen(),
                        ),
                      ),
                      icon: const Icon(Icons.sms_outlined, size: 18),
                      label: const Text('Sign In with Mobile OTP'),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  _isRegister
                      ? 'Already have an account?'
                      : 'New to Bank Bridge India?',
                ),
                TextButton(
                  onPressed: () {
                    auth.clearError();
                    setState(() => _isRegister = !_isRegister);
                  },
                  child: Text(
                    _isRegister ? 'Sign In' : 'Create Account',
                    style: const TextStyle(
                      color: BrandColors.orange,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _handleSubmit() async {
    if (!_formKey.currentState!.validate()) return;
    final auth = context.read<AuthProvider>();
    final banking = context.read<BankingDataProvider>();
    final sub = context.read<SubscriptionProvider>();

    final ok = _isRegister
        ? await auth.registerWithEmail(
            fullName: _nameController.text.trim(),
            email: _emailController.text.trim(),
            password: _passwordController.text,
          )
        : await auth.signInWithEmail(
            email: _emailController.text.trim(),
            password: _passwordController.text,
          );

    if (ok && mounted) {
      await banking.loadUserHistory(auth.userId);
      await sub.refresh(userId: auth.userId);
      if (mounted) Navigator.of(context).pop();
    }
  }

  Future<void> _handleForgotPassword() async {
    final email = _emailController.text.trim();
    final validation = AppValidators.email(email);
    if (validation != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Enter your valid email address first to reset password.'),
        ),
      );
      return;
    }
    final ok = await context.read<AuthProvider>().sendPasswordReset(email);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? 'Password reset email sent to $email.'
              : (context.read<AuthProvider>().error ?? 'Unable to send reset email.'),
        ),
      ),
    );
  }
}
