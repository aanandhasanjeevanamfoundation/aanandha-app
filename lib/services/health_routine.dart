import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// One thing to do for the "Activity" part of the daily routine.
class HealthActivity {
  const HealthActivity(this.id, this.time, this.title, this.text);

  final String id, time, title, text;
}

/// Today's health routine: glasses of water, meals eaten and activities done.
/// Saved on the phone; every new day starts empty. (Meditation is recorded by
/// the rewards service, when a session is finished.)
class HealthRoutine extends ChangeNotifier {
  static const waterGoal = 8;
  static const mealCount = 3;

  static const activities = [
    HealthActivity(
      'walk_morning',
      '6:30 AM',
      'Walking routine',
      'Ticked by itself when you reach the step goal of today.',
    ),
    HealthActivity(
      'walk_lunch',
      '1:45 PM',
      'Walk after lunch',
      '10 minutes of slow walking helps digestion.',
    ),
    HealthActivity(
      'walk_dinner',
      '8:15 PM',
      'Walk after dinner',
      'A relaxed 10 minute walk.',
    ),
  ];

  /// The step goal until the member sets their own.
  static const defaultWalkGoal = 5000;

  /// The activity that the walking routine ticks.
  static const walkId = 'walk_morning';

  /// An average step, to turn steps into distance. An estimate.
  static const metresPerStep = 0.7;

  /// Steps walked today.
  int steps = 0;

  /// Steps of the last days (day key -> steps), kept for the daily list.
  final stepHistory = <String, int>{};

  Future<void> _saveHistory() async {
    stepHistory[_day] = steps;
    // Only the last five weeks are kept.
    final keys = stepHistory.keys.toList();
    if (keys.length > 35) {
      final old = keys.take(keys.length - 35).toList();
      old.forEach(stepHistory.remove);
    }
    await _prefs?.setStringList('walk_history', [
      for (final e in stepHistory.entries) '${e.key}|${e.value}',
    ]);
  }

  // The phone's step counter at the last reading, and the day it was read.
  int? _counter;
  String? _counterDay;

  /// The days (see [dayKey]) on which the walk was completed.
  final walkedDays = <String>{};

  /// The daily step goal the member set (null: the plan of the day).
  int? customGoal;

  int get walkGoalSteps => customGoal ?? defaultWalkGoal;

  /// Saves the member's own daily step goal.
  Future<void> setWalkGoal(int goal) async {
    customGoal = goal;
    final prefs = _prefs ??= await SharedPreferences.getInstance();
    await prefs.setInt('walk_goal', goal);
    notifyListeners();
    await checkWalk();
  }

  bool get walkDone => steps >= walkGoalSteps;

  /// Glasses of water drunk today.
  int water = 0;

  /// Meals eaten today (0 Morning, 1 Afternoon, 2 Evening).
  final meals = <int>{};

  /// Ids of the [activities] done today.
  final moved = <String>{};

  var _day = '';
  SharedPreferences? _prefs;

  static String dayKey(DateTime d) => '${d.year}-${d.month}-${d.day}';

  bool get waterDone => water >= waterGoal;
  bool get mealsDone => meals.length >= mealCount;
  bool get activityDone => moved.length >= activities.length;

  /// Reads today's routine. Does nothing when it is already loaded, so it can be
  /// called whenever the date may have changed.
  Future<void> load() async {
    final today = dayKey(DateTime.now());
    if (today == _day) return;
    try {
      final prefs = _prefs ??= await SharedPreferences.getInstance();
      await _eraseOldDays(prefs, today);
      customGoal = prefs.getInt('walk_goal');
      water = prefs.getInt('routine_water_$today') ?? 0;
      waterTimes
        ..clear()
        ..addAll(
          (prefs.getStringList('routine_water_times_$today') ?? const []).map(
            (m) => DateTime.fromMillisecondsSinceEpoch(int.parse(m)),
          ),
        );
      meals
        ..clear()
        ..addAll(
          (prefs.getStringList('follow_meals_$today') ?? const []).map(
            int.parse,
          ),
        );
      mealTimes.clear();
      for (final s in prefs.getStringList('follow_meal_times_$today') ?? []) {
        final p = s.split(':');
        mealTimes[int.parse(p[0])] = DateTime.fromMillisecondsSinceEpoch(
          int.parse(p[1]),
        );
      }
      moved
        ..clear()
        ..addAll(prefs.getStringList('routine_activity_$today') ?? const []);
      steps = prefs.getInt('routine_steps_$today') ?? 0;
      stepHistory.clear();
      for (final e in prefs.getStringList('walk_history') ?? const <String>[]) {
        final i = e.lastIndexOf('|');
        final n = int.tryParse(e.substring(i + 1));
        if (i > 0 && n != null) stepHistory[e.substring(0, i)] = n;
      }
      _counter = prefs.getInt('routine_counter');
      _counterDay = prefs.getString('routine_counter_day');
      walkedDays
        ..clear()
        ..addAll(prefs.getStringList('routine_walked_days') ?? const []);
      _day = today;
      notifyListeners();
    } catch (_) {
      // Storage not available: the routine is kept only while the app is open.
    }
  }

  /// The least time between two glasses, so the day's glasses cannot be
  /// ticked all at once.
  static const waterGap = Duration(minutes: 30);

  /// When each glass was drunk today, oldest first.
  final waterTimes = <DateTime>[];

  /// How long to wait before the next glass, or null when one can be drunk now.
  Duration? get waterWait {
    if (waterTimes.isEmpty) return null;
    final left = waterGap - DateTime.now().difference(waterTimes.last);
    return left > Duration.zero ? left : null;
  }

