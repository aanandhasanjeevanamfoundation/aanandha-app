import 'dart:async';

import 'package:flutter/material.dart' hide Text;
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../data/health_tips.dart';
import '../services/audio_service.dart';
import '../services/health_routine.dart';
import '../services/meditation_alarm_service.dart';
import '../services/rewards_service.dart';
import '../services/step_service.dart';
import '../theme/app_theme.dart';
import '../widgets/design.dart';
import '../widgets/app_text.dart';
import '../widgets/health_art.dart';
import 'health_activity_screen.dart';
import 'health_food_screen.dart';
import 'health_water_screen.dart';
import 'meditation_sound_screen.dart';
import 'milestones_screen.dart';
import '../widgets/wallet_button.dart';

/// The Health tab, "My Daily Health": the daily routine in four parts (water,
/// food, activity, meditation) and how much of it is done today.
class HealthScreen extends StatefulWidget {
  const HealthScreen({super.key});

  @override
  State<HealthScreen> createState() => _HealthScreenState();
}

/// One part of the routine as the page shows it.
class _Part {
  const _Part({
    required this.icon,
    required this.title,
    required this.status,
    required this.progress,
    required this.done,
    required this.page,
    required this.color,
    required this.tint,
    required this.light,
  });

  final IconData icon;
  final String title, status;
  final double progress;
  final bool done;
  final Widget page;

  /// The part's own colour: [color] on its card, [tint] behind it and
  /// [light] on the dark green wheel.
  final Color color, tint, light;
}

