import 'dart:async';

import '../services/language_service.dart';

import 'package:flutter/material.dart' hide Text;

import '../widgets/plain_app_bar.dart';

import '../widgets/app_text.dart';

import '../data/mock_data.dart';
import '../data/live_schedule.dart';
import '../data/special_days.dart';
import '../services/meditation_alarm_service.dart';
import '../services/remote_data.dart';
import '../services/rewards_service.dart';
import '../services/settings_service.dart';
import '../theme/app_theme.dart';

import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../widgets/journey_map.dart';
import '../widgets/ui.dart';

const _monthNames = [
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

const _weekdayNames = ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];

/// The Month card colours: soft green with a deep green, premium look.
DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key});

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  final DateTime _today = _dateOnly(DateTime.now());
  late DateTime _month = DateTime(_today.year, _today.month);
  late DateTime _selected = _today;

  /// What the calendar shows: 'All' (meditation days and events) or 'Events'.
  var _filter = 'All';

  /// Day view: only the chosen day, without the month grid and month lists.
  var _dayOnly = false;
  bool get _showEvents => _filter == 'All' || _filter == 'Events';

  /// Meditation days are the days of the daily live class (Monday to Saturday).
  bool get _showMeditation => _filter == 'All';

  Timer? _refreshTimer;

  @override
  void initState() {
    super.initState();
    // Fetch the admin's meditation days and events now, then every minute
    // while the calendar is open, so changes show without restarting.
    appData.refresh();
    _refreshTimer = Timer.periodic(
      const Duration(seconds: 60),
      (_) => appData.refresh(),
    );
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    super.dispose();
  }

  List<EventItem> _eventsOn(DateTime day) =>
      events.where((e) => e.date == day).toList();

  void _changeMonth(int delta) {
    setState(() {
      _month = DateTime(_month.year, _month.month + delta);
      _selected = (_month.year == _today.year && _month.month == _today.month)
          ? _today
          : _month;
    });
  }

  void _goToday() {
    setState(() {
      _month = DateTime(_today.year, _today.month);
      _selected = _today;
    });
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([appAlarm, appRewards, appData]),
      builder: (context, _) => _page(context),
    );
  }

  Widget _page(BuildContext context) {
    final selectedEvents = _eventsOn(_selected);
    final selectedMeditation = _showMeditation
        ? meditationDaysOn(_selected)
        : const <SpecialDay>[];
    final classToday = selectedMeditation.isNotEmpty;
    final yogaDays = _showMeditation
        ? yogaMeditationDaysOn(_selected)
        : const <SpecialDay>[];
    final milestone = _showMeditation ? _milestones()[_selected] : null;
    final nothingMarked =
        !(_showEvents && selectedEvents.isNotEmpty) &&
        !classToday &&
        yogaDays.isEmpty &&
        milestone == null;
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Column(
        children: [
          // The page title, in the same style as the Home and Health tabs,
          // right under the phone's status bar.
          Padding(
            padding: EdgeInsets.fromLTRB(
              20,
              MediaQuery.paddingOf(context).top + 14,
              20,
              2,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${_monthNames[_today.month - 1]} ${_today.year}'
                            .toUpperCase(),
                        style: const TextStyle(
                          fontSize: 11,
                          letterSpacing: 1.4,
                          fontWeight: FontWeight.w700,
                          color: AppColors.greenDark,
                        ),
                      ),
                      const SizedBox(height: 2),
                      const Text(
                        'Calendar',
                        style: TextStyle(
                          fontFamily: 'DMSerifDisplay',
                          height: 1.15,
                          leadingDistribution: TextLeadingDistribution.even,
                          fontSize: 26,
                          color: AppColors.greenDark,
                        ),
                      ),
                    ],
                  ),
                ),
                GestureDetector(
                  onTap: _showMilestones,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 9,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.greenDark,
                      borderRadius: BorderRadius.circular(22),
                      boxShadow: AppColors.softShadow,
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.star_rounded,
                          size: 18,
                          color: Color(0xFFFFD257),
                        ),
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
                ),
              ],
            ),
          ),
          // The options sit right under the top bar and stay in place while
          // the page below scrolls.
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
            child: _tiles(),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 130),
              children: [
                _dateCard(),
                const SizedBox(height: 14),
                if (_dayOnly)
                  _dayNav()
                else ...[
                  Card(
                    margin: EdgeInsets.zero,
                    elevation: 0,
                    color: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(28),
                      side: const BorderSide(color: AppColors.border),
                    ),
                    child: Column(
                      children: [
                        // Plain header: month name on white, thin line below.
                        Padding(
                          padding: const EdgeInsets.fromLTRB(20, 16, 10, 10),
                          child: _monthHeader(),
                        ),
                        const Divider(height: 1, color: AppColors.border),
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          child: _weekdayHeader(),
                        ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(12, 8, 12, 14),
                          child: Column(
                            children: [
                              const SizedBox(height: 6),
                              // Swipe sideways to change the month.
                              GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onHorizontalDragEnd: (d) {
                                  final v = d.primaryVelocity ?? 0;
                                  if (v < -300) _changeMonth(1);
                                  if (v > 300) _changeMonth(-1);
                                },
                                child: _monthGrid(),
                              ),
                              _legend(),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                ],
                // The Day view already shows the date above, so skip it there.
                if (!_dayOnly)
                  _sectionTitle(
                    '${_selected.day} ${tr(_monthNames[_selected.month - 1])} ${_selected.year}',
                  ),
                ...[
                  if (milestone != null)
                    _milestoneCard(milestone.$1, milestone.$2),
                  for (final y in yogaDays) _yogaDayCard(y),
                  if (classToday) _classCard(_selected),
                  if (nothingMarked)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 16),
                      child: Center(
                        child: Text('No meditation day or event on this day'),
                      ),
                    ),
                  if (_showEvents)
                    for (final e in selectedEvents)
                      _eventCard(e, showDate: true),
                ],
                const SizedBox(height: 10),
                const SizedBox(height: 20),
                if (!_dayOnly) ...[
                  const SizedBox(height: 10),
                  _eventsMonthList(),
                  _yogaMonthList(),
                  const SizedBox(height: 12),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Jump to any month of any year, including the future.
  void _pickMonth() {
    var year = _month.year;
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      backgroundColor: Colors.white,
      builder: (context) => StatefulBuilder(
        builder: (context, setSheet) => Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 26),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  IconButton(
                    onPressed: () => setSheet(() => year--),
                    icon: const Icon(Icons.chevron_left),
                  ),
                  Expanded(
                    child: Center(
                      child: Text(
                        '$year',
                        style: const TextStyle(
                          fontFamily: 'DMSerifDisplay',
                          height: 1.15,
                          leadingDistribution: TextLeadingDistribution.even,
                          fontSize: 26,
                          color: AppColors.greenDark,
                        ),
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => setSheet(() => year++),
                    icon: const Icon(Icons.chevron_right),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              GridView.count(
                crossAxisCount: 4,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                childAspectRatio: 1.7,
                children: [
                  for (var m = 1; m <= 12; m++)
                    GestureDetector(
                      onTap: () {
                        Navigator.pop(context);
                        setState(() {
                          _month = DateTime(year, m);
                          _selected = (year == _today.year && m == _today.month)
                              ? _today
                              : _month;
                        });
                      },
                      child: Container(
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: (year == _month.year && m == _month.month)
                              ? AppColors.greenDark
                              : AppColors.mint,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Text(
                          tr(_monthNames[m - 1]).substring(0, 3),
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: (year == _month.year && m == _month.month)
                                ? Colors.white
                                : AppColors.greenDark,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _monthHeader() {
    // A round soft-green arrow button.
    Widget arrow(IconData icon, String tip, VoidCallback onTap) => Padding(
      padding: const EdgeInsets.only(left: 8),
      child: Tooltip(
        message: tip,
        child: GestureDetector(
          onTap: onTap,
          child: Container(
            width: 38,
            height: 38,
            decoration: const BoxDecoration(
              color: AppColors.mint,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 22, color: _theme(1)),
          ),
        ),
      ),
    );
    return Row(
      children: [
        arrow(Icons.chevron_left, 'Previous month', () => _changeMonth(-1)),
        Expanded(
          // Tap the month to jump to any month or year.
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: _pickMonth,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Text(
                  '${_month.year}',
                  style: const TextStyle(
                    fontSize: 11.5,
                    letterSpacing: 1.6,
                    fontWeight: FontWeight.w800,
                    color: AppColors.muted,
                  ),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Flexible(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.center,
                        child: Text(
                          tr(_monthNames[_month.month - 1]),
                          maxLines: 1,
                          style: TextStyle(
                            fontFamily: 'DMSerifDisplay',
                            height: 1.15,
                            leadingDistribution: TextLeadingDistribution.even,
                            fontSize: 24,
                            color: AppColors.greenDark,
                          ),
                        ),
                      ),
                    ),
                    const Icon(
                      Icons.keyboard_arrow_down_rounded,
                      color: AppColors.greenDark,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        arrow(Icons.chevron_right, 'Next month', () => _changeMonth(1)),
      ],
    );
  }

  Widget _weekdayHeader() {
    return Row(
      children: [
        for (final name in _weekdayNames)
          Expanded(
            child: Center(
              child: Text(
                name,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: name == 'Sun' ? AppColors.muted : AppColors.greenDark,
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _monthGrid() {
    final first = DateTime(_month.year, _month.month);
    final daysInMonth = DateTime(_month.year, _month.month + 1, 0).day;
    final leading = first.weekday % 7; // Sunday first.
    final rows = (leading + daysInMonth + 6) ~/ 7;
    return Column(
      children: [
        for (var row = 0; row < rows; row++)
          Row(
            children: [
              for (var col = 0; col < 7; col++)
                Expanded(
                  child: _dayCell(
                    dayNumber: row * 7 + col - leading + 1,
                    daysInMonth: daysInMonth,
                  ),
                ),
            ],
          ),
      ],
    );
  }

  // The colours say what a day is, so the grid has no words in it:
  // green = special meditation,
  // teal = event.
  Color _theme(int i) {
    final t = CalendarTheme.forMonth(_month.month);
    return [t.card, t.text, t.daily, t.special, t.heroEnd][i];
  }

  /// True when a meditation is scheduled on [date] by the foundation: a
  /// special meditation day, a live session, or a yoga / meditation day. The
  /// daily Monday to Saturday class is not marked, or every day would be green.
  bool _hasMeditation(DateTime date) =>
      isSpecialMeditation(date) ||
      yogaMeditationDaysOn(date).isNotEmpty ||
      serverSlots.any((s) => s.at != null && _dateOnly(s.at!) == date);

  static const _meditationDot = Color(0xFF2E9B45);
  static const _eventDot = Color(0xFFF28C28);

  Widget _dot(Color c) => Container(
    width: 6,
    height: 6,
    margin: const EdgeInsets.symmetric(horizontal: 1.5),
    decoration: BoxDecoration(color: c, shape: BoxShape.circle),
  );

  /// The milestone dates of the journey: for each stop, its date and whether
  /// it is reached. Reached ones sit on the days of the current streak;
  /// the others are projected on the coming class days (Monday to Saturday).
  Map<DateTime, (JourneyStop, bool)> _milestones() {
    // The journey grows with the daily practice (class, shorts, meditate and
    // record, article): one step for every day something was done.
    final done = appRewards.practiceRun();
    final progress = appRewards.journeyProgress;
    final todayDone = appRewards.practicedOn(_today);
    final result = <DateTime, (JourneyStop, bool)>{};
    for (final s in journeyStops) {
      if (s.day == 1 && progress == 0) {
        result[_today] = (s, true); // The start is open from the first day.
      } else if (s.day <= progress) {
        result[done[s.day - 1]] = (s, true);
      } else {
        // The day on which this stop will be reached (Sundays are rest days).
        var need = s.day - progress;
        var d = todayDone ? _today : _today.subtract(const Duration(days: 1));
        while (need > 0) {
          d = d.add(const Duration(days: 1));
          if (d.weekday != DateTime.sunday) need--;
        }
        result[d] = (s, false);
      }
    }
    return result;
  }

  static const _motivation = [
    'Every day you practise, you become a calmer, stronger you.',
    'You do not have to be perfect. You only have to come back tomorrow.',
    'Small steps every day lead to a big change.',
    'Your breath, your mind, your body: you are building them all.',
    'The best time to start was yesterday. The next best time is today.',
  ];

  /// The journey map, on its own page: opened from the Milestones sheet.
  void _openJourney() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => Scaffold(
          appBar: plainAppBar('My journey'),
          body: ListenableBuilder(
            listenable: appRewards,
            builder: (context, _) => ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 40),
              children: [
                JourneyMap(
                  progress: appRewards.journeyProgress,
                  todayDone: appRewards.practicedOn(DateTime.now()),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// The Milestones button: a motivation sheet with the progress, the next
  /// destination and every stop of the journey.
  void _showMilestones() {
    final progress = appRewards.journeyProgress;
    final todayDone = appRewards.practicedOn(_today);
    JourneyStop? next;
    for (final s in journeyStops) {
      if (s.day > progress) {
        next = s;
        break;
      }
    }
    final quote =
        _motivation[_today.difference(DateTime(_today.year)).inDays %
            _motivation.length];
    final headline = next == null
        ? 'Amazing! You finished the whole journey.'
        : progress == 0
        ? 'Start today. Your first step is waiting.'
        : '$progress ${progress == 1 ? 'day' : 'days'} strong. Keep going!';
    final sub = next == null
        ? 'You have reached every milestone. Keep your practice alive.'
        : '${next.day - progress} more ${next.day - progress == 1 ? 'day' : 'days'} '
              'to "${next.title}" (Day ${next.day}).';
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      builder: (context) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Your milestones',
                style: TextStyle(
                  fontFamily: 'DMSerifDisplay',
                  fontSize: 24,
                  height: 1.15,
                  leadingDistribution: TextLeadingDistribution.even,
                  color: AppColors.greenDark,
                ),
              ),
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.mint,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      headline,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: AppColors.greenDark,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(sub, style: const TextStyle(color: AppColors.text)),
                    if (!todayDone) ...[
                      const SizedBox(height: 6),
                      const Text(
                        "Do today's practice to take the next step.",
                        style: TextStyle(
                          fontSize: 12.5,
                          color: AppColors.muted,
                        ),
                      ),
                    ],
                    const SizedBox(height: 10),
                    Text(
                      '"$quote"',
                      style: const TextStyle(
                        fontStyle: FontStyle.italic,
                        fontSize: 13,
                        color: AppColors.text,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              // A proper button: close the sheet and go to the journey map.
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () {
                    Navigator.pop(context);
                    _openJourney();
                  },
                  child: const Text('My journey map'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// The milestone on the selected day, in Day view.
  Widget _milestoneCard(JourneyStop s, bool reached) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: SoftCard(
        child: Row(
          children: [
            IconBadge(
              icon: reached ? s.icon : Icons.lock_rounded,
              color: reached ? s.color : AppColors.muted,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    reached
                        ? 'MILESTONE REACHED  |  DAY ${s.day}'
                        : 'NEXT MILESTONE  |  DAY ${s.day}',
                    style: TextStyle(
                      fontSize: 10,
                      letterSpacing: 1,
                      fontWeight: FontWeight.w800,
                      color: reached ? s.color : AppColors.muted,
                    ),
                  ),
                  Text(
                    s.title,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      color: AppColors.text,
                    ),
                  ),
                  Text(
                    reached ? s.about : 'Do your daily practice every day to reach this on this day.',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.muted,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _dayCell({required int dayNumber, required int daysInMonth}) {
    if (dayNumber < 1 || dayNumber > daysInMonth) {
      return const SizedBox(height: 54);
    }
    final date = DateTime(_month.year, _month.month, dayNumber);
    final isSelected = date == _selected;
    final isToday = date == _today;
    // A green dot for a meditation, an orange dot for an event, both when
    // both are scheduled, and no dot on a day with nothing scheduled.
    final meditation = _showMeditation && _hasMeditation(date);
    final ms = _showMeditation ? _milestones()[date] : null;
    final event = _showEvents && _eventsOn(date).isNotEmpty;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => setState(() => _selected = date),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 2, horizontal: 2),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          height: 50,
          decoration: BoxDecoration(
            color: isToday
                ? AppColors.greenDark
                : isSelected
                ? AppColors.mint
                : null,
            border: isSelected && !isToday
                ? Border.all(color: AppColors.greenDark, width: 1.6)
                : null,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    '$dayNumber',
                    textScaler: TextScaler.noScaling,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: isToday || isSelected
                          ? FontWeight.w700
                          : FontWeight.w500,
                      color: isToday
                          ? Colors.white
                          : date.weekday == DateTime.sunday
                          ? AppColors.muted
                          : AppColors.greenDark,
                    ),
                  ),
                  const SizedBox(height: 4),
                  SizedBox(
                    height: 6,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (meditation) _dot(_meditationDot),
                        if (event) _dot(_eventDot),
                      ],
                    ),
                  ),
                ],
              ),
              if (ms != null)
                Positioned(
                  top: 3,
                  right: 6,
                  child: Icon(
                    ms.$2 ? Icons.star_rounded : Icons.star_border_rounded,
                    size: 14,
                    color: ms.$2 ? const Color(0xFFD9A81E) : AppColors.muted,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  static String _two(int n) => n.toString().padLeft(2, '0');

  /// "6:00 AM - 7:00 AM" -> the start, on [date]. Null when no time is given.
  DateTime? _startOf(DateTime date, String time) {
    final m = RegExp(
      r'(\d{1,2}):(\d{2})\s*(AM|PM)',
      caseSensitive: false,
    ).firstMatch(time);
    if (m == null) return null;
    var h = int.parse(m.group(1)!) % 12;
    if (m.group(3)!.toUpperCase() == 'PM') h += 12;
    return DateTime(date.year, date.month, date.day, h, int.parse(m.group(2)!));
  }

  /// 5:30 AM, or in Tamil the part of the day first (காலை 5:30).
  static String _clock(DateTime t) {
    final h = t.hour % 12 == 0 ? 12 : t.hour % 12;
    if (appLanguage.language == AppLanguage.tamil) {
      final part = t.hour < 4
          ? 'இரவு'
          : t.hour < 12
          ? 'காலை'
          : t.hour < 16
          ? 'மதியம்'
          : t.hour < 19
          ? 'மாலை'
          : 'இரவு';
      return '$part $h:${_two(t.minute)}';
    }
    return '$h:${_two(t.minute)} ${t.hour < 12 ? 'AM' : 'PM'}';
  }

  /// A time written in the events, like "6:00 AM - 7:00 AM", in Tamil words.
  static String _localTimes(String text) {
    if (appLanguage.language != AppLanguage.tamil) return text;
    return text.replaceAllMapped(
      RegExp(r'(\d{1,2}):(\d{2})\s*(AM|PM)', caseSensitive: false),
      (m) {
        var h = int.parse(m.group(1)!) % 12;
        if (m.group(3)!.toUpperCase() == 'PM') h += 12;
        return _clock(DateTime(2000, 1, 1, h, int.parse(m.group(2)!)));
      },
    );
  }

  /// The bell on a card: tap to get a reminder, tap again to remove it.
  Widget _bell({
    required String key,
    required String title,
    required DateTime date,
    required DateTime when,
    required String body,
  }) {
    final on = appAlarm.hasReminder(key);
    return IconButton(
      tooltip: tr(on ? 'Remove reminder' : 'Remind me'),
      icon: Icon(
        on ? Icons.notifications_active : Icons.notifications_none,
        color: AppColors.greenDark,
      ),
      onPressed: () async {
        if (on) {
          await appAlarm.removeReminder(key);
          if (mounted) showSnack(context, 'Reminder removed');
          return;
        }
        if (!appSettings.eventReminders) {
          showSnack(context, 'Turn on Event Reminders in Settings first');
          return;
        }
        final err = await appAlarm.addReminder(
          key: key,
          title: title,
          body: body,
          when: when,
        );
        if (!mounted) return;
        showSnack(
          context,
          err ??
              trWith(
                'Reminder set for {} at {}',
                '${date.day} ${tr(_monthNames[date.month - 1])}',
                _clock(when),
              ),
        );
      },
    );
  }

  void _showDay(DateTime d) => setState(() {
    _selected = _dateOnly(d);
    _month = DateTime(d.year, d.month);
  });

  /// Day view: step to the previous or next day, or pick any date.
  Widget _dayNav() {
    const weekdays = [
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday',
    ];
    final d = _selected;
    return Row(
      children: [
        IconButton(
          tooltip: tr('Previous day'),
          onPressed: () => _showDay(d.subtract(const Duration(days: 1))),
          icon: const Icon(Icons.chevron_left),
        ),
        Expanded(
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () async {
              final picked = await showDatePicker(
                context: context,
                initialDate: d,
                firstDate: DateTime(_today.year - 1),
                lastDate: DateTime(_today.year + 3),
              );
              if (picked != null) _showDay(picked);
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Column(
                children: [
                  Text(
                    tr(weekdays[d.weekday - 1]),
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppColors.muted,
                    ),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        '${d.day} ${tr(_monthNames[d.month - 1])} ${d.year}',
                        style: const TextStyle(
                          fontFamily: 'DMSerifDisplay',
                          height: 1.15,
                          leadingDistribution: TextLeadingDistribution.even,
                          fontSize: 20,
                          color: AppColors.greenDark,
                        ),
                      ),
                      const SizedBox(width: 6),
                      const Icon(
                        Icons.edit_calendar_outlined,
                        size: 18,
                        color: AppColors.greenDark,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
        IconButton(
          tooltip: tr('Next day'),
          onPressed: () => _showDay(d.add(const Duration(days: 1))),
          icon: const Icon(Icons.chevron_right),
        ),
      ],
    );
  }

  /// What the colours on the month mean.
  Widget _legend() {
    Widget swatch(Color c, String t) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: c, shape: BoxShape.circle),
        ),
        const SizedBox(width: 5),
        Text(t, style: const TextStyle(fontSize: 11, color: AppColors.muted)),
      ],
    );
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Wrap(
        spacing: 14,
        runSpacing: 6,
        children: [
          if (_showMeditation) swatch(_meditationDot, 'Meditation'),
          if (_showEvents) swatch(_eventDot, 'Event'),
          if (_showMeditation)
            const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.star_rounded, size: 13, color: Color(0xFFD9A81E)),
                SizedBox(width: 5),
                Text(
                  'Milestone',
                  style: TextStyle(fontSize: 11, color: AppColors.muted),
                ),
              ],
            ),
        ],
      ),
    );
  }

  /// The daily live class, shown in Day view on class days.
  Widget _classCard(DateTime date) {
    final days = meditationDaysOn(date);
    if (days.isEmpty) return const SizedBox.shrink();
    final start = DateTime(date.year, date.month, date.day, 5);
    return Column(
      children: [
        for (final m in days)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: SoftCard(
              child: Row(
                children: [
                  const IconBadge(
                    icon: Icons.self_improvement_rounded,
                    color: AppColors.greenDark,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'MEDITATION DAY',
                          style: TextStyle(
                            fontSize: 10,
                            letterSpacing: 1,
                            fontWeight: FontWeight.w800,
                            color: AppColors.green,
                          ),
                        ),
                        Text(
                          m.title,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            color: AppColors.text,
                          ),
                        ),
                        if (m.about.isNotEmpty)
                          Text(
                            m.about,
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.muted,
                            ),
                          ),
                      ],
                    ),
                  ),
                  _bell(
                    key: 'meditation|${date.year}-${date.month}-${date.day}',
                    title: m.title,
                    date: date,
                    when: start.subtract(const Duration(minutes: 10)),
                    body: 'Meditation day today. Open the app to join.',
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  /// Today's date at the top of the page, as a standard Material 3 card.
  Widget _dateCard() {
    const weekdays = [
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday',
    ];
    final d = _today;
    final monthEvents = events
        .where(
          (e) => e.date.year == _month.year && e.date.month == _month.month,
        )
        .length;
    final daysInMonth = DateTime(_month.year, _month.month + 1, 0).day;
    var meditationDays = 0, attendedDays = 0;
    for (var i = 1; i <= daysInMonth; i++) {
      final day = DateTime(_month.year, _month.month, i);
      if (_hasMeditation(day)) meditationDays++;
      if (appRewards.attendedOn(day)) attendedDays++;
    }

    // A glass tile on the green card: a gold icon, a white number and label.
    Widget stat(IconData icon, String value, String label) => Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
        decoration: BoxDecoration(
          color: AppColors.cream,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  value,
                  textScaler: TextScaler.noScaling,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: AppColors.greenDark,
                  ),
                ),
                const Spacer(),
                IconBadge(icon: icon, size: 30),
              ],
            ),
            const SizedBox(height: 2),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                label,
                maxLines: 1,
                style: const TextStyle(fontSize: 11.5, color: AppColors.muted),
              ),
            ),
          ],
        ),
      ),
    );

    // Premium look: a light green card with the big day number.
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Stack(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Text(
                      '${d.day}',
                      textScaler: TextScaler.noScaling,
                      style: const TextStyle(
                        fontFamily: 'DMSerifDisplay',
                        leadingDistribution: TextLeadingDistribution.even,
                        fontSize: 58,
                        height: 1,
                        color: AppColors.greenDark,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            tr(weekdays[d.weekday - 1]).toUpperCase(),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12,
                              letterSpacing: 1.6,
                              fontWeight: FontWeight.w800,
                              color: AppColors.green,
                            ),
                          ),
                          const SizedBox(height: 2),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Text(
                              '${tr(_monthNames[d.month - 1])} ${d.year}',
                              maxLines: 1,
                              style: const TextStyle(
                                fontFamily: 'DMSerifDisplay',
                                height: 1.15,
                                leadingDistribution:
                                    TextLeadingDistribution.even,
                                fontSize: 20,
                                color: AppColors.greenDark,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    GestureDetector(
                      onTap: _goToday,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 9,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.greenDark,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          tr('Today'),
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    stat(
                      Icons.self_improvement_rounded,
                      '$meditationDays',
                      tr('Meditation'),
                    ),
                    const SizedBox(width: 8),
                    stat(
                      LucideIcons.calendarCheck,
                      '$attendedDays',
                      tr('Attended'),
                    ),
                    const SizedBox(width: 8),
                    stat(
                      LucideIcons.calendarDays,
                      '$monthEvents',
                      tr('Events'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Pill tabs on a soft green bar that choose what the page shows.
  Widget _tiles() {
    // (name, filter, day view only)
    const chips = [
      ('Day', 'All', true),
      ('Month', 'All', false),
      ('Events', 'Events', false),
    ];
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(26),
        boxShadow: AppColors.softShadow,
      ),
      child: Row(
        children: [
          for (final (name, filter, dayOnly) in chips)
            Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => setState(() {
                  _dayOnly = dayOnly;
                  _filter = filter;
                  if (dayOnly) _goToday();
                }),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  margin: const EdgeInsets.symmetric(horizontal: 2),
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    // The chosen tab (Day, Month or Events) is dark green.
                    color: _dayOnly == dayOnly && _filter == filter
                        ? AppColors.greenDark
                        : null,
                    borderRadius: BorderRadius.circular(22),
                  ),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      tr(name),
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: _dayOnly == dayOnly && _filter == filter
                            ? Colors.white
                            : AppColors.text,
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

  Widget _sectionTitle(String text) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 0, 0, 10),
      child: Text(
        text,
        style: const TextStyle(
          fontFamily: 'DMSerifDisplay',
          height: 1.15,
          leadingDistribution: TextLeadingDistribution.even,
          fontSize: 18,
          color: AppColors.greenDark,
        ),
      ),
    );
  }

  /// "Events this month" with each event's date, shown on the Events tab.
  Widget _eventsMonthList() {
    if (_filter != 'Events') return const SizedBox.shrink();
    final list =
        events
            .where(
              (e) => e.date.year == _month.year && e.date.month == _month.month,
            )
            .toList()
          ..sort((a, b) => a.date.compareTo(b.date));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionTitle('Events this month'),
        if (list.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Center(child: Text('No events this month')),
          ),
        for (final e in list) _eventCard(e, showDate: true),
      ],
    );
  }

  /// Events about yoga or meditation on [day].
  List<EventItem> _yogaEventsOn(DateTime day) =>
      _eventsOn(day)
          .where((e) => isYogaOrMeditationText('${e.title} ${e.subtitle}'))
          .toList();

  /// A yearly yoga / meditation observance (Yoga Day, World Meditation Day).
  Widget _yogaDayCard(SpecialDay y) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: SoftCard(
        child: Row(
          children: [
            const IconBadge(
              icon: Icons.self_improvement_rounded,
              color: AppColors.greenDark,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'YOGA / MEDITATION SPECIAL DAY',
                    style: TextStyle(
                      fontSize: 10,
                      letterSpacing: 1,
                      fontWeight: FontWeight.w800,
                      color: AppColors.green,
                    ),
                  ),
                  Text(
                    y.title,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      color: AppColors.text,
                    ),
                  ),
                  if (y.about.isNotEmpty)
                    Text(
                      y.about,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.muted,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// "Yoga & meditation this month": each date with its name, tap to open.
  Widget _yogaMonthList() {
    if (!_showMeditation) return const SizedBox.shrink();
    final last = DateTime(_month.year, _month.month + 1, 0).day;
    final rows = <(DateTime, String, String)>[];
    for (var d = 1; d <= last; d++) {
      final date = DateTime(_month.year, _month.month, d);
      for (final s in yogaMeditationDaysOn(date)) {
        rows.add((date, s.title, 'Special day'));
      }
      for (final s in serverSpecialDays.where((s) => s.isOn(date))) {
        rows.add((date, s.title, 'Special meditation'));
      }
      for (final e in _yogaEventsOn(date)) {
        rows.add((date, e.title, _localTimes(e.time)));
      }
    }
    if (rows.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionTitle('Yoga & meditation this month'),
        for (final r in rows)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: SoftCard(
              onTap: () => setState(() => _selected = r.$1),
              child: Row(
                children: [
                  Container(
                    width: 50,
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    decoration: BoxDecoration(
                      color: _meditationDot.withValues(alpha: 0.25),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Column(
                      children: [
                        Text(
                          '${r.$1.day}',
                          style: const TextStyle(
                            fontFamily: 'DMSerifDisplay',
                            fontSize: 20,
                            height: 1.15,
                            leadingDistribution: TextLeadingDistribution.even,
                            color: AppColors.greenDark,
                          ),
                        ),
                        Text(
                          tr(_monthNames[r.$1.month - 1]).substring(0, 3),
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppColors.greenDark,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          r.$2,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            color: AppColors.text,
                          ),
                        ),
                        Text(
                          r.$3,
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _eventCard(EventItem e, {bool showDate = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: SoftCard(
        onTap: () => setState(() => _selected = e.date),
        child: Row(
          children: [
            const IconBadge(
              icon: LucideIcons.calendarDays,
              color: Color(0xFFF28C28),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'SPECIAL EVENT',
                    style: TextStyle(
                      fontSize: 10,
                      letterSpacing: 1,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFFF28C28),
                    ),
                  ),
                  Text(
                    e.title,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      color: AppColors.text,
                    ),
                  ),
                  Text(
                    e.subtitle,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.muted,
                    ),
                  ),
                  Text(
                    showDate
                        ? '${e.date.day} ${tr(_monthNames[e.date.month - 1])}  |  ${_localTimes(e.time)}'
                        : _localTimes(e.time),
                    style: const TextStyle(fontSize: 12),
                  ),
                ],
              ),
            ),
            Builder(
              builder: (_) {
                final start = _startOf(e.date, e.time);
                final when = start == null
                    ? DateTime(e.date.year, e.date.month, e.date.day, 7)
                    : start.subtract(const Duration(minutes: 30));
                return _bell(
                  key:
                      'event|${e.date.year}-${e.date.month}-${e.date.day}|${e.title}',
                  title: e.title,
                  date: e.date,
                  when: when,
                  body: start == null
                      ? trWith('Today: {}', tr(e.title))
                      : trWith(
                          '{} starts at {}. {}',
                          tr(e.title),
                          _clock(start),
                          _localTimes(e.time),
                        ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
