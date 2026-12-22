import 'package:flutter/material.dart' hide Text;

import '../services/api_service.dart';
import '../services/auth_service.dart';
import '../services/language_service.dart';
import '../widgets/app_text.dart';

import '../data/app_info.dart';
import '../widgets/plain_app_bar.dart';
import '../widgets/ui.dart';

class ContactScreen extends StatefulWidget {
  const ContactScreen({super.key});

  @override
  State<ContactScreen> createState() => _ContactScreenState();
}

class _ContactScreenState extends State<ContactScreen> {
  final _formKey = GlobalKey<FormState>();
  final _subject = TextEditingController();
  final _message = TextEditingController();
  bool _sending = false;

  @override
  void dispose() {
    _subject.dispose();
    _message.dispose();
    super.dispose();
  }

  /// Saves the message on the server, where the foundation sees it in the
  /// admin dashboard.
  Future<void> _send() async {
    if (!_formKey.currentState!.validate() || _sending) return;
    setState(() => _sending = true);
    String? error;
    try {
      await ApiService.postJson('/contact', {
        'subject': _subject.text.trim(),
        'message': _message.text.trim(),
      }, token: appAuth.token);
    } on ApiException catch (e) {
      error = e.message;
    } catch (_) {
      error = 'Could not send. Check your internet and try again.';
    }
    if (!mounted) return;
    setState(() => _sending = false);
    if (error != null) {
      showSnack(context, error);
      return;
    }
    showSnack(context, 'Message sent. We will get back to you soon.');
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: plainAppBar('Contact Us'),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Send us a message. It goes straight to the foundation.'),
              const SizedBox(height: 16),
              TextFormField(
                controller: _subject,
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Required' : null,
                decoration: InputDecoration(labelText: tr('Subject')),
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _message,
                maxLines: 6,
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Required' : null,
                decoration: InputDecoration(
                  labelText: tr('Message'),
                  alignLabelWithHint: true,
                ),
              ),
              const SizedBox(height: 20),
              FilledButton.icon(
                onPressed: _sending ? null : _send,
                icon: _sending
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.send),
                label: const Text('Send'),
              ),
              const SizedBox(height: 12),
              Center(
                child: Text(supportEmail, style: const TextStyle(fontSize: 15)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
