import 'package:flutter/material.dart' hide Text;

import '../services/rewards_service.dart';
import '../theme/app_theme.dart';
import '../widgets/app_text.dart';
import '../widgets/journey_map.dart';
import '../widgets/plain_app_bar.dart';
import 'breathing_screen.dart';
import 'race_club_screen.dart';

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

  void _openClub(BuildContext context) => Navigator.of(
    context,
  ).push(MaterialPageRoute<void>(builder: (_) => const RaceClubScreen()));

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.cream,
      appBar: plainAppBar(
        'Milestones',
        actions: [
          // Always in view, even when the page has scrolled to the runner.
          IconButton(
            tooltip: 'Race Club',
            icon: const Icon(
              Icons.emoji_events_rounded,
              color: Color(0xFFE0A100),
            ),
            onPressed: () => _openClub(context),
          ),
        ],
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
              // The Race Club: every member runs on a lane.
              Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.greenDark,
                    foregroundColor: Colors.white,
                    minimumSize: const Size.fromHeight(50),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                    ),
                  ),
                  onPressed: () => _openClub(context),
                  icon: const Icon(
                    Icons.emoji_events_rounded,
                    color: Color(0xFFFFD257),
                  ),
                  label: const Text('Race Club: run with members'),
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
