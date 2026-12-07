import 'package:flutter/material.dart' hide Text;

import '../services/language_service.dart';
import '../widgets/app_text.dart';

import '../data/app_info.dart';
import '../services/link_service.dart';
import '../services/profile_service.dart';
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

  @override
  void dispose() {
    _subject.dispose();
    _message.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (!_formKey.currentState!.validate()) return;
    final body =
        '${_message.text.trim()}\n\n'
        '— ${appProfile.displayName}'
        '${appProfile.phone.isEmpty ? '' : ', +91 ${appProfile.phone}'}';
    final uri = Uri(
      scheme: 'mailto',
      path: supportEmail,
      queryParameters: {'subject': _subject.text.trim(), 'body': body},
    );
    final ok = await LinkService.open(uri.toString());
    if (!mounted || ok) return;
    showSnack(context, 'No email app found. Write to $supportEmail');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Contact Us')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Send us a message. It opens in your email app, addressed to '
                'the foundation.',
              ),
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
                onPressed: _send,
                icon: const Icon(Icons.send),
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
