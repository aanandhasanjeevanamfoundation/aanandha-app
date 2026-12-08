import 'package:flutter/material.dart';

/// A live session that repeats on the days in [weekdays] (Monday to
/// Saturday unless it says otherwise).
class LiveSlot {
  const LiveSlot({
    required this.title,
    required this.hour,
    this.minute = 0,
    this.minutes = 60,
    this.icon = Icons.videocam,
    this.awardsAttendance = false,
    this.weekdays = const {1, 2, 3, 4, 5, 6},
    this.at,
    this.zoomUrl = '',
    this.id,
    this.photo,
  });

  /// A one-time session the foundation scheduled on the server.
  factory LiveSlot.fromJson(Map<String, dynamic> j) {
    final start = DateTime.parse(j['startsAt'] as String).toLocal();
    return LiveSlot(
      title: j['title'] as String? ?? 'Live Session',
      hour: start.hour,
      minute: start.minute,
      minutes: (j['minutes'] as num?)?.toInt() ?? 60,
      awardsAttendance: j['awardsAttendance'] as bool? ?? false,
      at: start,
      zoomUrl: j['zoomUrl'] as String? ?? '',
      id: (j['id'] as num?)?.toInt(),
    );
  }

  /// The session's own picture (a file of the app), if it has one.
  final String? photo;

  /// The number of a session scheduled on the server (null for the fixed
  /// daily ones). An admin uses it to remove the session.
  final int? id;

  final String title;
  final int hour, minute;

  /// Days it runs, as DateTime weekdays (Monday 1 ... Sunday 7).
  final Set<int> weekdays;

  /// How long the session lasts.
  final int minutes;
  final IconData icon;

  /// The daily class: staying in it earns the attendance coins.
  final bool awardsAttendance;

  /// Set for a one-time session: the exact date and time it starts.
  final DateTime? at;

  /// The Zoom link of this session. Empty uses the general Zoom join page.
  final String zoomUrl;

  static const _months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec', //
  ];
  static const _days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

  /// The session that is on now, or else the next one (never on Sunday).
  DateTime nextStart([DateTime? from]) {
    if (at != null) return at!;
    final now = from ?? DateTime.now();
    var start = DateTime(now.year, now.month, now.day, hour, minute);
    final onNow =
        weekdays.contains(start.weekday) &&
        now.isBefore(start.add(Duration(minutes: minutes)));
    if (onNow) return start;
    do {
      start = start.add(const Duration(days: 1));
    } while (!weekdays.contains(start.weekday));
    return start;
  }

  bool isLive(DateTime start, [DateTime? from]) {
    final now = from ?? DateTime.now();
    return !now.isBefore(start) &&
        now.isBefore(start.add(Duration(minutes: minutes)));
  }

  static String _clock(DateTime t) {
    final h = t.hour % 12 == 0 ? 12 : t.hour % 12;
    return '$h:${t.minute.toString().padLeft(2, '0')} ${t.hour < 12 ? 'AM' : 'PM'}';
  }

  /// "5:00 AM - 6:00 AM".
  String timeRange(DateTime start) =>
      '${_clock(start)} - ${_clock(start.add(Duration(minutes: minutes)))}';

  /// How often it runs, for the card: "Every Thursday" or "Monday to Saturday".
  String get repeatText {
    if (at != null) return 'Scheduled session';
    if (weekdays.length == 1) {
      const names = [
        'Monday',
        'Tuesday',
        'Wednesday',
        'Thursday',
        'Friday',
        'Saturday',
        'Sunday',
      ];
      return 'Every ${names[weekdays.first - 1]}';
    }
    return 'Monday to Saturday';
  }

  /// "Wed, 28 Oct 2026".
  static String dayText(DateTime d) =>
      '${_days[d.weekday - 1]}, ${d.day} ${_months[d.month - 1]} ${d.year}';
}

/// The daily sessions. Add another slot here to add another daily session.
const liveSlots = <LiveSlot>[
  LiveSlot(
    title: 'Relax & Reconnect',
    hour: 5,
    awardsAttendance: true,
    icon: Icons.self_improvement,
    photo: 'assets/images/hero/relax_reconnect.jpg',
  ),
  // The weekly evening session: Thursdays only, 7:00 PM to 8:00 PM.
  LiveSlot(
    title: 'Weekly Live Session',
    hour: 19,
    icon: Icons.nightlight_round,
    weekdays: {DateTime.thursday},
    photo: 'assets/images/hero/core_values.jpg',
  ),
];

/// Sessions scheduled on the server (see as_backend manage-sessions.js).
final serverSlots = <LiveSlot>[];

/// The sessions with their start, the one that is closest in time first: the
/// fixed daily ones above together with the ones scheduled on the server.
List<(LiveSlot, DateTime)> upcomingSlots([DateTime? from]) {
  // The daily classes and the sessions the foundation added (with their Zoom
  // links) are shown together.
  final source = [...liveSlots, ...serverSlots];
  final list = [for (final s in source) (s, s.nextStart(from))];
  list.sort((a, b) => a.$2.compareTo(b.$2));
  return list;
}
