import 'dart:convert';

import 'package:as_foundation_app/services/rewards_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('finished days older than 400 calendar days still count', () async {
    final now = DateTime.now();
    // Every second day finished: 365 journey days over 730 calendar days.
    final days = <String, List<String>>{};
    for (var i = 0; i < 365; i++) {
      final d = DateTime(now.year, now.month, now.day - 1 - i * 2);
      days['${d.year}-${d.month}-${d.day}'] = [for (final t in rewardTasks) t.id];
    }
    SharedPreferences.setMockInitialValues({
      'practiceDays': jsonEncode(days),
      'breathingDone': true,
    });

    final rewards = AppRewards();
    await rewards.load();
    expect(rewards.journeyProgress, 365);

    // Saving must not delete the old days.
    rewards.completeWisdom();
    final again = AppRewards();
    await again.load();
    expect(again.journeyProgress, 365);
  });
}
