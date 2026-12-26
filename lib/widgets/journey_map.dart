import 'dart:math' as math;

import 'package:flutter/material.dart' hide Text;

import '../screens/all_shorts_screen.dart';
import '../screens/articles_screen.dart';
import '../screens/breathing_screen.dart';
import '../screens/free_sessions_screen.dart';
import '../screens/live_sessions_screen.dart';
import '../screens/meditation_sound_screen.dart';
import '../services/rewards_service.dart';
import '../services/youtube_shorts_service.dart';
import '../theme/app_theme.dart';
import 'app_text.dart';

/// One stop on the 365-day wellness road.
class JourneyStop {
  const JourneyStop(this.day, this.title, this.about, this.icon, this.color);
  final int day;
  final String title, about;
  final IconData icon;
  final Color color;
}

/// The whole year, from the first step to day 365.
const journeyDays = 365;

final journeyStops = [
  JourneyStop(
    1,
    'Start your journey',
    'Every long road begins with one step. You are on your way.',
    Icons.flag_rounded,
    AppColors.tint(const Color(0xFF3FA55B)),
  ),
  JourneyStop(
    5,
    'Breathing milestone',
    'Five days of practice. Your breath is becoming calm and steady.',
    Icons.air_rounded,
    Color(0xFF3F8FC4),
  ),
  JourneyStop(
    10,
    'Meditation milestone',
    'Ten days of practice. Your mind is learning to be still.',
    Icons.self_improvement_rounded,
    Color(0xFF5B72C9),
  ),
  JourneyStop(
    15,
    'Yoga milestone',
    'Fifteen days of practice. Body and mind are moving as one.',
    Icons.spa_rounded,
    Color(0xFF8A5BB0),
  ),
  JourneyStop(
    21,
    'Wellness challenge',
    'Twenty-one days: a new habit is born. Keep the flame alive.',
    Icons.local_fire_department_rounded,
    Color(0xFFE08A2E),
  ),
  JourneyStop(
    30,
    'Monthly achievement',
    'Thirty days complete. A whole month of practice. Well done!',
    Icons.emoji_events_rounded,
    Color(0xFFD9A81E),
  ),
  JourneyStop(
    45,
    'Steady habit',
    'Forty-five days: the habit is taking root in your life.',
    Icons.trending_up_rounded,
    AppColors.tint(const Color(0xFF2A9D8F)),
  ),
  JourneyStop(
    60,
    'Two months strong',
    'Sixty days of showing up. Your calm is becoming natural.',
    Icons.favorite_rounded,
    Color(0xFFD1507A),
  ),
  JourneyStop(
    90,
    'One quarter of the year',
    'Ninety days complete. A full season of practice.',
    Icons.landscape_rounded,
    AppColors.tint(const Color(0xFF4F8F6B)),
  ),
  JourneyStop(
    108,
    'Sacred 108',
    'One hundred and eight days, a sacred number. Deep dedication.',
    Icons.auto_awesome_rounded,
    Color(0xFF8A5BB0),
  ),
  JourneyStop(
    150,
    'Deep practice',
    'One hundred and fifty days. Your practice runs deep now.',
    Icons.water_drop_rounded,
    Color(0xFF3F8FC4),
  ),
  JourneyStop(
    180,
    'Half a year',
    'Half a year of daily practice. Look how far you have come.',
    Icons.timelapse_rounded,
    Color(0xFF5B72C9),
  ),
  JourneyStop(
    240,
    'Inner strength',
    'Two hundred and forty days. Nothing can shake your calm.',
    Icons.fitness_center_rounded,
    Color(0xFFE08A2E),
  ),
  JourneyStop(
    300,
    'Almost there',
    'Three hundred days. The finish line of the year is in sight.',
    Icons.rocket_launch_rounded,
    Color(0xFFD1507A),
  ),
  JourneyStop(
    365,
    'A full year',
    'Three hundred and sixty-five days. You practised for a whole year!',
    Icons.workspace_premium_rounded,
    Color(0xFFD9A81E),
  ),
];

/// The Wellness Adventure Map: a winding stone path from day 1 to day 365
/// with a badge at each milestone. A day is done when the daily practice was
/// completed; the next destination unlocks as [progress] (days) grows.
class JourneyMap extends StatelessWidget {
  const JourneyMap({
    super.key,
    required this.progress,
    required this.todayDone,
    this.waiting = false,
  });

