import 'dart:async';

import 'package:flutter/material.dart' hide Text;

import '../screens/body_details_screen.dart';
import '../screens/body_report_screen.dart';
import '../screens/race_club_screen.dart';
import '../services/rewards_service.dart';
import '../theme/app_theme.dart';
import 'app_text.dart';
import 'journey_map.dart';
import 'plain_app_bar.dart';

/// The Milestones button: opens the Race Club and, from there, the race.
class MilestonesButton extends StatelessWidget {
  const MilestonesButton({super.key});

  /// First the details form (until it has been filled once), then what the
  /// details say, then the Race Club, and from there the race.
  Future<void> _open(BuildContext context) async {
    final navigator = Navigator.of(context, rootNavigator: true);
    if (!await BodyDetailsScreen.filled()) {
      final saved = await navigator.push<bool>(
        MaterialPageRoute(builder: (_) => const BodyDetailsScreen()),
      );
      if (saved != true) return;
    }
    await navigator.push(
      MaterialPageRoute<void>(
        builder: (_) => BodyReportScreen(
          onJourney: () => navigator.push(
            MaterialPageRoute<void>(
              builder: (_) => RaceClubScreen(
                onStart: () => navigator.push(
                  MaterialPageRoute<void>(builder: (_) => const _RacePage()),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => _open(context),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
        decoration: BoxDecoration(
          color: AppColors.greenDark,
          borderRadius: BorderRadius.circular(22),
          boxShadow: AppColors.softShadow,
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.star_rounded, size: 18, color: Color(0xFFFFD257)),
            SizedBox(width: 6),
            Text(
              'Milestones',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The journey map with a race start: 3, 2, 1, GO! and then the runner sets off
/// from the start line to where the member stands.
class _RacePage extends StatefulWidget {
  const _RacePage();

  @override
  State<_RacePage> createState() => _RacePageState();
}

class _RacePageState extends State<_RacePage> {
  static const _calls = ['3', '2', '1', 'GO!'];

  var _call = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    JourneyMap.restart();
    _timer = Timer.periodic(const Duration(milliseconds: 700), (t) {
      setState(() => _call++);
      if (_call >= _calls.length) t.cancel();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final counting = _call < _calls.length;
    return Scaffold(
      appBar: plainAppBar('My journey'),
      body: Stack(
        children: [
          ListenableBuilder(
            listenable: appRewards,
            builder: (context, _) => ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 40),
              children: [
                JourneyMap(
                  progress: appRewards.journeyProgress,
                  todayDone: appRewards.practicedOn(DateTime.now()),
                  // The runner leaves on "GO!".
                  waiting: _call < _calls.length - 1,
                ),
              ],
            ),
          ),
          if (counting)
            Positioned.fill(
              child: IgnorePointer(
                child: Center(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 250),
                    transitionBuilder: (child, a) =>
                        ScaleTransition(scale: a, child: child),
                    child: Container(
                      key: ValueKey(_call),
                      width: 150,
                      height: 150,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: AppColors.greenDark.withValues(alpha: 0.92),
                        shape: BoxShape.circle,
                      ),
                      child: Text(
                        _calls[_call],
                        style: const TextStyle(
                          fontSize: 56,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
