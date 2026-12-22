import 'dart:async';

import 'package:flutter/material.dart' hide Text;
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../services/language_service.dart';
import '../widgets/app_text.dart';

import '../data/live_schedule.dart';
import '../data/mock_data.dart';
import '../services/api_service.dart';
import '../services/auth_service.dart';
import '../services/community_service.dart';
import '../services/remote_data.dart';
import '../services/session_service.dart';
import '../theme/app_theme.dart';
import '../widgets/plain_app_bar.dart';
import '../widgets/ui.dart';
import 'recordings_screen.dart';
import 'session_countdown_screen.dart';

/// Upcoming shows the daily sessions (morning and evening) with their next
/// date. Past shows earlier sessions.
class LiveSessionsScreen extends StatefulWidget {
  const LiveSessionsScreen({super.key});

  @override
  State<LiveSessionsScreen> createState() => _LiveSessionsScreenState();
}

class _LiveSessionsScreenState extends State<LiveSessionsScreen> {
  bool _upcoming = true;

  /// An admin can add a session. Its Zoom link is created automatically.
  var _isAdmin = false;

  Timer? _live;

  @override
  void initState() {
    super.initState();
    _checkAdmin();
    // Pick up sessions added meanwhile, and keep checking the server while
    // this page is open, so a new or removed session shows by itself.
    _reload();
    _live = Timer.periodic(const Duration(seconds: 20), (_) => _reload());
  }

  @override
  void dispose() {
    _live?.cancel();
    super.dispose();
  }

  Future<void> _reload() async {
    await appData.refresh();
    if (mounted) setState(() {});
  }