  /// The runner waits at the start line while this is true (race countdown).
  final bool waiting;

  /// Days of daily practice completed so far.
  final int progress;

  /// Whether today's practice is already done.
  final bool todayDone;

  /// Stones between two badges, and the height of one stretch of road.
  static const _gap = 4;
  static const _segment = 150.0;

  bool _open(JourneyStop s) => s.day == 1 || progress >= s.day;

  JourneyStop? get _next {
    for (final s in journeyStops) {
      if (!_open(s)) return s;
    }
    return null;
  }

  static double get mapHeight => (journeyStops.length - 1) * _segment + 170;

  static int get _points => (journeyStops.length - 1) * (_gap + 1) + 1;

  /// Marks the badge of the next milestone, so "Next milestone" can scroll to it.
  static final _nextKey = GlobalKey();

  /// Scrolls to the next destination and shows what it needs.
  void _goNext(BuildContext context, JourneyStop next) {
    final ctx = _nextKey.currentContext;
    if (ctx != null) {
      Scrollable.ensureVisible(
        ctx,
        alignment: 0.4,
        duration: const Duration(milliseconds: 700),
        curve: Curves.easeInOutCubic,
      );
    }
    Future<void>.delayed(const Duration(milliseconds: 750), () {
      if (context.mounted) _show(context, next, false);
    });
  }

  /// Where the avatar was last shown, so it walks only the new steps.
  static double _seenK = 0;

  /// Puts the runner back on the start line, for a new race.
  static void restart() => _seenK = 0;

  /// Tells the avatar to walk its last stretch again ("My place").
  static final replay = ValueNotifier<int>(0);

  /// Marks where the member stands, so "Track me" can scroll to it.
  static final _markerKey = GlobalKey();

  /// Scrolls the page to the member's place on the road.
  static void trackMe() {
    final ctx = _markerKey.currentContext;
    if (ctx == null) return;
    Scrollable.ensureVisible(
      ctx,
      alignment: 0.45,
      duration: const Duration(milliseconds: 700),
      curve: Curves.easeInOutCubic,
    );
  }

  /// Where the member stands on the road, between two stones (float index).
  double get _markerPoint {
    final p = progress.clamp(0, journeyDays);
    for (var i = 0; i < journeyStops.length - 1; i++) {
      final a = journeyStops[i].day, b = journeyStops[i + 1].day;
      if (p <= b) {
        final f = p <= a ? 0.0 : (p - a) / (b - a);
        return (i + f) * (_gap + 1);
      }
    }
    return (_points - 1).toDouble();
  }

  /// Centre of the road at the float point [k].
  static Offset pointPosF(double k, double w) {
    final seg = k / (_gap + 1);
    return Offset(
      w / 2 - w * 0.30 * math.cos(seg * math.pi),
      70 + seg * _segment,
    );
  }

  /// The last milestone the member has reached: it decides how the avatar
  /// looks and what its label says.
  int get _stage {
    var s = 0;
    for (var i = 0; i < journeyStops.length; i++) {
      if (_open(journeyStops[i])) s = i;
    }
    return s;
  }

  /// The character that shows "You are here" on the road.
  Widget _marker(double w) {
    return _WalkingAvatar(
      width: w,
      to: waiting ? 0 : _markerPoint,
      stage: _stage,
      color: journeyStops[_stage].color,
      label: progress == 0 ? 'Start here' : 'You are here  |  Day $progress',
    );
  }

  /// Centre of the [k]th point of the road (0 is the first badge).
  static Offset pointPos(int k, double w) {
    final seg = k / (_gap + 1);
    final x = w / 2 - w * 0.30 * math.cos(seg * math.pi);
    final y = 70 + seg * _segment;
    return Offset(x, y);
  }

  /// The day a stone stands for: it grows evenly between two badges.
  static double dayAt(int k) {
    final i = k ~/ (_gap + 1);
    if (i >= journeyStops.length - 1) return journeyDays.toDouble();
    final f = (k % (_gap + 1)) / (_gap + 1);
    final a = journeyStops[i].day, b = journeyStops[i + 1].day;
    return a + (b - a) * f;
  }

