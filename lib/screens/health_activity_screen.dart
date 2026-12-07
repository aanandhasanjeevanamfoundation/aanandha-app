import 'package:flutter/material.dart' hide Text;
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../services/health_routine.dart';
import '../theme/app_theme.dart';
import '../widgets/app_text.dart';
import '../widgets/plain_app_bar.dart';
import '../widgets/walking_routine.dart';

/// Activity: today's walks and exercise, ticked when done.
class HealthActivityScreen extends StatelessWidget {
  const HealthActivityScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.cream,
      appBar: plainAppBar('Activity'),
      body: ListenableBuilder(
        listenable: healthRoutine,
        builder: (context, _) {
          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              const WalkingRoutine(),
              const SizedBox(height: 22),
              const Text(
                'Today\'s activities',
                style: TextStyle(
                  fontFamily: AppFonts.heading,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: AppColors.greenDark,
                ),
              ),
              Text(
                healthRoutine.activityDone
                    ? 'Well done! Today\'s activity is complete.'
                    : '${healthRoutine.moved.length} of '
                          '${HealthRoutine.activities.length} done today',
                style: const TextStyle(color: AppColors.muted),
              ),
              const SizedBox(height: 14),
              for (final a in HealthRoutine.activities)
                _tile(a, healthRoutine.moved.contains(a.id)),
              const SizedBox(height: 16),
              const Text(
                'Stop and rest if you feel pain, dizziness or breathlessness. '
                'Ask your doctor first if you have a health condition.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12.5, color: AppColors.muted),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _tile(HealthActivity activity, bool done) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: done ? AppColors.mint : Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: BorderSide(color: done ? AppColors.green : AppColors.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => healthRoutine.toggleActivity(activity.id),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        activity.time,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: AppColors.green,
                        ),
                      ),
                      Text(
                        activity.title,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: AppColors.greenDark,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        activity.text,
                        style: const TextStyle(
                          fontSize: 13,
                          height: 1.35,
                          color: AppColors.muted,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Icon(
                  done ? LucideIcons.circleCheck : LucideIcons.circle,
                  size: 28,
                  color: done ? AppColors.green : AppColors.muted,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
