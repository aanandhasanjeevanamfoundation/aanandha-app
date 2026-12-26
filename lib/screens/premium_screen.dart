import 'package:flutter/material.dart' hide Text;

import '../widgets/app_text.dart';

import '../services/rewards_service.dart';
import '../theme/app_theme.dart';
import '../widgets/plain_app_bar.dart';
import '../widgets/ui.dart';
import 'my_programs_screen.dart';
import 'programs_screen.dart';

/// Premium content. A member becomes Premium by paying for a program (the
/// payment is done in the Programs page with Razorpay); from then on the live
/// and recorded sessions are open. The page follows the member status, so it
/// changes by itself as soon as the payment has gone through.
class PremiumScreen extends StatelessWidget {
  const PremiumScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appRewards,
      builder: (context, _) => _page(context),
    );
  }

  Widget _page(BuildContext context) {
    final premium = appRewards.isMember;
    return Scaffold(
      appBar: plainAppBar('Premium Content'),
      body: Column(
        children: [
          NatureArt(
            height: 230,
            radius: 0,
            colors: [
              AppColors.fill(const Color(0xFFF6D9A0)),
              AppColors.tint(const Color(0xFF5E9B6E)),
            ],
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
                        Icon(
                          premium ? Icons.verified_rounded : Icons.lock,
                          color: AppColors.gold,
                          size: 18,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          premium ? 'Premium Member' : 'Premium Only',
                          style: const TextStyle(color: Colors.white),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    premium
                        ? 'You are a Premium Member. Live and recorded '
                              'sessions and class recordings are open for you.'
                        : 'This content is available for Premium Members only. '
                              'Join a program to become a Premium Member and '
                              'open this and more exclusive content.',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.white70, height: 1.5),
                  ),
                  const Spacer(),
                  FilledButton(
                    // Not yet premium: the Programs page, where the payment
                    // is made. Already premium: the member's own programs.
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => premium
                            ? const MyProgramsScreen()
                            : const ProgramsScreen(),
                      ),
                    ),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.gold,
                      foregroundColor: AppColors.accentDark,
                    ),
                    child: Text(
                      premium ? 'My programs' : 'Upgrade to Premium',
                    ),
                  ),
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: Text(
                      premium ? 'Back' : 'Maybe Later',
                      style: const TextStyle(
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
