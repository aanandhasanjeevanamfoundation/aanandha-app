/// Builds the Google Calendar "new event" link. It opens Google Calendar with
/// the details filled in and the user only taps Save: no sign-in in this app
/// and no API key.
Uri googleCalendarLink({
  required String title,
  required DateTime date,
  String time = '',
  String details = '',
}) {
  String two(int n) => n.toString().padLeft(2, '0');
  String day(DateTime d) => '${d.year}${two(d.month)}${two(d.day)}';
  String stamp(DateTime d) => '${day(d)}T${two(d.hour)}${two(d.minute)}00';

  // "6:00 AM - 7:00 AM": the start and, when written, the end.
  final times = [
    for (final m in RegExp(
      r'(\d{1,2}):(\d{2})\s*(AM|PM)',
      caseSensitive: false,
    ).allMatches(time))
      DateTime(
        date.year,
        date.month,
        date.day,
        int.parse(m.group(1)!) % 12 +
            (m.group(3)!.toUpperCase() == 'PM' ? 12 : 0),
        int.parse(m.group(2)!),
      ),
  ];

  final String dates;
  if (times.isEmpty) {
    // No time given: an all day event. The end date is the next day.
    dates = '${day(date)}/${day(DateTime(date.year, date.month, date.day + 1))}';
  } else {
    final start = times.first;
    final end = times.length > 1 && times[1].isAfter(start)
        ? times[1]
        : start.add(const Duration(hours: 1));
    dates = '${stamp(start)}/${stamp(end)}';
  }

  return Uri.https('calendar.google.com', '/calendar/render', {
    'action': 'TEMPLATE',
    'text': title,
    'dates': dates,
    // The foundation's times are Indian time, also for users abroad.
    'ctz': 'Asia/Kolkata',
    if (details.isNotEmpty) 'details': details,
  });
}
