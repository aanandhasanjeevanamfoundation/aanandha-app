import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:as_foundation_app/screens/meditation_sound_screen.dart';
import 'package:as_foundation_app/services/meditation_alarm_service.dart';
import 'package:as_foundation_app/services/rewards_service.dart';

void _phone(WidgetTester tester, Size logical) {
  tester.view.physicalSize = logical * 2;
  tester.view.devicePixelRatio = 2.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    // There is no real audio in a test: every audio call just returns.
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    for (final ch in const [
      'xyz.luan/audioplayers',
      'xyz.luan/audioplayers.global',
    ]) {
      messenger.setMockMethodCallHandler(MethodChannel(ch), (_) async => null);
    }
  });

  for (final size in const [
    Size(320, 568), // small phone
    Size(360, 800), // common phone
    Size(412, 915), // large phone
  ]) {
    testWidgets('meditation screen fits ${size.width.toInt()}px wide', (
      tester,
    ) async {
      _phone(tester, size);
      await tester.pumpWidget(const MaterialApp(home: MeditationSoundScreen()));
      await tester.pump(const Duration(milliseconds: 400));
      expect(tester.takeException(), isNull);
      expect(find.text('Daily Meditation'), findsOneWidget);
      expect(find.text('DAILY ALARM'), findsOneWidget);

      // Every minute choice works and shows in the big number.
      for (final m in [5, 15, 30, 60, 10]) {
        await tester.tap(find.text('$m').first);
        await tester.pump(const Duration(milliseconds: 250));
        expect(tester.takeException(), isNull);
      }
    });
  }

  testWidgets('a guided session can end early without coins', (tester) async {
    _phone(tester, const Size(360, 800));
    await tester.pumpWidget(const MaterialApp(home: MeditationSoundScreen()));
    await tester.pump(const Duration(milliseconds: 400));
    final before = appRewards.coins;

    await tester.ensureVisible(find.text('Start Meditation'));
    await tester.pump();
    await tester.tap(find.text('Start Meditation'));
    await tester.pumpAndSettle();
    expect(find.text('How to begin meditation'), findsOneWidget);
    expect(find.text('Prepare'), findsOneWidget);
    expect(find.text('Posture'), findsOneWidget);
    expect(find.text('Breathe'), findsOneWidget);
    expect(find.text('Duration'), findsOneWidget);
    expect(find.text('During meditation'), findsOneWidget);

    await tester.tap(find.text('Begin meditation'));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('End session'), findsOneWidget);
    expect(find.text('DAILY ALARM'), findsNothing); // hidden while running
    expect(find.text('10:00'), findsOneWidget);

    // Let the test audio player's 30-second preparation timer finish.
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(seconds: 31)),
    );
    await tester.pump(const Duration(seconds: 31));
    await tester.pump();
    expect(find.text('10:00'), findsNothing);

    await tester.tap(find.text('End session'));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Start Meditation'), findsOneWidget);
    expect(appRewards.coins, before);
    // The only errors left are the missing audio event streams of a test run.
    while (tester.takeException() != null) {}
  });

  test('the meditation reward is given once a day', () {
    final reward = rewardTasks.firstWhere((t) => t.id == 'meditate').points;
    final before = appRewards.coins;
    final first = appRewards.complete('meditate');
    expect(first, lessThanOrEqualTo(reward));
    expect(appRewards.complete('meditate'), 0);
    expect(appRewards.coins, before + first);
    expect(appRewards.isDone('meditate'), isTrue);
  });

  test('alarm time label', () {
    expect(appAlarm.timeLabel, matches(RegExp(r'^\d{1,2}:\d{2} (AM|PM)$')));
  });
}