  @override
  Widget build(BuildContext context) {
    final done = progress.clamp(0, journeyDays);
    final next = _next;
    final theme = journeyStops[_stage].color;
    Color tint(double t) => Color.lerp(Colors.white, theme, t)!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _header(context, done, next, theme),
        const SizedBox(height: 14),
        AnimatedContainer(
          duration: const Duration(milliseconds: 900),
          curve: Curves.easeInOut,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: AppColors.border),
            // The whole map takes the colour of the last milestone reached.
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [tint(0.10), tint(0.18), tint(0.26), tint(0.36)],
            ),
          ),
          child: LayoutBuilder(
            builder: (context, c) {
              final w = c.maxWidth;
              return SizedBox(
                height: mapHeight,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Positioned.fill(
                      child: CustomPaint(
                        painter: _PathPainter(done: done, w: w, color: theme),
                      ),
                    ),
                    for (var i = 0; i < journeyStops.length; i++)
                      _badge(context, journeyStops[i], i, w),
                    _marker(w),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _header(
    BuildContext context,
    int done,
    JourneyStop? next,
    Color theme,
  ) {
    final left = next == null ? 0 : next.day - done;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Wellness Adventure Map',
            style: TextStyle(
              fontFamily: 'DMSerifDisplay',
              fontSize: 22,
              height: 1.15,
              leadingDistribution: TextLeadingDistribution.even,
              color: AppColors.accentDark,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'A 365-day journey. A day counts only when you finish all 4 '
            'activities (class, shorts, meditate, article). Finish each day '
            'to reach the next milestone.',
            style: TextStyle(fontSize: 12.5, color: AppColors.muted),
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: done / journeyDays,
              minHeight: 8,
              backgroundColor: theme.withValues(alpha: 0.18),
              color: theme,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            next == null
                ? '365 / 365 days. Adventure complete!'
                : '$done / 365 days. Next: Day ${next.day}, ${next.title} '
                      '($left more ${left == 1 ? 'day' : 'days'}).',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: AppColors.accentDark,
            ),
          ),
          if (next != null && !todayDone) ...[
            const SizedBox(height: 4),
            Text(
              "Complete all 4 activities today to finish this day.",
              style: TextStyle(fontSize: 12, color: AppColors.muted),
            ),
          ],
          const SizedBox(height: 10),
          Wrap(
            spacing: 10,
            runSpacing: 8,
            children: [
              if (next != null)
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.greenDark,
                    foregroundColor: Colors.white,
                    minimumSize: const Size(0, 40),
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                  ),
                  onPressed: () => _goNext(context, next),
                  icon: const Icon(Icons.flag_rounded, size: 18),
                  label: const Text('Next milestone'),
                ),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 40),
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  shape: const StadiumBorder(),
                ),
                onPressed: () => replay.value++,
                icon: const Icon(Icons.my_location_rounded, size: 18),
                label: const Text('My place'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _badge(BuildContext context, JourneyStop s, int i, double w) {
    final p = pointPos(i * (_gap + 1), w);
    final open = _open(s);
    const size = 74.0;
    return Positioned(
      left: p.dx - 50,
      top: p.dy - size / 2 - 6,
      width: 100,
      child: GestureDetector(
        key: identical(s, _next) ? _nextKey : null,
        onTap: () => _show(context, s, open),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _Pulse(
              active: open && i == _stage,
              child: Container(
                width: size,
                height: size,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(26),
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: open
                        ? [s.color.withValues(alpha: 0.75), s.color]
                        : [AppColors.fill(const Color(0xFFD5DBD6)), AppColors.tint(const Color(0xFFB9C2BB))],
                  ),
                  border: Border.all(color: Colors.white, width: 3),
                ),
                child: Icon(
                  open ? s.icon : Icons.lock_rounded,
                  size: 34,
                  color: Colors.white,
                ),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Day ${s.day}',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: open ? AppColors.accentDark : AppColors.muted,
              ),
            ),
            Text(
              s.title,
              maxLines: 2,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 10.5,
                height: 1.2,
                color: AppColors.text,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _show(BuildContext context, JourneyStop s, bool open) {
    final need = s.day - progress;
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      backgroundColor: AppColors.card,
      builder: (sheet) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(open ? s.icon : Icons.lock_rounded, color: s.color),
                const SizedBox(width: 8),
                Text(
                  'Day ${s.day}',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: AppColors.muted,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              s.title,
              style: TextStyle(
                fontFamily: 'DMSerifDisplay',
                fontSize: 22,
                height: 1.15,
                leadingDistribution: TextLeadingDistribution.even,
                color: AppColors.accentDark,
              ),
            ),
            const SizedBox(height: 8),
            Text(s.about, style: TextStyle(color: AppColors.text)),
            const SizedBox(height: 10),
            Text(
              open
                  ? 'Unlocked'
                  : 'Locked. Complete all 4 daily activities for $need more '
                        '${need == 1 ? 'day' : 'days'} to unlock.',
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: open ? AppColors.accent : AppColors.muted,
              ),
            ),
            // The breathing milestone opens a guided breathing timer.
            if (open && s.icon == Icons.air_rounded) ...[
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.greenDark,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: () {
                    Navigator.of(sheet).pop();
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const BreathingScreen(),
                      ),
                    );
                  },
                  icon: const Icon(Icons.air_rounded),
                  label: Text(
                    appRewards.breathingDone
                        ? 'Breathe again'
                        : 'Start breathing',
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                appRewards.breathingDone
                    ? 'Breathing completed. The next level is open.'
                    : 'Complete one breathing session to open the next level.',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: appRewards.breathingDone
                      ? AppColors.accent
                      : AppColors.muted,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Draws the soft trail and the stepping stones between the badges.
class _PathPainter extends CustomPainter {
  _PathPainter({required this.done, required this.w, required this.color});
  final int done;
  final double w;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final n = JourneyMap._points;
    final pts = [for (var k = 0; k < n; k++) JourneyMap.pointPos(k, w)];
    final trail = Path()..moveTo(pts.first.dx, pts.first.dy);
    // A smooth trail: many short lines along the curve.
    for (var k = 1; k <= (n - 1) * 6; k++) {
      final seg = k / 6;
      final x =
          w / 2 - w * 0.30 * math.cos(seg / (JourneyMap._gap + 1) * math.pi);
      final y = 70 + seg / (JourneyMap._gap + 1) * JourneyMap._segment;
      trail.lineTo(x, y);
    }
    canvas.drawPath(
      trail,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 14
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = Colors.white.withValues(alpha: 0.45),
    );
    for (var k = 0; k < n; k++) {
      if (k % (JourneyMap._gap + 1) == 0) continue; // A badge sits here.
      final p = pts[k];
      final isDone = JourneyMap.dayAt(k) <= done;
      final isNow = !isDone && JourneyMap.dayAt(k - 1) <= done;
      final rect = Rect.fromCenter(center: p, width: 26, height: 16);
      canvas.drawOval(
        rect,
        Paint()
          ..color = isDone
              ? Color.lerp(color, Colors.white, 0.35)!
              : AppColors.fill(const Color(0xFFE9ECE8)),
      );
      if (isNow) {
        canvas.drawOval(
          rect.inflate(4),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.5
            ..color = color,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_PathPainter old) =>
      old.done != done || old.w != w || old.color != color;
}

/// Makes the badge of the latest milestone breathe (a slow grow and shrink).
class _Pulse extends StatefulWidget {
  const _Pulse({required this.active, required this.child});
  final bool active;
  final Widget child;

  @override
  State<_Pulse> createState() => _PulseState();
}

class _PulseState extends State<_Pulse> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  );

  @override
  void initState() {
    super.initState();
    if (widget.active) _c.repeat(reverse: true);
  }

  @override
  void didUpdateWidget(_Pulse old) {
    super.didUpdateWidget(old);
    if (widget.active && !_c.isAnimating) {
      _c.repeat(reverse: true);
    } else if (!widget.active) {
      _c.stop();
      _c.value = 0;
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ScaleTransition(
      scale: Tween(
        begin: 1.0,
        end: 1.12,
      ).animate(CurvedAnimation(parent: _c, curve: Curves.easeInOut)),
      child: widget.child,
    );
  }
}

/// The "you are here" marker on the road: a down arrow in a plain circle with
/// the label under it (no glow and no pulse).
class _YouAreHere extends StatelessWidget {
  const _YouAreHere({
    super.key,
    required this.label,
    required this.stage,
    required this.color,
    required this.running,
  });
  final String label;
  final int stage;
  final Color color;
  final bool running;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 66,
          height: 66,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: AppColors.card,
            border: Border.all(color: color, width: 3),
          ),
          // A runner while moving, then an arrow to the place on the road.
          child: Icon(
            running
                ? Icons.directions_run_rounded
                : Icons.keyboard_arrow_down_rounded,
            size: 46,
            color: color,
          ),
        ),
        const SizedBox(height: 4),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: AppColors.greenDark,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            label,
            maxLines: 1,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
        ),
      ],
    );
  }
}

