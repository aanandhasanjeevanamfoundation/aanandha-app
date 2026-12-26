import 'package:flutter/material.dart' hide Text;

import '../screens/progress_screen.dart';
import '../services/rewards_service.dart';
import '../theme/app_theme.dart';
import 'app_text.dart';

/// The member's gems in a small pill; a tap opens the Wallet.
class WalletButton extends StatelessWidget {
  const WalletButton({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appRewards,
      builder: (context, _) => Material(
        color: AppColors.mint,
        borderRadius: BorderRadius.circular(22),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => const ProgressScreen()),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.account_balance_wallet_outlined,
                  size: 18,
                  color: AppColors.accentDark,
                ),
                const SizedBox(width: 6),
                Text(
                  '${gems(appRewards.coins)} gems',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.accentDark,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
