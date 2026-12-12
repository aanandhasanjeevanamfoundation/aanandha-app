import 'package:flutter/material.dart' hide Text;

import '../widgets/app_text.dart';

import '../theme/app_theme.dart';
import '../widgets/plain_app_bar.dart';
import '../widgets/ui.dart';

class PremiumScreen extends StatelessWidget {
  const PremiumScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: plainAppBar('Premium Content'),
      body: Column(
        children: [
          NatureArt(
            height: 230,
            radius: 0,
            colors: [AppColors.fill(const Color(0xFFF6D9A0)), AppColors.tint(const Color(0xFF5E9B6E))],
          ),
          Expanded(
            child: Container(
              width: double.infinity,
              color: AppColors.greenDark,
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  const Text(
                    'The Power of Positive Energy',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white,
                      fontFamily: AppFonts.heading,
                      fontSize: 20,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(30),
                      border: Border.all(color: AppColors.gold),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.lock, color: AppColors.gold, size: 18),
                        SizedBox(width: 8),
                        Text(
                          'Premium Only',
                          style: TextStyle(color: Colors.white),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'This content is available for Premium Members only. '
                    'Upgrade now to access this and more exclusive content.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.white70, height: 1.5),
                  ),
                  const Spacer(),
                  FilledButton(
                    onPressed: () => showSnack(context, 'Upgrade coming soon'),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.gold,
                      foregroundColor: AppColors.accentDark,
                    ),
                    child: const Text('Upgrade to Premium'),
                  ),
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text(
                      'Maybe Later',
                      style: TextStyle(
                        color: Colors.white,
                        decoration: TextDecoration.underline,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