/// The member's meditation avatar: a calm figure in lotus pose. It grows with
/// the journey, so each stage the member reaches adds something to it:
///   0 start: lotus seat           1 breathing: breath swirls
///   2 meditation: soft glow       3 yoga: golden lotus
///   4 wellness: flame ring        5 monthly: stars
///   6 and up: a golden halo       last stage: a crown
class AvatarPainter extends CustomPainter {
  AvatarPainter({required this.stage, required this.color});
  final int stage;
  final Color color;

  static Color get _skin => AppColors.fill(const Color(0xFFF2C7A0));
  static const _skinShade = Color(0xFFE2AE86);
  static const _hair = Color(0xFF2E2420);
  static const _gold = Color(0xFFE0B03A);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 100, size.height / 100);
    final robeLight = Color.lerp(color, Colors.white, 0.25)!;
    final robeDark = Color.lerp(color, Colors.black, 0.28)!;

    // Soft glow behind the figure (from stage 2) and a flame ring (stage 4).
    final glow = Paint()
      ..shader = RadialGradient(
        colors: [
          color.withValues(alpha: stage >= 2 ? 0.38 : 0.18),
          color.withValues(alpha: 0),
        ],
      ).createShader(Rect.fromCircle(center: const Offset(50, 52), radius: 52));
    canvas.drawCircle(const Offset(50, 52), 52, glow);
    if (stage >= 4) {
      canvas.drawCircle(
        const Offset(50, 54),
        42,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.4
          ..color = const Color(0xFFF08A2E).withValues(alpha: 0.75),
      );
    }
    // Stars (from stage 5).
    if (stage >= 5) {
      for (final p in const [
        Offset(13, 24),
        Offset(87, 26),
        Offset(9, 58),
        Offset(91, 56),
      ]) {
        _star(canvas, p, 5.5, _gold);
      }
    }
    // Breath swirls beside the head (from stage 1).
    if (stage >= 1) {
      final swirl = Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = 2.2
        ..color = color.withValues(alpha: 0.8);
      for (final d in const [-1.0, 1.0]) {
        canvas.drawPath(
          Path()
            ..moveTo(50 + d * 22, 38)
            ..cubicTo(50 + d * 34, 36, 50 + d * 30, 24, 50 + d * 24, 28),
          swirl,
        );
      }
    }
    // Halo behind the head (from stage 6).
    if (stage >= 6) {
      canvas.drawCircle(
        const Offset(50, 31),
        19,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.6
          ..color = _gold,
      );
    }

    // Lotus seat.
    final petal = Paint()
      ..color = stage >= 3 ? const Color(0xFFF5D26B) : const Color(0xFFF08DB4);
    final petalEdge = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = Colors.white.withValues(alpha: 0.9);
    for (final a in const [-1.15, -0.75, -0.38, 0.0, 0.38, 0.75, 1.15]) {
      canvas.save();
      canvas.translate(50, 94);
      canvas.rotate(a);
      final r = Rect.fromCenter(
        center: const Offset(0, -9),
        width: 11,
        height: 21,
      );
      canvas.drawOval(r, petal);
      canvas.drawOval(r, petalEdge);
      canvas.restore();
    }

    // Crossed legs.
    final legs = Path()
      ..moveTo(14, 84)
      ..quadraticBezierTo(18, 68, 40, 72)
      ..lineTo(60, 72)
      ..quadraticBezierTo(82, 68, 86, 84)
      ..quadraticBezierTo(50, 94, 14, 84)
      ..close();
    canvas.drawPath(legs, Paint()..color = robeDark);
    canvas.drawPath(
      legs,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = Colors.black.withValues(alpha: 0.12),
    );
    // Feet peeking out.
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(36, 85), width: 11, height: 6),
      Paint()..color = _skin,
    );
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(64, 85), width: 11, height: 6),
      Paint()..color = _skin,
    );

    // Robe (torso) with a soft top-to-bottom shade.
    final torso = Path()
      ..moveTo(30, 80)
      ..quadraticBezierTo(30, 56, 40, 50)
      ..quadraticBezierTo(50, 46, 60, 50)
      ..quadraticBezierTo(70, 56, 70, 80)
      ..close();
    canvas.drawPath(
      torso,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [robeLight, color],
        ).createShader(const Rect.fromLTWH(30, 46, 40, 36)),
    );
    // Collar (a soft V).
    canvas.drawPath(
      Path()
        ..moveTo(42, 50)
        ..lineTo(50, 62)
        ..lineTo(58, 50),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeJoin = StrokeJoin.round
        ..color = Colors.white.withValues(alpha: 0.85),
    );
    // Arms down to the knees, hands resting.
    final arm = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 7
      ..color = robeLight;
    canvas.drawPath(
      Path()
        ..moveTo(37, 54)
        ..quadraticBezierTo(24, 64, 28, 76),
      arm,
    );
    canvas.drawPath(
      Path()
        ..moveTo(63, 54)
        ..quadraticBezierTo(76, 64, 72, 76),
      arm,
    );
    canvas.drawCircle(const Offset(28, 77), 4, Paint()..color = _skin);
    canvas.drawCircle(const Offset(72, 77), 4, Paint()..color = _skin);

    // Neck, head, ears.
    canvas.drawRect(
      const Rect.fromLTWH(46, 42, 8, 9),
      Paint()..color = _skinShade,
    );
    canvas.drawCircle(const Offset(36.5, 33), 3, Paint()..color = _skinShade);
    canvas.drawCircle(const Offset(63.5, 33), 3, Paint()..color = _skinShade);
    canvas.drawCircle(const Offset(50, 32), 14, Paint()..color = _skin);
    // Hair cap and a topknot.
    canvas.drawArc(
      Rect.fromCircle(center: const Offset(50, 32), radius: 14),
      3.4,
      2.95,
      true,
      Paint()..color = _hair,
    );
    canvas.drawCircle(const Offset(50, 14.5), 5.2, Paint()..color = _hair);
    // Face: closed eyes, brows, smile, blush, and a dot on the forehead.
    final face = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 1.7
      ..color = const Color(0xFF4A342B);
    canvas.drawArc(
      Rect.fromCenter(center: const Offset(44, 34), width: 7, height: 5),
      0.15,
      2.8,
      false,
      face,
    );
    canvas.drawArc(
      Rect.fromCenter(center: const Offset(56, 34), width: 7, height: 5),
      0.15,
      2.8,
      false,
      face,
    );
    canvas.drawArc(
      Rect.fromCenter(center: const Offset(50, 39.5), width: 9, height: 6),
      0.35,
      2.4,
      false,
      face,
    );
    final blush = Paint()
      ..color = const Color(0xFFE9806E).withValues(alpha: 0.35);
    canvas.drawCircle(const Offset(41.5, 38.5), 2.6, blush);
    canvas.drawCircle(const Offset(58.5, 38.5), 2.6, blush);
    canvas.drawCircle(
      const Offset(50, 26.5),
      1.5,
      Paint()..color = const Color(0xFFD9433B),
    );

    // Crown on the last stage.
    if (stage >= 14) {
      final crown = Path()
        ..moveTo(40, 14)
        ..lineTo(41.5, 3)
        ..lineTo(46, 9)
        ..lineTo(50, 1)
        ..lineTo(54, 9)
        ..lineTo(58.5, 3)
        ..lineTo(60, 14)
        ..close();
      canvas.drawPath(crown, Paint()..color = _gold);
    }
    canvas.restore();
  }

  void _star(Canvas canvas, Offset c, double r, Color color) {
    final path = Path();
    for (var i = 0; i < 10; i++) {
      final rad = i.isEven ? r : r * 0.45;
      final a = -math.pi / 2 + i * math.pi / 5;
      final p = Offset(c.dx + rad * math.cos(a), c.dy + rad * math.sin(a));
      i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
    }
    path.close();
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(AvatarPainter old) =>
      old.stage != stage || old.color != color;
}

