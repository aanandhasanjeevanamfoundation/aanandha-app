import 'package:flutter/material.dart' hide Text;

import '../services/language_service.dart';
import '../widgets/app_text.dart';

import '../services/profile_service.dart';
import '../widgets/ui.dart';
import 'otp_screen.dart';

class ChangePhoneScreen extends StatefulWidget {
  const ChangePhoneScreen({super.key});

  @override
  State<ChangePhoneScreen> createState() => _ChangePhoneScreenState();
}

class _ChangePhoneScreenState extends State<ChangePhoneScreen> {
  final _phone = TextEditingController();

  @override
  void dispose() {
    _phone.dispose();
    super.dispose();
  }

  void _next() {
    final number = _phone.text.trim();
    if (!RegExp(r'^\d{10}$').hasMatch(number)) {
      showSnack(context, 'Enter a valid 10 digit mobile number');
      return;
    }
    if (number == appProfile.phone) {
      showSnack(context, 'This is already your number');
      return;
    }
    final navigator = Navigator.of(context);
    navigator.push(
      MaterialPageRoute(
        builder: (_) => OtpScreen(
          phone: number,
          onVerified: () {
            navigator
              ..pop()
              ..pop();
            showSnack(context, 'Phone number updated');
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Phone Number')),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              appProfile.phone.isEmpty
                  ? 'Add your mobile number.'
                  : 'Current number: +91 ${appProfile.phone}',
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _phone,
              keyboardType: TextInputType.phone,
              maxLength: 10,
              decoration: InputDecoration(
                labelText: tr('New Mobile Number'),
                prefixIcon: Icon(Icons.phone_android),
                counterText: '',
              ),
            ),
            const SizedBox(height: 16),
            FilledButton(onPressed: _next, child: const Text('Send OTP')),
          ],
        ),
      ),
    );
  }
}
