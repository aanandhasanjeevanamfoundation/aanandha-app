import 'dart:async';

import 'package:flutter/material.dart' hide Text;

import '../widgets/app_text.dart';

import '../services/api_service.dart';
import '../services/auth_service.dart';
import '../services/rewards_service.dart';
import '../services/zoom_service.dart';
import '../theme/app_theme.dart';
import '../widgets/plain_app_bar.dart';
import '../widgets/ui.dart';

/// "Session Starting Soon" page: live countdown and a Join Meeting button.
class SessionCountdownScreen extends StatefulWidget {
  const SessionCountdownScreen({
    super.key,
    required this.title,
    required this.startsAt,
    this.awardsAttendance = false,
    this.classLength = const Duration(hours: 1),
    this.zoomUrl = '',
    this.autoJoin = false,
  });

  final String title;
  final DateTime startsAt;

  /// The daily class: attending all of it earns the attendance coins.
  final bool awardsAttendance;
  final Duration classLength;

  /// The Zoom link of this session; empty uses the general join page.
  final String zoomUrl;

  /// Opened from the morning reminder: goes into the meeting by itself as soon
  /// as it can be joined.
  final bool autoJoin;

  /// The Join button opens this long before the class starts.
  static const joinEarly = Duration(minutes: 10);

  @override
  State<SessionCountdownScreen> createState() => _SessionCountdownScreenState();
}

class _SessionCountdownScreenState extends State<SessionCountdownScreen> {
  // Used when a session has no Zoom link of its own.
  static const _zoomUrl = 'https://zoom.us/join';

  late Timer _timer;
  late Duration _left;
  var _autoJoined = false;

  void _tryAutoJoin() {
    if (!widget.autoJoin || _autoJoined || !_canJoin) return;
    _autoJoined = true;
    _join();
  }

  Duration _remaining() {
    final d = widget.startsAt.difference(DateTime.now());
    return d.isNegative ? Duration.zero : d;
  }

  @override
  void initState() {
    super.initState();
    _left = _remaining();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _left = _remaining());
      _tryAutoJoin();
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => _tryAutoJoin());
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  bool get _canJoin {
    final now = DateTime.now();
    final opens = widget.startsAt.subtract(SessionCountdownScreen.joinEarly);
    return now.isAfter(opens) &&
        now.isBefore(widget.startsAt.add(widget.classLength));
  }

  bool get _ended =>
      !DateTime.now().isBefore(widget.startsAt.add(widget.classLength));

  /// The daily class link kept on the server, or null when it is not set.
  Future<String?> _dailyLink() async {
    try {
      final r = await ApiService.getJson(
        '/sessions/daily-link',
        token: appAuth.token,
      );
      final url = (r['zoomUrl'] as String? ?? '').trim();
      return url.isEmpty ? null : url;
    } catch (_) {
      return null;
    }
  }

  Future<void> _join() async {
    // The session's own link, else the daily class link from the server, so
    // the member lands straight in the meeting. The general join page is the
    // last choice.
    final link = widget.zoomUrl.isNotEmpty
        ? widget.zoomUrl
        : (await _dailyLink() ?? _zoomUrl);
    if (!mounted) return;
    final problem = await ZoomService.join(context, link);
    if (!mounted) return;
    if (problem != null) {
      showSnack(context, problem);
      return;
    }
    // Attendance is tracked by the app: the coins are added after the class
    // ends, there is nothing to tap afterwards.
    if (widget.awardsAttendance && _canJoin) {
      if (appRewards.isDone('attend')) {
        showSnack(context, "Today's class coins are already added");
        return;
      }
      final counted = appRewards.recordClassJoin(
        widget.startsAt,
        widget.startsAt.add(widget.classLength),
      );
      showSnack(
        context,
        counted
            ? 'Stay till the class ends to get your coins'
            : 'Joined late: no coins for this class',
      );
    }
  }

  String _two(int n) => n.toString().padLeft(2, '0');

  @override
  Widget build(BuildContext context) {
    final started = _left == Duration.zero;
    return Scaffold(
      appBar: plainAppBar('Daily Calendar'),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: AppColors.greenDark,
            borderRadius: BorderRadius.circular(22),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const BrandEmblem(size: 56),
              const SizedBox(height: 16),
              Text(
                started ? 'Session Started' : 'Session Starting Soon',
                style: const TextStyle(
                  fontFamily: AppFonts.heading,
                  fontSize: 22,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                widget.title,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white70),
              ),
              const SizedBox(height: 28),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _unit(_two(_left.inHours), 'Hours'),
                  _colon(),
                  _unit(_two(_left.inMinutes % 60), 'Minutes'),
                  _colon(),
                  _unit(_two(_left.inSeconds % 60), 'Seconds'),
                ],
              ),
              const SizedBox(height: 32),
              FilledButton.icon(
                onPressed: _canJoin ? _join : null,
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.mint,
                  foregroundColor: AppColors.accentDark,
                  // Still readable on the dark card before the class opens.
                  disabledBackgroundColor: Colors.white24,
                  disabledForegroundColor: Colors.white,
                ),
                icon: const Icon(Icons.videocam),
                label: Text(_ended ? 'Class ended' : 'Join Meeting'),
              ),
              if (!widget.awardsAttendance) ...[
                const SizedBox(height: 16),
                Text(
                  'Please be ready and keep your\ninternet connection stable.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white54, fontSize: 15),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _colon() => const Padding(
    padding: EdgeInsets.only(bottom: 18, left: 6, right: 6),
    child: Text(':', style: TextStyle(color: Colors.white, fontSize: 28)),
  );

  Widget _unit(String value, String label) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 30,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: const TextStyle(color: Colors.white60, fontSize: 14),
        ),
      ],
    );
  }
}