/// Walks the avatar along the road. When the map opens it steps from where
/// the member was last seen to where they are now, bobbing as it walks, and
/// the page follows it. "My place" makes it walk the last stretch again.
class _WalkingAvatar extends StatefulWidget {
  const _WalkingAvatar({
    required this.width,
    required this.to,
    required this.stage,
    required this.color,
    required this.label,
  });
  final double width;

  /// Where the avatar ends up (a float point on the road).
  final double to;
  final int stage;
  final Color color;
  final String label;

  @override
  State<_WalkingAvatar> createState() => _WalkingAvatarState();
}

class _WalkingAvatarState extends State<_WalkingAvatar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _walk = AnimationController(vsync: this)
    ..addListener(_follow);
  double _from = 0;
  var _walking = false;

  @override
  void initState() {
    super.initState();
    JourneyMap.replay.addListener(_replay);
    // First time: from the start. Later: from where it was last seen.
    _begin(JourneyMap._seenK);
  }

  @override
  void didUpdateWidget(_WalkingAvatar old) {
    super.didUpdateWidget(old);
    if (old.to != widget.to) _begin(old.to);
  }

  /// The last stretch: from the badge just behind the avatar.
  void _replay() {
    final seg = JourneyMap._gap + 1;
    _begin((widget.to ~/ seg * seg).toDouble());
  }

  void _begin(double from) {
    _from = from.clamp(0, widget.to).toDouble();
    JourneyMap._seenK = widget.to;
    final steps = widget.to - _from;
    if (steps < 0.01) {
      _walking = false;
      _walk.value = 1;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) JourneyMap.trackMe();
      });
      return;
    }
    _walking = true;
    _walk.duration = Duration(
      milliseconds: (steps * 330).clamp(1400, 5000).round(),
    );
    _walk.forward(from: 0).whenComplete(() {
      if (mounted) setState(() => _walking = false);
    });
  }

  /// Keeps the avatar in view while it walks.
  void _follow() {
    final ctx = JourneyMap._markerKey.currentContext;
    if (ctx == null || !_walking) return;
    Scrollable.ensureVisible(ctx, alignment: 0.5, duration: Duration.zero);
  }

  @override
  void dispose() {
    JourneyMap.replay.removeListener(_replay);
    _walk.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _walk,
      builder: (context, child) {
        final t = Curves.easeInOut.transform(_walk.value);
        final k = _from + (widget.to - _from) * t;
        final p = JourneyMap.pointPosF(k, widget.width);
        // A step: a small hop up and down, and a slight sway.
        final hop = _walking
            ? -math
                      .sin(
                        _walk.value *
                            math.pi *
                            2 *
                            (_walk.duration!.inMilliseconds / 380),
                      )
                      .abs() *
                  7
            : 0.0;
        final sway = _walking
            ? math.sin(
                    _walk.value *
                        math.pi *
                        2 *
                        (_walk.duration!.inMilliseconds / 760),
                  ) *
                  0.08
            : 0.0;
        return Positioned(
          left: p.dx - 70,
          top: p.dy - 62 + hop,
          width: 140,
          child: Transform.rotate(angle: sway, child: child),
        );
      },
      // Tapping "Start here" / "You are here" opens today's four activities.
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => _showToday(context),
        child: _YouAreHere(
          key: JourneyMap._markerKey,
          stage: widget.stage,
          color: widget.color,
          label: widget.label,
          running: _walking,
        ),
      ),
    );
  }
}

