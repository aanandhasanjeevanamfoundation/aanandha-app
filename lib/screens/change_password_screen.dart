import 'package:flutter/material.dart' hide Text;

import '../services/language_service.dart';
import '../widgets/app_text.dart';

import '../services/profile_service.dart';
import '../theme/app_theme.dart';
import '../widgets/plain_app_bar.dart';
import '../widgets/ui.dart';

class ChangePasswordScreen extends StatefulWidget {
  const ChangePasswordScreen({super.key});

  @override
  State<ChangePasswordScreen> createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends State<ChangePasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _current = TextEditingController();
  final _new = TextEditingController();
  final _confirm = TextEditingController();
  bool _hide = true;

  // Members who logged in with OTP only have no password yet.
  late final bool _hasPassword = appProfile.hasPassword;

  @override
  void dispose() {
    _current.dispose();
    _new.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    await appProfile.setPassword(_new.text);
    if (!mounted) return;
    showSnack(context, _hasPassword ? 'Password changed' : 'Password set');
    Navigator.of(context).pop();
  }

  InputDecoration _decoration(String label) => InputDecoration(
    labelText: tr(label),
    suffixIcon: IconButton(
      icon: Icon(_hide ? Icons.visibility_off : Icons.visibility),
      onPressed: () => setState(() => _hide = !_hide),
    ),
  );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.cream,
      // No green bar: the page colour with a dark green title.
      appBar: plainAppBar(_hasPassword ? 'Change Password' : 'Set Password'),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              if (_hasPassword) ...[
                TextFormField(
                  controller: _current,
                  obscureText: _hide,
                  decoration: _decoration('Current Password'),
                  validator: (v) => appProfile.verifyPassword(v ?? '')
                      ? null
                      : 'Current password is incorrect',
                ),
                const SizedBox(height: 14),
              ],
              TextFormField(
                controller: _new,
                obscureText: _hide,
                decoration: _decoration('New Password'),
                validator: (v) =>
                    (v == null || v.length < 6) ? 'Minimum 6 characters' : null,
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _confirm,
                obscureText: _hide,
                decoration: _decoration('Confirm New Password'),
                validator: (v) =>
                    v == _new.text ? null : 'Passwords do not match',
              ),
              const SizedBox(height: 24),
              FilledButton(
                onPressed: _save,
                child: const Text('Save Password'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
