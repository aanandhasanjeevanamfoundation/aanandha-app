import 'package:flutter/material.dart' hide Text;

import '../services/rewards_service.dart';
import '../theme/app_theme.dart';
import '../widgets/app_text.dart';
import '../widgets/journey_map.dart';
import '../widgets/plain_app_bar.dart';
import '../widgets/wallet_button.dart';
import 'breathing_screen.dart';

/// The milestones as a race: a winding road from day 1 to day 365 with a badge
/// at every milestone. The runner starts at the start line and runs to where
/// the member stands, then the page scrolls to that place.
class MilestonesScreen extends StatefulWidget {
  const MilestonesScreen({super.key});

  @override
  State<MilestonesScreen> createState() => _MilestonesScreenState();
}

class _MilestonesScreenState extends State<MilestonesScreen> {
  @override
  void initState() {
    super.initState();
    // A new race every time the page opens: the runner leaves the start line.
    JourneyMap.restart();
  }

  Future<void> _newJourney() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Start a new journey?'),
        content: const Text(
          'Your journey goes back to Day 1. Your gems and streak stay. '
          'This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Start'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    JourneyMap.restart();
    appRewards.startNewJourney();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.cream,
      appBar: plainAppBar(
        'Milestones',
        actions: [const Center(child: WalletButton())],
      ),
      body: ListenableBuilder(
        listenable: appRewards,
        builder: (context, _) {
          final now = DateTime.now();
          final today = DateTime(now.year, now.month, now.day);
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
            children: [
              // Breathing: always open, one session opens the Day 5 stop.
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.greenDark,
                    minimumSize: const Size.fromHeight(50),
                    side: BorderSide(color: AppColors.greenDark, width: 1.5),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                    ),
                  ),
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const BreathingScreen(),
                    ),
                  ),
                  icon: Icon(
                    breathingOpenNow ? Icons.air_rounded : Icons.lock_rounded,
                  ),
                  label: Text(
                    !breathingOpenNow
                        ? 'Breathing opens $breathingSlotText'
                        : appRewards.breathingDone
                        ? 'Breathing: breathe again'
                        : 'Breathing: start a session',
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: TextButton.icon(
                  onPressed: _newJourney,
                  icon: Icon(
                    Icons.restart_alt_rounded,
                    color: AppColors.greenDark,
                  ),
                  label: Text(
                    'Start New Journey',
                    style: TextStyle(color: AppColors.greenDark),
                  ),
                ),
              ),
              JourneyMap(
                progress: appRewards.journeyProgress,
                todayDone: appRewards.practicedOn(today),
              ),
            ],
          );
        },
      ),
    );
  }
}
