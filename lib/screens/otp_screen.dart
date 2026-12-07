import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart' hide Text;
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../widgets/app_text.dart';

import '../services/api_service.dart';
import '../services/auth_service.dart';
import '../services/profile_service.dart';
import '../theme/app_theme.dart';
import '../widgets/ui.dart';
import 'enter_app.dart';

class OtpScreen extends StatefulWidget {
  const OtpScreen({
    super.key,
    required this.phone,
    this.onVerified,
    this.devOtp,
  });

  final String phone;

  /// Shown only while the server has no SMS provider (test mode).
  final String? devOtp;

  /// When set, the screen only reports success and closes (used to change
  /// the phone number) instead of entering the app.
  final VoidCallback? onVerified;

  @override
  State<OtpScreen> createState() => _OtpScreenState();
}

class _OtpScreenState extends State<OtpScreen> {
  final _otp = TextEditingController();
  bool _busy = false;
  String? _devOtp;

  /// Firebase OTPs are 6 digits; the backend SMS OTP (and the change-phone
  /// demo flow) use 4.
  int get _len =>
      (widget.onVerified == null && AuthService.useFirebaseOtp) ? 6 : 4;

  @override
  void initState() {
    super.initState();
    _devOtp = widget.devOtp;
  }

  @override
  void dispose() {
    _otp.dispose();
    super.dispose();
  }

  Future<void> _verify() async {
    if (widget.onVerified != null && _otp.text.trim().length != 4) {
      showSnack(context, 'Enter the 4 digit OTP');
      return;
    }
    final done = widget.onVerified;
    if (done == null && _otp.text.trim().length != _len) {
      showSnack(context, 'Enter the $_len digit OTP');
      return;
    }
    if (done != null) {
      // Changing the phone number: the number is not registered yet, so this
      // flow is not checked by the server.
      appProfile.update(phone: widget.phone);
      done();
      return;
    }
    setState(() => _busy = true);
    try {
      final isNew = await appAuth.verifyPhoneOtp(_otp.text.trim());
      if (!mounted) return;
      await enterApp(context, isNew: isNew);
    } on ApiException catch (e) {
      if (mounted) showSnack(context, e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _resend() async {
    if (widget.onVerified != null) {
      showSnack(context, 'OTP resent');
      return;
    }
    try {
      final dev = await appAuth.sendPhoneOtp(widget.phone);
      if (!mounted) return;
      if (dev != null) setState(() => _devOtp = dev);
      showSnack(context, 'OTP resent');
    } on ApiException catch (e) {
      if (mounted) showSnack(context, e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    // Same look as the login page: full photo, with a frosted see-through
    // panel at the bottom that holds the code field.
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
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: Align(
                alignment: Alignment.topLeft,
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: () => Navigator.of(context).pop(),
                  child: Container(
                    width: 46,
                    height: 46,
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      LucideIcons.arrowLeft,
                      size: 22,
                      color: AppColors.greenDark,
                    ),
                  ),
                ),
              ),
            ),
          ),
          Align(
            alignment: Alignment.bottomCenter,
            child: SingleChildScrollView(
              reverse: true,
              child: ClipRRect(
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(34),
                ),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                  child: Container(
                    width: double.infinity,
                    color: Colors.white.withValues(alpha: 0.5),
                    padding: EdgeInsets.fromLTRB(
                      24,
                      24,
                      24,
                      MediaQuery.paddingOf(context).bottom + 20,
                    ),
                    child: _form(),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _form() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Verify your number',
          style: TextStyle(
            color: AppColors.text,
            fontSize: 28,
            fontWeight: FontWeight.w700,
            height: 1.15,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'Enter the code sent to +91 ${widget.phone}',
          style: const TextStyle(color: AppColors.muted),
        ),
        const SizedBox(height: 18),
        TextField(
          controller: _otp,
          keyboardType: TextInputType.number,
          maxLength: _len,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 22, letterSpacing: 10, height: 1.2),
          decoration: const InputDecoration(counterText: ''),
        ),
        const SizedBox(height: 12),
        if (_devOtp != null) ...[
          Text(
            'Test mode: your OTP is $_devOtp (SMS is not connected yet)',
            style: const TextStyle(
              color: AppColors.green,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 12),
        ],
        FilledButton(
          onPressed: _busy ? null : _verify,
          child: Text(_busy ? 'Verifying...' : 'Verify'),
        ),
        const SizedBox(height: 4),
        Center(
          child: TextButton(
            onPressed: _resend,
            child: const Text('Resend OTP'),
          ),
        ),
      ],
    );
  }
}