  /// An admin removes a session they added. The fixed daily class cannot be
  /// removed.
  Future<void> _remove(LiveSlot slot) async {
    final id = slot.id;
    if (id == null) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: const Text('Remove this session?'),
        content: Text(slot.title),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialog).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialog).pop(true),
            child: const Text(
              'Remove',
              style: TextStyle(color: Colors.redAccent),
            ),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await ApiService.deleteJson('/sessions/$id', token: appAuth.token);
      await _reload();
      if (mounted) showSnack(context, 'Session removed');
    } on ApiException catch (e) {
      if (mounted) showSnack(context, e.message);
    } catch (_) {
      if (mounted) showSnack(context, 'Could not remove the session');
    }
  }

  Future<void> _checkAdmin() async {
    if (appAuth.token == null) return;
    try {
      final admin = await CommunityService.isAdmin();
      if (mounted) setState(() => _isAdmin = admin);
    } catch (_) {
      // Without the server the add button simply stays hidden.
    }
  }

  Future<void> _add() async {
    final added = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => const _AddSessionSheet(),
    );
    if (added != true) return;
    await appData.refresh();
    if (!mounted) return;
    setState(() => _upcoming = true);
    showSnack(context, 'Session added with its Zoom link');
  }

  void _join(LiveSlot slot, DateTime start) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => SessionCountdownScreen(
          title: slot.title,
          startsAt: start,
          awardsAttendance: slot.awardsAttendance,
          classLength: Duration(minutes: slot.minutes),
          zoomUrl: slot.zoomUrl,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final upcoming = upcomingSlots();
    final past = liveSessions.where((s) => !s.upcoming).toList();
    return Scaffold(
      appBar: plainAppBar('Live Zoom Sessions'),
      floatingActionButton: _isAdmin
          ? FloatingActionButton.extended(
              onPressed: _add,
              icon: const Icon(LucideIcons.plus),
              label: const Text('Add session'),
            )
          : null,
      body: Column(
        children: [
          Padding(padding: const EdgeInsets.all(14), child: _tabs()),
          Expanded(
            child: RefreshIndicator(
              onRefresh: _reload,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(14, 0, 14, 90),
                children: [
                  if (!_upcoming) ...[
                    SoftCard(
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const RecordingsScreen(),
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(LucideIcons.circlePlay, color: AppColors.accent),
                          const SizedBox(width: 12),
                          const Expanded(child: Text('Class Recordings')),
                          Icon(
                            LucideIcons.chevronRight,
                            color: AppColors.muted,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  if (_upcoming && upcoming.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 48),
                      child: Center(
                        child: Text(
                          'No upcoming live sessions',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: AppColors.text,
                          ),
                        ),
                      ),
                    )
                  else if (_upcoming)
                    for (final (slot, start) in upcoming) ...[
                      _card(
                        icon: slot.icon,
                        photo: slot.photo,
                        title: slot.title,
                        when:
                            '${LiveSlot.dayText(start)}   |   ${slot.timeRange(start)}',
                        live: slot.isLive(start),
                        onJoin: () => _join(slot, start),
                        onDelete: _isAdmin && slot.id != null
                            ? () => _remove(slot)
                            : null,
                      ),
                      const SizedBox(height: 12),
                    ]
                  else if (past.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 48),
                      child: Column(
                        children: [
                          Icon(
                            LucideIcons.video,
                            size: 44,
                            color: AppColors.muted,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'No past sessions yet',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: AppColors.text,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Sessions you attended will show here.',
                            style: TextStyle(color: AppColors.muted),
                          ),
                        ],
                      ),
                    )
                  else
                    for (final s in past) ...[
                      _card(
                        icon: s.icon,
                        title: s.title,
                        when: '${s.date}   |   ${s.time}',
                      ),
                      const SizedBox(height: 12),
                    ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Two simple pills instead of a segmented button: Upcoming and Past.
  Widget _tabs() {
    Widget pill(String label, bool value) {
      final on = _upcoming == value;
      return Expanded(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => setState(() => _upcoming = value),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            height: 46,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              gradient: on ? AppColors.buttonGradient : null,
              color: on ? null : Colors.transparent,
              borderRadius: BorderRadius.circular(23),
            ),
            child: Text(
              label,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: on ? Colors.white : AppColors.muted,
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(27),
        boxShadow: AppColors.softShadow,
      ),
      child: Row(children: [pill('Upcoming', true), pill('Past', false)]),
    );
  }

  /// One session as a row, like the session list of the reference design: a
  /// soft picture square, the title and time, and a round play button.
  Widget _card({
    required IconData icon,
    required String title,
    required String when,
    bool live = false,
    VoidCallback? onJoin,
    VoidCallback? onDelete,
    String? photo,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(26),
        boxShadow: AppColors.softShadow,
      ),
      child: Row(
        children: [
          Container(
            width: 64,
            height: 64,
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              gradient: AppColors.heroGradient,
              borderRadius: BorderRadius.circular(20),
            ),
            child: photo != null
                ? Image.asset(photo, fit: BoxFit.cover, cacheWidth: 400)
                : Icon(LucideIcons.video, size: 28, color: AppColors.accent),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    StatusChip('FREE', color: AppColors.free),
                    if (live) ...[
                      const SizedBox(width: 6),
                      StatusChip('LIVE NOW', color: AppColors.live),
                    ],
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppColors.text,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  when,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 13, color: AppColors.muted),
                ),
                Text(
                  'Zoom Meeting',
                  style: TextStyle(fontSize: 13, color: AppColors.muted),
                ),
              ],
            ),
          ),
          if (onDelete != null)
            IconButton(
              tooltip: 'Remove session',
              icon: const Icon(LucideIcons.trash2, size: 20),
              color: Colors.redAccent,
              onPressed: onDelete,
            ),
          if (onJoin != null) ...[
            const SizedBox(width: 6),
            GestureDetector(
              onTap: onJoin,
              child: Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  gradient: AppColors.buttonGradient,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  LucideIcons.play,
                  size: 20,
                  color: Colors.white,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// The form an admin fills to add a session: a title, the day and time and how
/// long it lasts. The server creates the Zoom meeting link, and the session
/// then shows under Upcoming.
class _AddSessionSheet extends StatefulWidget {
  const _AddSessionSheet();

  @override
  State<_AddSessionSheet> createState() => _AddSessionSheetState();
}

class _AddSessionSheetState extends State<_AddSessionSheet> {
  final _title = TextEditingController();
  final _minutes = TextEditingController(text: '60');
  late DateTime _day = DateTime.now();
  TimeOfDay _time = const TimeOfDay(hour: 19, minute: 0);
  var _busy = false;

  /// Shown inside the form: a snack bar would be hidden behind this sheet.
  String? _error;

  @override
  void dispose() {
    _title.dispose();
    _minutes.dispose();
    super.dispose();
  }

  DateTime get _startsAt =>
      DateTime(_day.year, _day.month, _day.day, _time.hour, _time.minute);

  Future<void> _pickDay() async {
    final now = DateTime.now();
    final d = await showDatePicker(
      context: context,
      initialDate: _day,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: DateTime(now.year + 2),
    );
    if (d != null) setState(() => _day = d);
  }

  Future<void> _pickTime() async {
    final t = await showTimePicker(context: context, initialTime: _time);
    if (t != null) setState(() => _time = t);
  }

  Future<void> _save() async {
    final title = _title.text.trim();
    if (title.isEmpty) {
      setState(() => _error = 'Type a title');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await SessionService.add(
        title: title,
        startsAt: _startsAt,
        minutes: int.tryParse(_minutes.text.trim()) ?? 60,
      );
      if (mounted) Navigator.of(context).pop(true);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'Could not reach the server');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final dayText = LiveSlot.dayText(_day);
    final timeText = _time.format(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        0,
        20,
        MediaQuery.viewInsetsOf(context).bottom + 20,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Add a live session',
              style: TextStyle(
                fontFamily: AppFonts.heading,
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: AppColors.text,
              ),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _title,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(labelText: tr('Title')),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _pickDay,
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(52),
                    ),
                    icon: const Icon(LucideIcons.calendarDays, size: 18),
                    label: Text(dayText, overflow: TextOverflow.ellipsis),
                  ),
                ),
                const SizedBox(width: 10),
                OutlinedButton.icon(
                  onPressed: _pickTime,
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 52),
                  ),
                  icon: const Icon(LucideIcons.clock, size: 18),
                  label: Text(timeText),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _minutes,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(labelText: tr('Minutes')),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Icon(LucideIcons.video, size: 18, color: AppColors.accent),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'The Zoom meeting link is created automatically',
                    style: TextStyle(fontSize: 13, color: AppColors.muted),
                  ),
                ),
              ],
            ),
            if (_error != null) ...[
              const SizedBox(height: 10),
              Text(
                _error!,
                style: const TextStyle(fontSize: 14, color: AppColors.live),
              ),
            ],
            const SizedBox(height: 18),
            FilledButton(
              onPressed: _busy ? null : _save,
              child: Text(_busy ? 'Creating Zoom link...' : 'Add session'),
            ),
          ],
        ),
      ),
    );
  }
}