class _HealthScreenState extends State<HealthScreen>
    with WidgetsBindingObserver {
  static const _months = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];

  Timer? _dayTimer;

  @override
  void initState() {
    super.initState();
    // The "Remind me" meal button was removed. If it was on before, switch it
    // off so no meal reminder keeps ringing with no way to turn it off.
    if (appAlarm.mealReminder) appAlarm.setMealReminder(false);
    WidgetsBinding.instance.addObserver(this);
    // The routine starts again when the date changes.
    _dayTimer = Timer.periodic(const Duration(seconds: 30), (_) => _refresh());
    healthRoutine.load();
    // Counts steps from the moment the app opens, once it is allowed.
    stepService.start();
  }

  @override
  void dispose() {
    _dayTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _refresh();
  }

  void _refresh() {
    healthRoutine.load();
    stepService.start();
    if (mounted) setState(() {});
  }

  void _open(Widget page) => Navigator.of(
    context,
    rootNavigator: true,
  ).push(MaterialPageRoute<void>(builder: (_) => page));

  /// Water, food, activity and meditation, clockwise round the wheel.
  List<_Part> _parts() {
    final meditated = appRewards.isDone('meditate');
    final water = healthRoutine.water;
    final meals = healthRoutine.meals.length;
    final moved = healthRoutine.moved.length;
    return [
      _Part(
        icon: LucideIcons.glassWater,
        title: 'Water',
        status: '$water of ${HealthRoutine.waterGoal} glasses',
        progress: (water / HealthRoutine.waterGoal).clamp(0.0, 1.0),
        done: healthRoutine.waterDone,
        page: const HealthWaterScreen(),
        color: HealthTheme.part(0).color,
        tint: HealthTheme.part(0).tint,
        light: HealthTheme.part(0).light,
      ),
      _Part(
        icon: LucideIcons.utensils,
        title: 'Food',
        status: '$meals of ${HealthRoutine.mealCount} meals',
        progress: (meals / HealthRoutine.mealCount).clamp(0.0, 1.0),
        done: healthRoutine.mealsDone,
        page: const HealthFoodScreen(),
        color: HealthTheme.part(1).color,
        tint: HealthTheme.part(1).tint,
        light: HealthTheme.part(1).light,
      ),
      _Part(
        icon: LucideIcons.footprints,
        title: 'Activity',
        status: '$moved of ${HealthRoutine.activities.length} activities',
        progress: (moved / HealthRoutine.activities.length).clamp(0.0, 1.0),
        done: healthRoutine.activityDone,
        page: const HealthActivityScreen(),
        color: HealthTheme.part(2).color,
        tint: HealthTheme.part(2).tint,
        light: HealthTheme.part(2).light,
      ),
      _Part(
        icon: LucideIcons.brain,
        title: 'Meditation',
        status: meditated ? 'Done today' : 'Not yet today',
        progress: meditated ? 1 : 0,
        done: meditated,
        page: const MeditationSoundScreen(),
        color: HealthTheme.part(3).color,
        tint: HealthTheme.part(3).tint,
        light: HealthTheme.part(3).light,
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppColors.overlay,
      child: Scaffold(
        backgroundColor: AppColors.cream,
        body: ListenableBuilder(
          listenable: Listenable.merge([healthRoutine, appRewards]),
          builder: (context, _) {
            // On a wide screen (laptop) keep the content phone width, centred.
            final side =
                16 +
                ((MediaQuery.sizeOf(context).width - 520).clamp(0.0, 4000.0) /
                    2);
            final top = MediaQuery.paddingOf(context).top;
            final parts = _parts();
            return ListView(
              padding: EdgeInsets.fromLTRB(side, top + 14, side, navBarClearance(context)),
              children: [
                _header(),
                const SizedBox(height: 18),
                _ringCard(parts),
                const SizedBox(height: 22),
                _routine(parts),
              ],
            );
          },
        ),
      ),
    );
  }

  /// The page title with today's date, on the cream page.
  Widget _header() {
    final now = DateTime.now();
    final title = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '${weeklyMenu[now.weekday - 1].day}, ${now.day} '
                  '${_months[now.month - 1]}'
              .toUpperCase(),
          style: TextStyle(
            fontSize: 11,
            letterSpacing: 1.4,
            fontWeight: FontWeight.w700,
            color: AppColors.accentDark,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          'My Daily Health',
          style: TextStyle(
            fontFamily: AppFonts.heading,
            fontSize: 26,
            color: AppColors.accentDark,
          ),
        ),
      ],
    );
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: title),
        const SizedBox(width: 10),
        // Milestones button, top right, with the wallet under it.
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Material(
          color: AppColors.greenDark,
          borderRadius: BorderRadius.circular(22),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => _open(const MilestonesScreen()),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.star_rounded,
                    size: 18,
                    color: Color(0xFFFFD257),
                  ),
                  const SizedBox(width: 6),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Milestones',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                      // Total finished days, and today's activities.
                      Text(
                        'Total ${appRewards.journeyProgress} days  |  Today '
                        '${rewardTasks.where((t) => appRewards.isDone(t.id)).length}'
                        '/${rewardTasks.length}',
                        style: const TextStyle(
                          fontSize: 10.5,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
            const SizedBox(height: 8),
            const WalletButton(),
          ],
        ),
      ],
    );
  }

  /// One big ring: four coloured arcs, one for each part, and the whole
  /// day's progress in the middle.
  Widget _ringCard(List<_Part> parts) {
    final done = parts.where((p) => p.done).length;
    final overall =
        parts.fold<double>(0, (sum, p) => sum + p.progress) / parts.length;
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(32),
        boxShadow: AppColors.softShadow,
      ),
      child: Column(
        children: [
          LayoutBuilder(
            builder: (context, box) {
              final size = (box.maxWidth * 0.7).clamp(170.0, 250.0);
              return SizedBox(
                width: size,
                height: size,
                child: TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: 1),
                  duration: const Duration(milliseconds: 900),
                  curve: Curves.easeOutCubic,
                  builder: (context, grow, child) => CustomPaint(
                    painter: HealthWheelPainter(
                      [for (final p in parts) p.progress * grow],
                      [for (final p in parts) p.light],
                    ),
                    child: child,
                  ),
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '${(overall * 100).round()}%',
                          style: TextStyle(
                            fontSize: 48,
                            height: 1.1,
                            fontWeight: FontWeight.w700,
                            color: AppColors.accentDark,
                          ),
                        ),
                        Text(
                          'of today',
                          style: TextStyle(
                            fontSize: 13,
                            color: AppColors.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
            decoration: BoxDecoration(
              color: AppColors.mint,
              borderRadius: BorderRadius.circular(30),
            ),
            child: Text(
              done == parts.length
                  ? 'All done. Well done!'
                  : '$done of ${parts.length} parts completed',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.accentDark,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Everything under the ring: the four tiles, the tip and the note.
  Widget _routine(List<_Part> parts) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Today\'s routine',
          style: TextStyle(
            fontFamily: AppFonts.heading,
            fontSize: 19,
            fontWeight: FontWeight.w700,
            color: AppColors.accentDark,
          ),
        ),
        Text(
          'Tap a tile to update it',
          style: TextStyle(fontSize: 13.5, color: AppColors.muted),
        ),
        const SizedBox(height: 12),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: _tile(parts[0])),
              const SizedBox(width: 12),
              Expanded(child: _tile(parts[1])),
            ],
          ),
        ),
        const SizedBox(height: 12),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: _tile(parts[2])),
              const SizedBox(width: 12),
              Expanded(child: _tile(parts[3])),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _music(),
        const SizedBox(height: 20),
        _tip(),
        const SizedBox(height: 18),
        Text(
          'These are general wellbeing tips, not medical advice. '
          'Please consult a doctor for any health condition.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 12.5, color: AppColors.muted),
        ),
      ],
    );
  }

  /// Plays or pauses a calm sound. The sounds are streamed, so they need the
  /// internet.
  Future<void> _playMusic(SoundTrack track) async {
    try {
      await appAudio.toggle(track);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('The music could not play. Check your internet.'),
        ),
      );
    }
  }

  /// Relax music for the day: tap a calm sound to play it, tap again to pause.
  Widget _music() {
    return ListenableBuilder(
      listenable: appAudio,
      builder: (context, _) {
        final now = appAudio.playing ? appAudio.current : null;
        return Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.mint,
            borderRadius: BorderRadius.circular(26),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 21,
                    backgroundColor: AppColors.card,
                    child: Icon(
                      LucideIcons.music,
                      size: 22,
                      color: AppColors.accentDark,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Relax music',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: AppColors.accentDark,
                          ),
                        ),
                        Text(
                          now != null
                              ? 'Playing: ${now.title}'
                              : 'Calm sounds for a healthy mind',
                          style: TextStyle(
                            fontSize: 13,
                            color: AppColors.text,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (now != null)
                    IconButton(
                      onPressed: appAudio.pause,
                      icon: Icon(
                        LucideIcons.pause,
                        color: AppColors.accentDark,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  for (var i = 0; i < soundTracks.length; i++) ...[
                    if (i > 0) const SizedBox(width: 8),
                    Expanded(child: _musicChip(soundTracks[i])),
                  ],
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _musicChip(SoundTrack track) {
    final on = appAudio.playing && appAudio.isCurrent(track);
    return Material(
      color: on ? AppColors.greenDark : AppColors.card,
      borderRadius: BorderRadius.circular(18),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _playMusic(track),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 12),
          child: Column(
            children: [
              Icon(
                on ? LucideIcons.pause : LucideIcons.play,
                size: 20,
                color: on ? Colors.white : AppColors.accentDark,
              ),
              const SizedBox(height: 4),
              Text(
                track.title,
                textAlign: TextAlign.center,
                maxLines: 2,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: on ? Colors.white : AppColors.accentDark,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// A small tile of the routine: icon, name, status and a thin progress bar.
  Widget _tile(_Part part) {
    return Material(
      color: part.tint,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(26),
        side: BorderSide(
          color: part.done ? part.color : Colors.transparent,
          width: 2,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _open(part.page),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 21,
                    backgroundColor: AppColors.card,
                    child: Icon(part.icon, size: 22, color: part.color),
                  ),
                  const Spacer(),
                  Icon(
                    part.done
                        ? LucideIcons.circleCheck
                        : LucideIcons.arrowUpRight,
                    size: 22,
                    color: part.color,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                part.title,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: part.color,
                ),
              ),
              Text(
                part.status,
                style: TextStyle(fontSize: 13, color: AppColors.text),
              ),
              const Spacer(),
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: part.progress,
                  minHeight: 7,
                  color: part.light,
                  backgroundColor: AppColors.card,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// One health tip, a different one every day.
  Widget _tip() {
    final tip = tipOfTheDay();
    return Container(
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(28),
        boxShadow: AppColors.softShadow,
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          // A large faded icon in the corner.
          Positioned(
            right: -14,
            bottom: -18,
            child: Icon(
              tip.icon,
              size: 110,
              color: AppColors.accent.withValues(alpha: 0.08),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: SizedBox(
              width: double.infinity,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Today\'s health tip',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.accentLight,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    tip.title,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: AppColors.accentDark,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    tip.text,
                    style: TextStyle(
                      fontSize: 14,
                      height: 1.4,
                      color: AppColors.muted,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
