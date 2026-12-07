import 'dart:async';

import 'package:flutter/material.dart' hide Text;

import '../services/rewards_service.dart';
import '../theme/app_theme.dart';
import '../widgets/app_text.dart';
import '../widgets/plain_app_bar.dart';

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

  @override
  void dispose() {
    _timer?.cancel();
    _c.dispose();
    super.dispose();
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
              style: const TextStyle(fontSize: 16, color: AppColors.muted),
            ),
            const SizedBox(height: 16),
            if (!_running)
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
                        border: Border.all(color: AppColors.green, width: 3),
                      ),
                      alignment: Alignment.center,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            _running
                                ? (inhale ? 'Breathe in' : 'Breathe out')
                                : (_finished ? 'Done' : 'Ready'),
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: AppColors.greenDark,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '$_left s',
                            style: const TextStyle(
                              fontSize: 28,
                              fontWeight: FontWeight.w800,
                              color: AppColors.greenDark,
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _running ? () => _stop() : _start,
                child: Text(
                  _running
                      ? 'Stop'
                      : _finished
                      ? 'Breathe again'
                      : 'Start breathing',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
