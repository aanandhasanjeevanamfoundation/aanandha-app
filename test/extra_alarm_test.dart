import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:as_foundation_app/services/meditation_alarm_service.dart';

void main() {
  testWidgets('more daily alarms can be added, stopped and deleted', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({'classReminderOn': false});
    AndroidFlutterLocalNotificationsPlugin.registerWith();
    // What the phone would be holding: notification id -> "hour:minute".
    final phone = <int, String>{};
    final sounds = <int, String?>{};
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(
      const MethodChannel('flutter_timezone'),
      (_) async => {'identifier': 'Asia/Kolkata'},
    );
    messenger.setMockMethodCallHandler(
      const MethodChannel('dexterous.com/flutter/local_notifications'),
      (call) async {
        final args = call.arguments;
        if (call.method == 'zonedSchedule') {
          final at = DateTime.parse((args as Map)['scheduledDateTime']);
          phone[args['id'] as int] = '${at.hour}:${at.minute}';
          sounds[args['id'] as int] =
              (args['platformSpecifics'] as Map?)?['sound'] as String?;
        }
        if (call.method == 'cancel') phone.remove((args as Map)['id']);
        return switch (call.method) {
          'getNotificationAppLaunchDetails' => null,
          'pendingNotificationRequests' => <Object>[],
          _ => true,
        };
      },
    );

    final alarm = MeditationAlarm();
    await alarm.load();
    expect(phone[1001], '5:0');

    expect(await alarm.addExtra(const TimeOfDay(hour: 18, minute: 30)), isNull);
    expect(await alarm.addExtra(const TimeOfDay(hour: 6, minute: 15)), isNull);
    expect(
      await alarm.addExtra(const TimeOfDay(hour: 6, minute: 15)),
      'That alarm is already set',
    );
    expect(alarm.extra.map((a) => a.time.hour), [6, 18]);
    expect(phone[4000], '18:30');
    expect(phone[4010], '6:15');

    // Only on Monday and Friday: one schedule per day, the daily one is gone.
    final evening = alarm.extra.last;
    expect(
      await alarm.changeExtra(
        evening,
        evening.time,
        days: {1, 5},
        name: 'Walk',
        sound: (kind: 'app', value: 'krishna_flute', name: 'Krishna Flute'),
      ),
      isNull,
    );
    expect(phone.containsKey(4000), isFalse);
    expect(phone[4001], '18:30');
    expect(phone[4005], '18:30');
    // Its own music; the others keep theirs.
    expect(sounds[4001], 'krishna_flute');
    expect(sounds[4010], 'singing_bowl');
    expect(sounds[1001], 'singing_bowl');

    await alarm.stopExtra(alarm.extra.first);
    expect(phone.containsKey(4010), isFalse);
    await alarm.removeExtra(alarm.extra.last);
    expect(phone.containsKey(4001), isFalse);
    expect(phone.containsKey(4005), isFalse);

    // Saved: the next start has the same list, and the off one stays off.
    phone.clear();
    final again = MeditationAlarm();
    await again.load();
    expect(again.extra.map((a) => (a.time.hour, a.on)), [(6, false)]);
    expect(phone.keys, contains(1001));
    expect(phone.containsKey(4010), isFalse);
  });
}
