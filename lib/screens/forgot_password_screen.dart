import 'package:flutter/material.dart' hide Text;
import 'package:flutter/services.dart';

import '../services/language_service.dart';
import '../services/api_service.dart';
import '../services/auth_service.dart';
import '../theme/app_theme.dart';
import '../widgets/app_text.dart';
import '../widgets/ui.dart';
import 'enter_app.dart';

/// Forgot password in 3 steps: WhatsApp number -> OTP (verify the number) ->
/// new password.
class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

enum _Step { phone, otp, password }

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _phone = TextEditingController();
  final _otp = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();

  _Step _step = _Step.phone;
  String? _resetToken;
  bool _busy = false;
  bool _hide = true;

  @override
  void dispose() {
    _phone.dispose();
    _otp.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  /// Runs one server step with the busy flag and error message handled.
  Future<void> _run(Future<void> Function() action) async {
    setState(() => _busy = true);
    try {
      await action();
    } on ApiException catch (e) {
      if (!mounted) return;
      showSnack(context, e.message);
      // The ticket ran out: start from the phone number again.
      if (e.code == 'reset_expired') {
        setState(() {
          _step = _Step.phone;
          _resetToken = null;
        });
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _sendOtp() async {
    final phone = _phone.text.trim();
    if (!RegExp(r'^\d{10}$').hasMatch(phone)) {
      showSnack(context, 'Enter your 10 digit WhatsApp number');
      return;
    }
    await _run(() async {
      final devOtp = await appAuth.sendResetOtp(phone);
      if (!mounted) return;
      _otp.clear();
      setState(() => _step = _Step.otp);
      showSnack(
        context,
        devOtp == null ? 'OTP sent to $phone on WhatsApp' : 'Test OTP: $devOtp',
      );
    });
  }

  Future<void> _verifyOtp() async {
    if (_otp.text.trim().length != 4) {
      showSnack(context, 'Enter the 4 digit OTP');
      return;
    }
    await _run(() async {
      final ticket = await appAuth.verifyResetOtp(
        _phone.text.trim(),
        _otp.text.trim(),
      );
      if (!mounted) return;
      setState(() {
        _resetToken = ticket;
        _step = _Step.password;
      });
      showSnack(context, 'Number verified. Set your new password.');
    });
  }

  Future<void> _setPassword() async {
    if (_password.text.length < 6) {
      showSnack(context, 'Password needs at least 6 characters');
      return;
    }
    if (_password.text != _confirm.text) {
      showSnack(context, 'Passwords do not match');
      return;
    }
    await _run(() async {
      await appAuth.resetPassword(_resetToken!, _password.text);
      if (!mounted) return;
      showSnack(context, 'Password changed');
      await enterApp(context, isNew: false);
    });
  }

  InputDecoration _passwordDecoration(String label) => InputDecoration(
    labelText: tr(label),
    prefixIcon: const Icon(Icons.lock_outline),
    suffixIcon: IconButton(
      icon: Icon(_hide ? Icons.visibility_off : Icons.visibility),
      onPressed: () => setState(() => _hide = !_hide),
    ),
  );

  String get _intro => switch (_step) {
    _Step.phone =>
      'Enter the WhatsApp number you registered with. We will send you an OTP on WhatsApp.',
    _Step.otp =>
      'Enter the 4 digit OTP sent to ${_phone.text.trim()} on WhatsApp.',
    _Step.password => 'Choose your new password.',
  };

  String get _button => _busy
      ? 'Please wait...'
      : switch (_step) {
          _Step.phone => 'Send OTP',
          _Step.otp => 'Verify',
          _Step.password => 'Set new password',
        };

  VoidCallback get _onPressed => switch (_step) {
    _Step.phone => _sendOtp,
    _Step.otp => _verifyOtp,
    _Step.password => _setPassword,
  };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Forgot password'),
        // No green bar: it blends with the page.
        backgroundColor: Colors.transparent,
        foregroundColor: AppColors.greenDark,
        shape: const RoundedRectangleBorder(),
        systemOverlayStyle: SystemUiOverlayStyle.dark,
        titleTextStyle: const TextStyle(
          fontFamily: AppFonts.heading,
          fontSize: 20,
          color: AppColors.greenDark,
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(_intro),
            const SizedBox(height: 18),
            if (_step != _Step.password)
              TextField(
                controller: _phone,
                enabled: _step == _Step.phone,
                keyboardType: TextInputType.phone,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(10),
                ],
                decoration: InputDecoration(
                  labelText: tr('WhatsApp number'),
                  prefixIcon: Icon(Icons.phone_outlined),
                ),
              ),
            if (_step == _Step.otp) ...[
              const SizedBox(height: 14),
              TextField(
                controller: _otp,
                keyboardType: TextInputType.number,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(4),
                ],
                decoration: InputDecoration(
                  labelText: tr('OTP'),
                  prefixIcon: Icon(Icons.pin_outlined),
                ),
              ),
            ],
            if (_step == _Step.password) ...[
              TextField(
                controller: _password,
                obscureText: _hide,
                decoration: _passwordDecoration('New password'),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _confirm,
                obscureText: _hide,
                decoration: _passwordDecoration('Confirm new password'),
              ),
            ],
            const SizedBox(height: 24),
            FilledButton(
              onPressed: _busy ? null : _onPressed,
              child: Text(_button),
            ),
            if (_step == _Step.otp)
              TextButton(
                onPressed: _busy
                    ? null
                    : () => setState(() => _step = _Step.phone),
                child: const Text('Change number / resend OTP'),
              ),
          ],
        ),
      ),
    );
  }
}
