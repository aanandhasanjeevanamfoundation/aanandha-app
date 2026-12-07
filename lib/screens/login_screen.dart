import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart' hide Text;

import '../services/language_service.dart';
import '../widgets/app_text.dart';

import '../services/api_service.dart';
import '../services/auth_service.dart';
import '../services/social_auth_service.dart';
import '../theme/app_theme.dart';
import '../widgets/ui.dart';
import 'enter_app.dart';
import 'forgot_password_screen.dart';
import 'register_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _busy = false;
  bool _hidePassword = true;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  /// Login with email + password. No OTP here: the OTP is only for register.
  Future<void> _login() async {
    final email = _email.text.trim();
    final password = _password.text;
    if (!email.contains('@')) {
      showSnack(context, 'Enter a valid email');
      return;
    }
    if (password.isEmpty) {
      showSnack(context, 'Enter your password');
      return;
    }
    setState(() => _busy = true);
    try {
      appAuth.clearPendingDetails();
      final isNew = await appAuth.loginWithPassword(email, password);
      if (!mounted) return;
      await enterApp(context, isNew: isNew);
    } on ApiException catch (e) {
      if (mounted) showSnack(context, e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// Google / Facebook login. A returning member goes straight in, a new one
  /// is registered with their account details and sees the Profile page.
  Future<void> _social(Future<bool> Function() login) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final isNew = await login();
      if (!mounted) return;
      await enterApp(context, isNew: isNew);
    } on ApiException catch (e) {
      if (mounted && e.code != 'cancelled') showSnack(context, e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    // Warm welcome page like the reference design: full photo, a dark amber
    // fade at the bottom, a big line, and the sign in form under it.
    return Scaffold(
      backgroundColor: AppColors.greenDark,
      body: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            'assets/images/login_bg.webp',
            fit: BoxFit.cover,
            alignment: Alignment.topCenter,
            errorBuilder: (_, _, _) => const SizedBox.shrink(),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
              child: Align(
                alignment: Alignment.topLeft,
                child: const BrandLogo(width: 72),
              ),
            ),
          ),
          Align(
            alignment: Alignment.bottomCenter,
            child: SingleChildScrollView(
              reverse: true,
              child: _glassSheet(context),
            ),
          ),
        ],
      ),
    );
  }

  /// Frosted see-through panel at the bottom with the sign in form.
  Widget _glassSheet(BuildContext context) {
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(34)),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
        child: _sheetBody(context),
      ),
    );
  }

  Widget _sheetBody(BuildContext context) {
    return Container(
      width: double.infinity,
      // See-through: the photo shows behind the form.
      color: Colors.white.withValues(alpha: 0.5),
      padding: EdgeInsets.fromLTRB(
        24,
        22,
        24,
        MediaQuery.paddingOf(context).bottom + 20,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'A moment of calm,\njust for you.',
            style: TextStyle(
              color: AppColors.text,
              fontSize: 32,
              fontWeight: FontWeight.w700,
              height: 1.15,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Breathe deeply with guided meditations made for peace and focus.',
            style: TextStyle(color: AppColors.muted),
          ),
          const SizedBox(height: 18),
          TextField(
            controller: _email,
            keyboardType: TextInputType.emailAddress,
            style: const TextStyle(
              color: AppColors.green,
              fontWeight: FontWeight.w600,
            ),
            decoration: InputDecoration(
              labelText: tr('Email'),
              labelStyle: const TextStyle(color: AppColors.green),
              floatingLabelStyle: const TextStyle(color: AppColors.green),
              prefixIcon: const Icon(
                Icons.email_outlined,
                color: AppColors.green,
              ),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _password,
            obscureText: _hidePassword,
            onSubmitted: (_) => _busy ? null : _login(),
            style: const TextStyle(
              color: AppColors.green,
              fontWeight: FontWeight.w600,
            ),
            decoration: InputDecoration(
              labelText: tr('Password'),
              labelStyle: const TextStyle(color: AppColors.green),
              floatingLabelStyle: const TextStyle(color: AppColors.green),
              prefixIcon: const Icon(
                Icons.lock_outline,
                color: AppColors.green,
              ),
              suffixIcon: IconButton(
                icon: Icon(
                  _hidePassword ? Icons.visibility_off : Icons.visibility,
                ),
                onPressed: () => setState(() => _hidePassword = !_hidePassword),
              ),
            ),
          ),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: _busy
                  ? null
                  : () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const ForgotPasswordScreen(),
                      ),
                    ),
              child: const Text(
                'Forgot password?',
                style: TextStyle(
                  color: AppColors.green,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              Expanded(
                flex: 3,
                child: GestureDetector(
                  onTap: _busy ? null : _login,
                  child: Container(
                    height: 56,
                    padding: const EdgeInsets.only(left: 22, right: 6),
                    decoration: BoxDecoration(
                      gradient: AppColors.buttonGradient,
                      borderRadius: BorderRadius.circular(28),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            _busy ? 'Please wait...' : 'Login',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                        ),
                        Container(
                          width: 44,
                          height: 44,
                          decoration: const BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.arrow_forward,
                            color: AppColors.green,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 2,
                child: GestureDetector(
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const RegisterScreen()),
                  ),
                  child: Container(
                    height: 56,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(28),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: const Text(
                      'Register',
                      style: TextStyle(
                        color: AppColors.green,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              const Text(
                'or login with',
                style: TextStyle(color: AppColors.muted),
              ),
              const Spacer(),
              _SocialButton(
                icon: Icons.g_mobiledata,
                onTap: () => _social(SocialAuth.google),
              ),
              const SizedBox(width: 14),
              _SocialButton(
                icon: Icons.facebook,
                onTap: () => _social(SocialAuth.facebook),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SocialButton extends StatelessWidget {
  const _SocialButton({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      customBorder: const CircleBorder(),
      child: Container(
        width: 50,
        height: 50,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.white,
          border: Border.all(color: AppColors.border),
        ),
        child: Icon(icon, color: AppColors.green, size: 30),
      ),
    );
  }
}
