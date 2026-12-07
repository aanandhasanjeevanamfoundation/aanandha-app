import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:as_foundation_app/services/health_routine.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final now = DateTime.now();
  final today = HealthRoutine.dayKey(now);
  final yesterday = HealthRoutine.dayKey(
    DateTime(now.year, now.month, now.day - 1),
  );

  test('steps are the difference between readings of today', () async {
    SharedPreferences.setMockInitialValues({});
    final routine = HealthRoutine();
    // The first reading is only the starting point.
    await routine.stepReading(5000);
    expect(routine.steps, 0);
    await routine.stepReading(5040);
    await routine.stepReading(5100);
    expect(routine.steps, 100);
    // The phone restarted: its counter starts from zero.
    await routine.stepReading(30);
    expect(routine.steps, 130);

    // Reopening the app keeps the steps and counts what was walked meanwhile.
    final reopened = HealthRoutine();
    await reopened.stepReading(80);
    expect(reopened.steps, 180);
  });

  test('reaching the step goal ticks the routine and the day', () async {
    SharedPreferences.setMockInitialValues({});
    final routine = HealthRoutine();
    await routine.stepReading(100);
    await routine.stepReading(100 + routine.walkGoalSteps - 1);
    expect(routine.walkDone, isFalse);
    expect(routine.moved, isEmpty);
    await routine.stepReading(100 + routine.walkGoalSteps);
    expect(routine.walkDone, isTrue);
    expect(routine.moved, contains(HealthRoutine.walkId));
    expect(routine.walkedDays, contains(today));
  });

  test('a new day starts from zero and keeps the walked day', () async {
    SharedPreferences.setMockInitialValues({
      'routine_water_$yesterday': 8,
      'routine_steps_$yesterday': 3000,
      'routine_counter': 9000,
      'routine_counter_day': yesterday,
      'routine_walked_days': [yesterday],
    });
    final routine = HealthRoutine();
    // Steps between yesterday's last reading and now cannot be split by day.
    await routine.stepReading(9500);
    expect(routine.water, 0);
    expect(routine.steps, 0);
    expect(routine.walkedDays, contains(yesterday));
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getInt('routine_steps_$yesterday'), isNull);
  });
}
