import 'package:flutter/material.dart' hide Text;
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../widgets/app_text.dart';
import '../data/mock_data.dart';
import '../services/rewards_service.dart';
import '../theme/app_theme.dart';
import '../widgets/plain_app_bar.dart';
import '../widgets/ui.dart';

class MyProgramsScreen extends StatelessWidget {
  const MyProgramsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appRewards,
      builder: (context, _) {
        // Only the programs the member has paid for (or joined with coins).
        final mine = [
          for (final p in programs)
            if (appRewards.isRegistered(p.title)) p,
        ];
        return _page(context, mine);
      },
    );
  }

  Widget _page(BuildContext context, List<ProgramItem> mine) {
    return Scaffold(
      appBar: plainAppBar('My Programs'),

      body: Column(
        children: [
          // Coins Balance Card
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 8),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [AppColors.tint(const Color(0xFF176B45)), AppColors.tint(const Color(0xFF279968))],
                ),
                borderRadius: BorderRadius.circular(18),
              ),
              child: Row(
                children: [
                  Container(
                    width: 55,
                    height: 55,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.2),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      LucideIcons.coins,
                      color: Colors.white,
                      size: 35,
                    ),
                  ),

                  const SizedBox(width: 15),

                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'My Gems',
                          style: TextStyle(color: Colors.white70, fontSize: 14),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          '${gems(appRewards.coins)} Gems',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 26,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const Text(
                          'Your earned rewards',
                          style: TextStyle(color: Colors.white70, fontSize: 12),
                        ),
                      ],
                    ),
                  ),

                  const Icon(LucideIcons.star, color: Colors.white, size: 35),
                ],
              ),
            ),
          ),

          // How coins are added
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(
                      LucideIcons.flame,
                      color: Color(0xFFFF7043),
                      size: 20,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      appRewards.currentStreak == 1
                          ? '1 day streak'
                          : '${appRewards.currentStreak} day streak',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Attend the class every day to keep it',
                        style: TextStyle(fontSize: 12, color: AppColors.muted),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                const Text(
                  'Earn up to $dailyCoinLimit gems every day',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 4),
                for (final t in rewardTasks)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Row(
                      children: [
                        Icon(
                          appRewards.isDone(t.id)
                              ? LucideIcons.circleCheck
                              : LucideIcons.circle,
                          size: 16,
                          color: AppColors.accent,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            t.label.replaceAll('\n', ' '),
                            style: const TextStyle(fontSize: 13),
                          ),
                        ),
                        Text(
                          '+${gems(t.points)}',
                          style: TextStyle(
                            color: AppColors.accent,
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),

          // Programs Heading
          Padding(
            padding: EdgeInsets.fromLTRB(16, 12, 16, 10),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'My Programs',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                ),
                Icon(LucideIcons.calendarDays, color: AppColors.accent),
              ],
            ),
          ),

          Expanded(
            child: mine.isEmpty
                ? const Center(
                    child: Padding(
                      padding: EdgeInsets.all(32),
                      child: Text(
                        'You have not joined any program yet.\n'
                        'The programs you pay for will show here.',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.all(14),
                    itemCount: mine.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, i) {
                      final p = mine[i];
                      final day = appRewards.programDay(p.title) ?? 1;
                      final total = p.weeks * 7;
                      return SoftCard(
                        child: Row(
                          children: [
                            Container(
                              width: 54,
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              decoration: BoxDecoration(
                                color: AppColors.green,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Column(
                                children: [
                                  const Text(
                                    'Day',
                                    style: TextStyle(
                                      color: Colors.white70,
                                      fontSize: 13,
                                    ),
                                  ),
                                  Text(
                                    '${day.clamp(1, total)}',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 20,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    p.title,
                                    style: TextStyle(
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.text,
                                    ),
                                  ),
                                  Text(
                                    '${p.weeks} weeks  ·  ${p.level}',
                                    style: TextStyle(
                                      fontSize: 15,
                                      color: AppColors.muted,
                                    ),
                                  ),
                                  Text(
                                    appRewards.completedPrograms.contains(
                                          p.title,
                                        )
                                        ? 'Completed'
                                        : 'Registered ✓',
                                    style: TextStyle(
                                      fontSize: 14,
                                      color: AppColors.accent,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
