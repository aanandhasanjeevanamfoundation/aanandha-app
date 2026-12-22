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
        children: [_today(), const SizedBox(height: 18), _daily()],
      ),
    );
  }

  /// The member sets the daily step goal.
  Future<void> _setGoal() async {
    var value = healthRoutine.walkGoalSteps.clamp(1000, 30000).toDouble();
    value = (value / 500).round() * 500.0;
    final chosen = await showDialog<int>(
      context: context,
      builder: (dialog) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('Set your daily goal'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '${value.round()} steps',
                style: const TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                'About ${(value * HealthRoutine.metresPerStep / 1000).toStringAsFixed(1)} km',
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                alignment: WrapAlignment.center,
                children: [
                  for (final n in const [2000, 3000, 5000, 10000])
                    ChoiceChip(
                      label: Text('$n'),
                      selected: value.round() == n,
                      onSelected: (_) => setState(() => value = n.toDouble()),
                    ),
                ],
              ),
              Slider(
                value: value,
                min: 1000,
                max: 30000,
                divisions: 58,
                onChanged: (v) => setState(() => value = v),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialog).pop(),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.of(dialog).pop(value.round()),
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
    if (chosen != null) await healthRoutine.setWalkGoal(chosen);
  }

  Widget _today() {
    final steps = healthRoutine.steps;
    final goal = healthRoutine.walkGoalSteps;
    final km = steps * HealthRoutine.metresPerStep / 1000;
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
          GestureDetector(
            onTap: _setGoal,
            behavior: HitTestBehavior.opaque,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Today\'s goal · $goal steps',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(width: 8),
                const Icon(LucideIcons.pencil, size: 16, color: Colors.white70),
              ],
            ),
          ),
          Text(
            'About ${(goal * HealthRoutine.metresPerStep / 1000).toStringAsFixed(1)} km · tap to set your own goal',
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
            '${km.toStringAsFixed(2)} km',
            style: const TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
          const Text(
            'walked today',
            style: TextStyle(fontSize: 12.5, color: Colors.white70),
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
              foregroundColor: AppColors.accentDark,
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
    final on = stepService.tracking;
    final moving = on && stepService.movingNow;
    final km = stepService.sessionSteps * HealthRoutine.metresPerStep / 1000;
    return Column(
      children: [
        if (on) ...[
          Text(
            '${stepService.sessionSteps} steps · ${km.toStringAsFixed(2)} km this walk',
            style: const TextStyle(fontSize: 13.5, color: Colors.white),
          ),
          const SizedBox(height: 4),
          Text(
            moving ? 'You are walking' : 'Counting. Start walking',
            style: const TextStyle(fontSize: 12.5, color: Colors.white70),
          ),
          const SizedBox(height: 12),
        ],
        FilledButton.icon(
          onPressed: () => stepService.setTracking(!on),
          style: FilledButton.styleFrom(
            backgroundColor: on ? Colors.white : AppColors.mint,
            foregroundColor: AppColors.accentDark,
            minimumSize: const Size.fromHeight(52),
            shape: const StadiumBorder(),
          ),
          icon: Icon(on ? LucideIcons.square : LucideIcons.play),
          label: Text(on ? 'Stop' : 'Start walking'),
        ),
        if (healthRoutine.walkDone) ...[
          const SizedBox(height: 8),
          const Text(
            'Goal reached. Well done!',
            style: TextStyle(fontSize: 12.5, color: Colors.white70),
          ),
        ],
      ],
    );
  }

  /// Steps of each of the last 7 days, today first. A new day starts at 0.
  Widget _daily() {
    final now = DateTime.now();
    final goal = healthRoutine.walkGoalSteps;
    const names = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    final rows = <Widget>[];
    for (var i = 0; i < 7; i++) {
      final d = DateTime(now.year, now.month, now.day - i);
      final steps = i == 0
          ? healthRoutine.steps
          : healthRoutine.stepHistory[HealthRoutine.dayKey(d)] ?? 0;
      final km = steps * HealthRoutine.metresPerStep / 1000;
      rows.add(
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(
            children: [
              SizedBox(
                width: 62,
                child: Text(
                  i == 0 ? 'Today' : '${names[d.weekday - 1]} ${d.day}',
                  style: TextStyle(
                    fontWeight: i == 0 ? FontWeight.w700 : FontWeight.w500,
                    color: AppColors.accentDark,
                  ),
                ),
              ),
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: (steps / goal).clamp(0.0, 1.0),
                    minHeight: 10,
                    color: steps >= goal ? AppColors.green : AppColors.accent,
                    backgroundColor: AppColors.border,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              SizedBox(
                width: 98,
                child: Text(
                  '$steps · ${km.toStringAsFixed(1)} km',
                  textAlign: TextAlign.right,
                  style: TextStyle(fontSize: 12.5, color: AppColors.muted),
                ),
              ),
            ],
          ),
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Daily steps',
          style: TextStyle(
            fontFamily: AppFonts.heading,
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: AppColors.accentDark,
          ),
        ),
        const SizedBox(height: 6),
        ...rows,
      ],
    );
  }
}
