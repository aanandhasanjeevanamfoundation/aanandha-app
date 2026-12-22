import 'dart:async';

import 'package:flutter/material.dart' hide Text;

import '../services/rewards_service.dart';
import '../theme/app_theme.dart';
import '../widgets/app_text.dart';
import '../widgets/plain_app_bar.dart';

/// The breathing slot opens only every morning, from [breathingOpenHour] to
/// [breathingCloseHour] (24 hour clock). Change these two to move the slot.
const breathingOpenHour = 5;
const breathingCloseHour = 9;

bool get breathingOpenNow {
  final h = DateTime.now().hour;
  return h >= breathingOpenHour && h < breathingCloseHour;
}

/// Shown on the locked page and the buttons.
String get breathingSlotText => '5:00 AM - 9:00 AM';

/// A guided breathing session: pick the seconds, then follow the circle.
/// Breathe in for 4 seconds, out for 6 seconds, until the time is over.
class BreathingScreen extends StatefulWidget {
  const BreathingScreen({super.key});

  @override
  State<BreathingScreen> createState() => _BreathingScreenState();
}

class _BreathingScreenState extends State<BreathingScreen>
    with SingleTickerProviderStateMixin {
  static const _choices = [30, 60, 120];
  static const _in = Duration(seconds: 4);
  static const _out = Duration(seconds: 6);

  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: _in,
    reverseDuration: _out,
  );
  Timer? _timer;
  var _total = 60;
  var _left = 60;
  var _running = false;
  var _finished = false;

  Timer? _slotTimer;

  /// 3, 2, 1 before the race starts; null when not counting.
  int? _count;

  /// Start: a 3-2-1 countdown at the start line, then the session (the race).
  Future<void> _begin() async {
    if (_count != null || _running) return;
    setState(() {
      _finished = false;
      _left = _total;
    });
    for (var n = 3; n >= 1; n--) {
      if (!mounted) return;
      setState(() => _count = n);
      await Future<void>.delayed(const Duration(seconds: 1));
    }
    if (!mounted) return;
    setState(() => _count = null);
    _start();
  }

  /// The race track: the runner goes from the start to the flag as the
  /// seconds pass.
  Widget _track() {
    final done = _finished
        ? 1.0
        : _running
        ? ((_total - _left) / _total).clamp(0.0, 1.0)
        : 0.0;
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: LayoutBuilder(
        builder: (context, c) {
          const r = 34.0;
          return SizedBox(
            height: r,
            child: Stack(
              children: [
                Positioned(
                  left: 0,
                  right: 0,
                  top: r / 2 - 4,
                  child: Container(
                    height: 8,
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.10),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
                Positioned(
                  right: 0,
                  top: 2,
                  child: Icon(
                    Icons.flag_rounded,
                    size: r - 6,
                    color: AppColors.muted,
                  ),
                ),
                Positioned.fill(
                  child: TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: done),
                    duration: const Duration(milliseconds: 900),
                    curve: Curves.easeOut,
                    builder: (context, v, _) => Align(
                      alignment: Alignment(v * 2 - 1, 0),
                      child: Container(
                        width: r,
                        height: r,
                        decoration: BoxDecoration(
                          color: AppColors.greenDark,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.directions_run_rounded,
                          size: 20,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    // The page opens by itself when the morning slot begins.
    _slotTimer = Timer.periodic(const Duration(seconds: 20), (_) {
      if (mounted && !_running) setState(() {});
    });
  }

  @override
  void dispose() {
    _slotTimer?.cancel();
    _timer?.cancel();
    _c.dispose();
    super.dispose();
  }

  /// The page for the hours when the slot is closed: grey and locked.
  Widget _locked() {
    final early = DateTime.now().hour < breathingOpenHour;
    return Scaffold(
      appBar: plainAppBar('Breathing'),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 34),
            decoration: BoxDecoration(
              color: Colors.grey.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(28),
              border: Border.all(color: Colors.grey.withValues(alpha: 0.35)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.lock_rounded, size: 64, color: AppColors.muted),
                const SizedBox(height: 14),
                Text(
                  'Breathing opens at 5:00 AM',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: AppColors.muted,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Open time: $breathingSlotText',
                  style: TextStyle(fontSize: 15, color: AppColors.muted),
                ),
                const SizedBox(height: 10),
                Text(
                  early
                      ? 'It opens this morning.'
                      : 'Today\'s slot is over. Come back tomorrow morning.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 14, color: AppColors.muted),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _start() {
    setState(() {
      _left = _total;
      _running = true;
      _finished = false;
    });
    _cycle();
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return;
      if (_left <= 1) {
        _stop(finished: true);
      } else {
        setState(() => _left--);
      }
    });
  }

  /// In (grow) then out (shrink), again and again while running.
  Future<void> _cycle() async {
    _c.value = 0;
    while (mounted && _running) {
      await _c.forward().orCancel.catchError((_) {});
      if (!mounted || !_running) return;
      await _c.reverse().orCancel.catchError((_) {});
    }
  }

  void _stop({bool finished = false}) {
    _timer?.cancel();
    _c.stop();
    // A full session completes the breathing milestone: the next level opens.
    if (finished) appRewards.completeBreathing();
    if (!mounted) return;
    setState(() {
      _running = false;
      _finished = finished;
      if (finished) _left = 0;
    });
  }

  @override
  Widget build(BuildContext context) {
    // Outside the morning slot the session cannot start (one already running
    // is allowed to finish).
    if (!breathingOpenNow && !_running && _count == null) return _locked();
    return Scaffold(
      appBar: plainAppBar('Breathing'),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            const SizedBox(height: 8),
            Text(
              _finished
                  ? 'Well done! Your breath is calm.'
                  : _running
                  ? 'Follow the circle. In for 4, out for 6.'
                  : 'Choose how many seconds to breathe.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 16, color: AppColors.muted),
            ),
            const SizedBox(height: 16),
            if (!_running && _count == null)
              Wrap(
                spacing: 10,
                children: [
                  for (final s in _choices)
                    ChoiceChip(
                      label: Text('$s sec'),
                      selected: _total == s,
                      onSelected: (_) => setState(() {
                        _total = s;
                        _left = s;
                        _finished = false;
                      }),
                    ),
                ],
              ),
            Expanded(
              child: Center(
                child: AnimatedBuilder(
                  animation: _c,
                  builder: (context, _) {
                    final t = Curves.easeInOut.transform(_c.value);
                    final size = 150 + 110 * t;
                    final inhale = _c.status == AnimationStatus.forward;
                    return Container(
                      width: size,
                      height: size,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppColors.green.withValues(
                          alpha: 0.18 + 0.3 * t,
                        ),
                        border: Border.all(color: AppColors.accent, width: 3),
                      ),
                      alignment: Alignment.center,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            _count != null
                                ? 'Get ready'
                                : _running
                                ? (inhale ? 'Breathe in' : 'Breathe out')
                                : (_finished ? 'Done' : 'Ready'),
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: AppColors.accentDark,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            _count != null ? '$_count' : '$_left s',
                            style: TextStyle(
                              fontSize: 28,
                              fontWeight: FontWeight.w800,
                              color: AppColors.accentDark,
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ),
            _track(),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _count != null
                    ? null
                    : _running
                    ? () => _stop()
                    : _begin,
                child: Text(
                  _count != null
                      ? 'Ready... $_count'
                      : _running
                      ? 'Stop'
                      : _finished
                      ? 'Race again'
                      : 'Start the race',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
