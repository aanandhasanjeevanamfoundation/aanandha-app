import 'package:flutter/material.dart' hide Text;

import '../widgets/app_text.dart';
import '../widgets/plain_app_bar.dart';

import '../theme/app_theme.dart';

/// Shows a long piece of text such as the privacy policy or the terms.
class LegalScreen extends StatelessWidget {
  const LegalScreen({super.key, required this.title, required this.text});

  final String title;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: plainAppBar(title),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Text(
          text.trim(),
          style: TextStyle(
            height: 1.6,
            fontSize: 15,
            color: AppColors.text,
          ),
        ),
      ),
    );
  }
}