/// Today's four activities; each one opens its screen.
void _showToday(BuildContext context) {
  final tasks = <(String, String, IconData, Widget Function())>[
    ('attend', 'Attend class', Icons.videocam_rounded,
        () => const LiveSessionsScreen()),
    ('shorts', 'Watch shorts', Icons.play_circle_rounded,
        () => youtubeShorts.items.isEmpty
            ? const FreeSessionsScreen()
            : const AllShortsScreen()),
    ('meditate', 'Meditate & record', Icons.self_improvement_rounded,
        () => const MeditationSoundScreen()),
    ('article', 'Read an article', Icons.article_rounded,
        () => const ArticlesScreen()),
  ];
  showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    backgroundColor: AppColors.card,
    builder: (sheet) => ListenableBuilder(
      listenable: appRewards,
      builder: (_, _) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              "Today's 4 activities",
              style: TextStyle(
                fontFamily: 'DMSerifDisplay',
                fontSize: 22,
                color: AppColors.accentDark,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Finish all 4 to complete the day.',
              style: TextStyle(color: AppColors.muted),
            ),
            const SizedBox(height: 8),
            for (final t in tasks)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(t.$3, color: AppColors.greenDark),
                title: Text(
                  t.$2,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                trailing: appRewards.isDone(t.$1)
                    ? Icon(Icons.check_circle_rounded, color: AppColors.accent)
                    : const Icon(Icons.chevron_right_rounded),
                onTap: () {
                  Navigator.of(sheet).pop();
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(builder: (_) => t.$4()),
                  );
                },
              ),
          ],
        ),
      ),
    ),
  );
}
