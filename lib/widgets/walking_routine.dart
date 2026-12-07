import 'dart:async';

import 'package:flutter/material.dart' hide Text;
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../services/health_routine.dart';
import '../services/step_service.dart';
import '../theme/app_theme.dart';
import 'app_text.dart';

/// The walking routine: today's step goal, counted by the phone as the member
/// walks, and the plan of the week.
class WalkingRoutine extends StatefulWidget {
  const WalkingRoutine({super.key});

  @override
  State<WalkingRoutine> createState() => _WalkingRoutineState();
}

class _WalkingRoutineState extends State<WalkingRoutine> {
  static const _days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

  late final Timer _tick;

  @override
  void initState() {
    super.initState();
    stepService.start();
    // "You are walking" goes away a few seconds after the last step.
    _tick = Timer.periodic(const Duration(seconds: 2), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _tick.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([healthRoutine, stepService]),
      builder: (context, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [_today(), const SizedBox(height: 18), _week()],
      ),
    );
  }

  Widget _today() {
    final steps = healthRoutine.steps;
    final goal = healthRoutine.walkGoalSteps;
    final km = steps * HealthRoutine.metresPerStep / 1000;
    final minutes = steps ~/ HealthRoutine.stepsPerMinute;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.greenDark,
        borderRadius: BorderRadius.circular(24),
        boxShadow: AppColors.softShadow,
      ),
      child: Column(
        children: [
          Text(
            'Today\'s walk · $goal steps',
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
          Text(
            'About ${healthRoutine.walkGoalMinutes} minutes of walking',
            style: const TextStyle(fontSize: 12.5, color: Colors.white70),
          ),
          const SizedBox(height: 18),
          SizedBox(
            width: 180,
            height: 180,
            child: Stack(
              fit: StackFit.expand,
              children: [
                CircularProgressIndicator(
                  value: (steps / goal).clamp(0.0, 1.0),
                  strokeWidth: 12,
                  strokeCap: StrokeCap.round,
                  color: AppColors.mint,
                  backgroundColor: Colors.white.withValues(alpha: 0.18),
                ),
                Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      '$steps',
                      style: const TextStyle(
                        fontSize: 40,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                    const Text(
                      'steps',
                      style: TextStyle(fontSize: 13, color: Colors.white70),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Text(
            'About ${km.toStringAsFixed(2)} km · $minutes min',
            style: const TextStyle(fontSize: 13.5, color: Colors.white),
          ),
          const SizedBox(height: 14),
          _status(),
        ],
      ),
    );
  }

  /// Walking or standing still, or what is needed before steps can be counted.
  Widget _status() {
    if (!stepService.available) {
      return const Text(
        'This phone has no step sensor.',
        style: TextStyle(color: Colors.white70),
      );
    }
    if (!stepService.allowed) {
      return Column(
        children: [
          FilledButton.icon(
            onPressed: () => stepService.start(ask: true),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.mint,
              foregroundColor: AppColors.greenDark,
              minimumSize: const Size.fromHeight(52),
              shape: const StadiumBorder(),
            ),
            icon: const Icon(LucideIcons.footprints),
            label: const Text('Allow step counting'),
          ),
          const SizedBox(height: 8),
          const Text(
            'Choose "Allow" for physical activity.',
            style: TextStyle(fontSize: 12.5, color: Colors.white70),
          ),
        ],
      );
    }
    final moving = stepService.movingNow;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
      decoration: BoxDecoration(
        color: moving ? AppColors.mint : Colors.white.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(30),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            moving ? LucideIcons.footprints : LucideIcons.pause,
            size: 18,
            color: moving ? AppColors.greenDark : Colors.white,
          ),
          const SizedBox(width: 8),
          Text(
            healthRoutine.walkDone
                ? 'Goal reached. Well done!'
                : moving
                ? 'You are walking'
                : 'Not moving. Start walking',
            style: TextStyle(
              fontWeight: FontWeight.w700,
              color: moving ? AppColors.greenDark : Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  /// Monday to Sunday of this week: the minutes planned and the days done.
  Widget _week() {
    final now = DateTime.now();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'This week',
          style: TextStyle(
            fontFamily: AppFonts.heading,
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: AppColors.greenDark,
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            for (var i = 0; i < 7; i++)
              Expanded(
                child: _weekDay(
                  i,
                  DateTime(now.year, now.month, now.day - now.weekday + 1 + i),
                  today: i == now.weekday - 1,
                ),
              ),
          ],
        ),
      ],
    );
  }

  Widget _weekDay(int i, DateTime date, {required bool today}) {
    final done = healthRoutine.walkedDays.contains(HealthRoutine.dayKey(date));
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 2),
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(
        color: done ? AppColors.green : Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: today || done ? AppColors.green : AppColors.border,
          width: today ? 2 : 1,
        ),
      ),
      child: Column(
        children: [
          Text(
            _days[i],
            style: TextStyle(
              fontSize: 11,
              color: done ? Colors.white70 : AppColors.muted,
            ),
          ),
          const SizedBox(height: 4),
          done
              ? const Icon(LucideIcons.check, size: 20, color: Colors.white)
              : Text(
                  '${HealthRoutine.walkPlan[i]}',
                  style: const TextStyle(
                    fontSize: 15,
                    height: 1.3,
                    fontWeight: FontWeight.w700,
                    color: AppColors.greenDark,
                  ),
                ),
          Text(
            'min',
            style: TextStyle(
              fontSize: 10,
              color: done ? Colors.white70 : AppColors.muted,
            ),
          ),
        ],
      ),
    );
  }
}
