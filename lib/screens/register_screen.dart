import 'package:flutter/material.dart' hide Text;

import '../data/app_info.dart';
import '../services/language_service.dart';
import '../widgets/app_text.dart';

import '../services/api_service.dart';
import '../services/auth_service.dart';
import '../services/profile_service.dart';
import '../theme/app_theme.dart';
import '../widgets/ui.dart';
import 'login_screen.dart';
import 'legal_screen.dart';
import 'otp_screen.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _first = TextEditingController();
  final _last = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _password = TextEditingController();
  bool _hidePassword = true;
  bool _busy = false;
  bool _agreed = false;

  @override
  void dispose() {
    _first.dispose();
    _last.dispose();
    _email.dispose();
    _phone.dispose();
    _password.dispose();
    super.dispose();
  }

  String? _required(String? v) =>
      (v == null || v.trim().isEmpty) ? 'Required' : null;

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (!_agreed) {
      showSnack(context, 'Please agree to the Terms & Conditions');
      return;
    }
    final phone = _phone.text.trim();
    setState(() => _busy = true);
    try {
      // Firebase sends the OTP SMS. The details go to the backend after the
      // code is verified.
      final dev = await appAuth.sendPhoneOtp(
        phone,
        details: {
          'firstName': _first.text.trim(),
          'lastName': _last.text.trim(),
          'email': _email.text.trim(),
          'phone': phone,
          'password': _password.text,
        },
      );
      appProfile.update(
        firstName: _first.text.trim(),
        lastName: _last.text.trim(),
        email: _email.text.trim(),
      );
      appProfile.setPassword(_password.text);
      if (!mounted) return;
      showSnack(
        context,
        'OTP sent to +91 $phone on WhatsApp. Please check WhatsApp',
      );
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => OtpScreen(phone: phone, devOtp: dev),
        ),
      );
    } on ApiException catch (e) {
      if (mounted) showSnack(context, e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.card,
      // Plain white top bar (the app-wide green bar is not used on Register).
      appBar: AppBar(
        title: const Text('Register'),
        backgroundColor: AppColors.card,
        foregroundColor: AppColors.text,
        titleTextStyle: TextStyle(
          fontFamily: AppFonts.heading,
          fontSize: 20,
          color: AppColors.text,
        ),
        shape: const Border(),
        systemOverlayStyle: AppColors.overlay,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const _Steps(),
              const SizedBox(height: 24),
              Text(
                'Personal Details',
                style: TextStyle(
                  color: AppColors.text,
                  fontFamily: AppFonts.heading,
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _first,
                validator: _required,
                decoration: InputDecoration(
                  labelText: tr('First Name *'),
                  hintText: tr('Enter your first name'),
                ),
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _last,
                validator: _required,
                decoration: InputDecoration(
                  labelText: tr('Last Name *'),
                  hintText: tr('Enter your last name'),
                ),
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                validator: (v) =>
                    RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]{2,}$')
                        .hasMatch((v ?? '').trim())
                    ? null
                    : 'Enter a valid email (example: name@gmail.com)',
                decoration: InputDecoration(
                  labelText: tr('Email *'),
                  hintText: 'name@gmail.com',
                ),
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _phone,
                keyboardType: TextInputType.phone,
                maxLength: 10,
                validator: (v) => RegExp(r'^\d{10}$').hasMatch(v ?? '')
                    ? null
                    : 'Enter a 10 digit WhatsApp number',
                decoration: InputDecoration(
                  labelText: tr('WhatsApp Number *'),
                  hintText: tr('10 digit WhatsApp number (OTP comes here)'),
                  counterText: '',
                ),
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _password,
                obscureText: _hidePassword,
                validator: (v) =>
                    (v == null || v.length < 6) ? 'Minimum 6 characters' : null,
                decoration: InputDecoration(
                  labelText: tr('Set Password *'),
                  hintText: tr('Create a password (min 6 characters)'),
                  suffixIcon: IconButton(
                    icon: Icon(
                      _hidePassword ? Icons.visibility_off : Icons.visibility,
                    ),
                    onPressed: () =>
                        setState(() => _hidePassword = !_hidePassword),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Checkbox(
                    value: _agreed,
                    onChanged: (value) =>
                        setState(() => _agreed = value ?? false),
                  ),
                  Expanded(
                    child: GestureDetector(
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const LegalScreen(
                            title: 'Terms & Conditions',
                            text: termsText,
                          ),
                        ),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.only(top: 12),
                        child: Text.rich(
                          TextSpan(
                            text: 'I have read and agree to the ',
                            style: TextStyle(color: AppColors.text),
                            children: [
                              TextSpan(
                                text: 'Terms & Conditions',
                                style: TextStyle(
                                  color: AppColors.accent,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: _busy || !_agreed ? null : _submit,
                child: Text(_busy ? 'Sending...' : 'I Agree & Continue'),
              ),
              const SizedBox(height: 12),
              Center(
                child: GestureDetector(
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const LoginScreen()),
                  ),
                  child: Text.rich(
                    TextSpan(
                      text: 'Already have an account? ',
                      children: [
                        TextSpan(
                          text: 'Login',
                          style: TextStyle(
                            color: AppColors.accent,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Steps extends StatelessWidget {
  const _Steps();

  @override
  Widget build(BuildContext context) {
    Widget dot(int n, String label, bool active) {
      return Column(
        children: [
          CircleAvatar(
            radius: 14,
            backgroundColor: active ? AppColors.green : AppColors.border,
            child: Text(
              '$n',
              style: TextStyle(
                color: active ? Colors.white : AppColors.muted,
                fontSize: 15,
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(label, style: const TextStyle(fontSize: 15)),
        ],
      );
    }

    return Row(
      children: [
        dot(1, 'Details', true),
        const Expanded(child: Divider(indent: 8, endIndent: 8)),
        dot(2, 'OTP Verify', false),
        const Expanded(child: Divider(indent: 8, endIndent: 8)),
        dot(3, 'Profile', false),
      ],
    );
  }
}
