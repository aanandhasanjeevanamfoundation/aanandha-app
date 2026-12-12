import 'dart:async';

import 'package:flutter/material.dart' hide Text;
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../services/health_routine.dart';
import '../services/meditation_alarm_service.dart';
import '../theme/app_theme.dart';
import '../widgets/app_text.dart';
import '../widgets/health_art.dart';
import '../widgets/health_page.dart';

/// Water: count the glasses drunk today. A big glass fills up with them.
/// A glass can be noted only after a wait since the last one, and each shows
/// the time it was drunk.
class HealthWaterScreen extends StatefulWidget {
  const HealthWaterScreen({super.key});

  @override
  State<HealthWaterScreen> createState() => _HealthWaterScreenState();
}

class _HealthWaterScreenState extends State<HealthWaterScreen> {
  Timer? _tick;

  @override
  void initState() {
    super.initState();
    // Counts the wait down while it is running.
    _tick = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted && healthRoutine.waterWait != null) setState(() {});
    });
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  static String _clock(DateTime t) {
    final h = t.hour % 12 == 0 ? 12 : t.hour % 12;
    final m = t.minute.toString().padLeft(2, '0');
    return '$h:$m ${t.hour < 12 ? 'AM' : 'PM'}';
  }

  static String _left(Duration d) {
    final m = d.inMinutes;
    final s = (d.inSeconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: healthRoutine,
      builder: (context, _) {
        final glasses = healthRoutine.water;
        const goal = HealthRoutine.waterGoal;
        final wait = healthRoutine.waterWait;
        final times = healthRoutine.waterTimes;
        return HealthPage(
          title: 'Water',
          color: HealthTones.water,
          hero: _hero(glasses, goal),
          children: [
            const HealthHeading('Your glasses'),
            for (var row = 0; row < goal; row += 4) ...[
              Row(
                children: [
                  for (var i = row; i < row + 4; i++) ...[
                    if (i > row) const SizedBox(width: 10),
                    Expanded(
                      child: i < goal
                          ? _glass(
                              i + 1,
                              i < glasses,
                              i < times.length && i < glasses
                                  ? _clock(times[i])
                                  : null,
                            )
                          : const SizedBox.shrink(),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 10),
            ],
            const SizedBox(height: 8),
            FilledButton.icon(
              onPressed: glasses >= goal || wait != null
                  ? null
                  : healthRoutine.drinkWater,
              icon: const Icon(LucideIcons.plus),
              label: Text(
                glasses >= goal
                    ? 'Goal complete'
                    : wait != null
                    ? 'Next glass in ${_left(wait)}'
                    : 'I drank a glass',
              ),
            ),
            const SizedBox(height: 4),
            TextButton(
              onPressed: glasses == 0 ? null : healthRoutine.undoWater,
              child: const Text('Remove last glass'),
            ),
            const SizedBox(height: 8),
            ListenableBuilder(
              listenable: appAlarm,
              builder: (context, _) => SwitchListTile(
                value: appAlarm.waterReminder,
                onChanged: (on) async {
                  final ok = await appAlarm.setWaterReminder(on);
                  if (!ok && context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                          'Please allow notifications for this app in the '
                          'phone settings.',
                        ),
                      ),
                    );
                  }
                },
                contentPadding: EdgeInsets.zero,
                activeThumbColor: HealthTones.water,
                title: const Text(
                  'Silent water reminder',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: const Text(
                  'A quiet message every 2 hours, from 7 AM to 9 PM. '
                  'No sound, no vibration.',
                ),
              ),
            ),
            const HealthNote(
              'Sip water between meals. How much you need depends on your '
              'body and health; follow your doctor if you have a condition.',
            ),
          ],
        );
      },
    );
  }

  /// The glass and, under it, how much has been drunk.
  Widget _hero(int glasses, int goal) {
    return Column(
      children: [
        SizedBox(
          width: 150,
          height: 190,
          child: TweenAnimationBuilder<double>(
            tween: Tween(end: (glasses / goal).clamp(0.0, 1.0)),
            duration: const Duration(milliseconds: 600),
            curve: Curves.easeOutCubic,
            builder: (context, level, _) => Looping(
              builder: (context, motion) => CustomPaint(
                painter: GlassPainter(level: level, motion: motion),
              ),
            ),
          ),
        ),
        const SizedBox(height: 14),
        Text(
          '$glasses / $goal',
          style: const TextStyle(
            fontFamily: AppFonts.heading,
            fontSize: 40,
            height: 1.1,
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
        ),
        const Text('glasses today', style: TextStyle(color: Colors.white70)),
        const SizedBox(height: 6),
        Text(
          healthRoutine.waterDone
              ? 'Well done! Today\'s water goal is complete.'
              : 'About ${glasses * 250} ml of ${goal * 250} ml',
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 13.5, color: Colors.white),
        ),
      ],
    );
  }

  /// One of the day's glasses, filled in once it is drunk.
  Widget _glass(int number, bool drunk, String? time) {
    final color = drunk ? Colors.white : AppColors.greenDark;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        color: drunk ? HealthTones.water : AppColors.card,
        // Round at the bottom, like a glass.
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(12),
          bottom: Radius.circular(28),
        ),
        border: Border.all(color: drunk ? HealthTones.water : AppColors.border),
      ),
      child: Column(
        children: [
          Icon(LucideIcons.glassWater, size: 26, color: color),
          const SizedBox(height: 4),
          Text(
            '$number',
            style: TextStyle(fontWeight: FontWeight.w700, color: color),
          ),
          if (time != null)
            Text(time, style: TextStyle(fontSize: 10.5, color: color)),
        ],
      ),
    );
  }
}