  /// Notes one glass drunk now. Does nothing when the goal is reached or the
  /// wait since the last glass is not over. Returns whether it was counted.
  Future<bool> drinkWater() async {
    await load();
    if (water >= waterGoal || waterWait != null) return false;
    water++;
    waterTimes.add(DateTime.now());
    notifyListeners();
    await _saveWater();
    return true;
  }

  /// Takes back the last glass (a tap by mistake).
  Future<void> undoWater() async {
    await load();
    if (water == 0) return;
    water--;
    if (waterTimes.isNotEmpty) waterTimes.removeLast();
    notifyListeners();
    await _saveWater();
  }

  Future<void> _saveWater() async {
    await _prefs?.setInt('routine_water_$_day', water);
    await _prefs?.setStringList('routine_water_times_$_day', [
      for (final t in waterTimes) '${t.millisecondsSinceEpoch}',
    ]);
  }

  /// The hours in which each meal can be ticked: Morning 8 to 9 AM, Afternoon
  /// 1 to 3 PM, Evening 8 to 9 PM. Before and after that the
  /// meal is off, so it cannot be ticked at another time.
  static const mealStartHours = [8, 13, 20];
  static const mealEndHours = [9, 15, 21];

  /// When each meal ticked today was ticked.
  final mealTimes = <int, DateTime>{};

  /// Whether it is now the time of [meal], so that it can be ticked.
  bool mealOpen(int meal) {
    final h = DateTime.now().hour;
    return h >= mealStartHours[meal] && h < mealEndHours[meal];
  }

  /// Whether the time of [meal] is over for today.
  bool mealOver(int meal) => DateTime.now().hour >= mealEndHours[meal];

  /// Ticks a meal, or takes the tick back. A meal outside its time cannot be
  /// ticked: returns false then.
  Future<bool> toggleMeal(int meal) async {
    await load();
    if (meals.remove(meal)) {
      mealTimes.remove(meal);
    } else {
      if (!mealOpen(meal)) return false;
      meals.add(meal);
      mealTimes[meal] = DateTime.now();
    }
    notifyListeners();
    await _prefs?.setStringList('follow_meals_$_day', [
      for (final m in meals) '$m',
    ]);
    await _prefs?.setStringList('follow_meal_times_$_day', [
      for (final e in mealTimes.entries)
        '${e.key}:${e.value.millisecondsSinceEpoch}',
    ]);
    return true;
  }

  Future<void> toggleActivity(String id) async {
    await load();
    if (!moved.remove(id)) moved.add(id);
    if (id == walkId) await _markWalkDay(moved.contains(id));
    notifyListeners();
    await _prefs?.setStringList('routine_activity_$_day', moved.toList());
  }

  /// A reading of the phone's step counter, which counts all steps since the
  /// phone started. The difference from the last reading of today is added, so
  /// steps walked while the app was closed count too. The first reading of a day
  /// is only the starting point.
  ///
  /// With [count] false (tracking is OFF) the reading only moves the starting
  /// point, so steps walked while tracking was off are never added.
  Future<void> stepReading(int total, {bool count = true}) async {
    await load();
    final last = _counter;
    // The steps this reading adds, less the ones already shown live.
    var walked = 0;
    if (count && last != null && _counterDay == _day) {
      // A smaller number: the phone was restarted and counts from zero again.
      final delta = total >= last ? total - last : total;
      walked = delta - _livePending;
    }
    _livePending = 0;
    _counter = total;
    _counterDay = _day;
    steps = (steps + walked).clamp(0, 1 << 30);
    if (walked != 0) notifyListeners();
    await _prefs?.setInt('routine_counter', total);
    await _prefs?.setString('routine_counter_day', _day);
    await _prefs?.setInt('routine_steps_$_day', steps);
    if (walked != 0) await _saveHistory();
    await checkWalk();
  }

  // Steps shown live (one by one) that the step counter has not confirmed yet.
  int _livePending = 0;

  /// One step has just been taken (the phone's step detector): it shows at
  /// once. The step counter reading that follows corrects any difference, so
  /// no step is counted twice.
  void liveStep() {
    if (_day.isEmpty) return;
    steps++;
    _livePending++;
    notifyListeners();
  }

  /// Ticks the walking routine once today's goal has been walked.
  Future<void> checkWalk() async {
    if (!walkDone || moved.contains(walkId)) return;
    await toggleActivity(walkId);
  }

  Future<void> _markWalkDay(bool done) async {
    done ? walkedDays.add(_day) : walkedDays.remove(_day);
    // Only the last few weeks are worth keeping.
    final keep = walkedDays.toList();
    if (keep.length > 31) keep.removeRange(0, keep.length - 31);
    await _prefs?.setStringList('routine_walked_days', keep);
  }

  /// Erases the data of every earlier day, and any meal photo an older version
  /// of the app saved.
  Future<void> _eraseOldDays(SharedPreferences prefs, String today) async {
    const daily = [
      'follow_meals_',
      'follow_meal_times_',
      'routine_water_',
      'routine_activity_',
      'routine_steps_',
      // Left by the walk timer that the step counter replaced.
      'routine_walk_',
      'routine_walkstart_',
    ];
    for (final key in prefs.getKeys().toList()) {
      if (key.startsWith('follow_photo_')) {
        final path = prefs.getString(key);
        if (path != null && !kIsWeb) {
          try {
            await File(path).delete();
          } catch (_) {}
        }
        await prefs.remove(key);
      } else if (daily.any(key.startsWith) && !key.endsWith('_$today')) {
        await prefs.remove(key);
      }
    }
    if (kIsWeb) return;
    try {
      final dir = await getApplicationDocumentsDirectory();
      for (final f in dir.listSync()) {
        final name = f.path.split(RegExp(r'[\\/]')).last;
        if (name.startsWith('meal_')) await f.delete();
      }
    } catch (_) {}
  }
}

final healthRoutine = HealthRoutine();
