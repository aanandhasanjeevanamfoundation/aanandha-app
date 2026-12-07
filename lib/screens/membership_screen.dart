import 'package:flutter/material.dart' hide Text;
import 'package:flutter/services.dart';

import '../widgets/app_text.dart';

import '../services/profile_service.dart';
import '../theme/app_theme.dart';
import '../widgets/ui.dart';
import '../services/rewards_service.dart';
import 'premium_screen.dart';
import 'programs_screen.dart';

class MembershipScreen extends StatelessWidget {
  const MembershipScreen({super.key});

  static const _months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec', //
  ];

  static String _date(DateTime d) =>
      '${d.day} ${_months[d.month - 1]} ${d.year}';

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appRewards,
      builder: (context, _) => _page(context),
    );
  }

  Widget _page(BuildContext context) {
    final member = appRewards.isMember;
    final since = appRewards.memberSince;
    final rows = [
      ('Plan', 'Program Member'),
      ('Status', 'Active'),
      if (since != null) ('Member since', _date(since)),
      ('Programs joined', '${appRewards.registered.length}'),
    ];
    return Scaffold(
      // No green bar: the page colour with a dark green title.
      appBar: AppBar(
        backgroundColor: AppColors.cream,
        foregroundColor: AppColors.greenDark,
        systemOverlayStyle: SystemUiOverlayStyle.dark,
        centerTitle: false,
        shape: const RoundedRectangleBorder(),
        title: const Text(
          'Membership',
          style: TextStyle(
            fontFamily: AppFonts.heading,
            fontSize: 24,
            fontWeight: FontWeight.w700,
            color: AppColors.greenDark,
          ),
        ),
      ),
      body: !member
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.card_membership,
                      size: 56,
                      color: AppColors.muted,
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'You are not a member yet.\nJoin a program to become a member.',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const ProgramsScreen(),
                        ),
                      ),
                      child: const Text('Browse programs'),
                    ),
                  ],
                ),
              ),
            )
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(18),
                    // One flat dark green, no gradient.
                    color: AppColors.greenDark,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(Icons.workspace_premium, color: AppColors.gold),
                          SizedBox(width: 8),
                          Text(
                            'Active Member',
                            style: TextStyle(color: Colors.white70),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      ListenableBuilder(
                        listenable: appProfile,
                        builder: (context, _) => Text(
                          appProfile.displayName,
                          style: const TextStyle(
                            fontFamily: AppFonts.heading,
                            color: Colors.white,
                            fontSize: 22,
                          ),
                        ),
                      ),
                      const Text(
                        'Aanandha Sanjeevanam Foundation',
                        style: TextStyle(color: Colors.white70, fontSize: 15),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                SoftCard(
                  padding: EdgeInsets.zero,
                  child: Column(
                    children: [
                      for (final (label, value) in rows)
                        ListTile(
                          dense: true,
                          title: Text(
                            label,
                            style: const TextStyle(color: AppColors.muted),
                          ),
                          trailing: Text(
                            value,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const PremiumScreen()),
                  ),
                  child: const Text('Upgrade to Premium'),
                ),
              ],
            ),
    );
  }
}
