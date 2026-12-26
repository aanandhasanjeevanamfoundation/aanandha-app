import 'package:as_foundation_app/data/google_calendar.dart';
import 'package:as_foundation_app/services/google_calendar_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  String dates(String time, [DateTime? day]) => googleCalendarLink(
    title: 'Class',
    date: day ?? DateTime(2026, 12, 31),
    time: time,
  ).queryParameters['dates']!;

  test('uses the written start and end', () {
    expect(dates('5:00 PM - 6:30 PM'), '20261231T170000/20261231T183000');
  });

  test('one hour when only the start is written', () {
    expect(dates('12:15 AM'), '20261231T001500/20261231T011500');
  });

  test('all day when no time is written', () {
    expect(dates(''), '20261231/20270101');
  });


  test('reads timed and all day events', () {
    final list = GoogleCalendarService.parseEvents({
      'items': [
        {'summary': 'A', 'start': {'dateTime': '2026-12-28T05:00:00'}},
        {'start': {'date': '2026-12-29'}},
      ],
    });
    expect(list.map((e) => e.allDay), [false, true]);
    expect(list.last.title, '(No title)');
  });
}
