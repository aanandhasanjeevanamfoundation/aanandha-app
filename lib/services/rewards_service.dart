import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'api_service.dart';
import 'auth_service.dart';

class RewardTask {
  const RewardTask(this.id, this.label, this.points);

  final String id, label;
  final double points;
}

/// One line of the coin history: when, how many coins (negative when spent)
/// and why.
class CoinEntry {
  const CoinEntry(this.time, this.points, this.label);

  final DateTime time;
  final double points;
  final String label;

  Map<String, dynamic> toJson() => {
    't': time.millisecondsSinceEpoch,
    'p': points,
    'l': label,
  };

  factory CoinEntry.fromJson(Map<String, dynamic> j) => CoinEntry(
    DateTime.fromMillisecondsSinceEpoch((j['t'] as num).toInt()),
    (j['p'] as num).toDouble(),
    j['l'] as String? ?? '',
  );
}

/// One payment the member made for a program.
class PaymentEntry {
  const PaymentEntry(this.time, this.program, this.amount, this.paymentId);

  final DateTime time;
  final String program, paymentId;
  final int amount;

  Map<String, dynamic> toJson() => {
    't': time.millisecondsSinceEpoch,
    'g': program,
    'a': amount,
    'i': paymentId,
  };

  factory PaymentEntry.fromJson(Map<String, dynamic> j) => PaymentEntry(
    DateTime.fromMillisecondsSinceEpoch((j['t'] as num).toInt()),
    j['g'] as String? ?? '',
    (j['a'] as num?)?.toInt() ?? 0,
    j['i'] as String? ?? '',
  );
}

/// Gems for each daily activity, once a day each: the full Zoom class 2, a
/// whole YouTube Short 0.5, meditate & record 1, a fully read article 1
/// (5 minutes on the page and scrolled to the end). Whatever the member does,
/// at most [dailyCoinLimit] gems are added in one day by these activities.
const rewardTasks = <RewardTask>[
  RewardTask('attend', 'Attend\nClass', 2),
  RewardTask('shorts', 'Watch\nShorts', 0.1),
  RewardTask('meditate', 'Meditate\n& Record', 1),
  RewardTask('article', 'Read\nArticle', 1),
];

/// The most gems the daily activities can give in one day.
const dailyCoinLimit = 4.5;

/// Gems for reading a Wisdom quote (once a day): a bonus on top of the daily
/// activities, like the race. It does not count against [dailyCoinLimit].
const wisdomCoins = 1.0;

/// How long a Wisdom quote must stay open to count as read.
const wisdomReadSeconds = 10;

/// 2 -> "2", 0.5 -> "0.5": gems without a useless ".0".
String gems(num v) =>
    v == v.roundToDouble() ? v.toInt().toString() : v.toStringAsFixed(1);

/// Coins for joining the daily Race Club race (once a day). It is a bonus on
/// top of the daily activities: it does not count against [dailyCoinLimit] and
/// it is not one of the activities a journey day needs.
const raceJoinCoins = 1;

/// Coins, daily streak, today's activities and registered programs, saved on
/// the device. Tasks reset every day; the streak grows when the member earns
/// something on consecutive days.
class AppRewards extends ChangeNotifier {
  double coins = 0;
  int streak = 0;
  int classesAttended = 0;
  final Set<String> doneToday = {};
  final Set<String> registered = {};

  /// When the member registered for each program, and which are finished.
  final Map<String, int> _registeredAt = {};
  final Set<String> completedPrograms = {};

  /// Coins the daily activities gave today (resets with the tasks).
  double _dailyTaskCoins = 0;

  String _lastActive = '';
  String _tasksDay = '';
  SharedPreferences? _prefs;

  /// Coins earned on each day (key "year-month-day"), for the weekly graph.
  final Map<String, double> _daily = {};

  /// Days the daily class was attended (same key format), for the week dots.
  final Set<String> _attendedDays = {};

  /// Which daily activities were done on each day (key -> task ids).
  final Map<String, Set<String>> _practiceDays = {};

  /// Days the member joined the daily Race Club race (same key format).
  final Set<String> _raceDays = {};

  /// Days a Wisdom quote was read (same key format).
  final Set<String> _wisdomDays = {};

  /// Has today's Wisdom reading already given its gems?
  bool get wisdomReadToday => _wisdomDays.contains(_today);

  /// A Wisdom quote was read for [wisdomReadSeconds]. Gives [wisdomCoins] once
  /// a day. Returns the gems added, or 0 when today's was already counted.
  double completeWisdom() {
    if (_wisdomDays.contains(_today)) return 0;
    _wisdomDays.add(_today);
    coins += wisdomCoins;
    _log(wisdomCoins, 'Read Wisdom');
    _save();
    scheduleMicrotask(notifyListeners);
    return wisdomCoins;
  }

  /// Has today's race already given its coins?
  bool get raceJoinedToday => _raceDays.contains(_today);

  /// Joining the daily race gives [raceJoinCoins] once a day. Returns the coins
  /// added, or 0 when today's race was already counted.
  int joinDailyRace() {
    if (_raceDays.contains(_today)) return 0;
    _raceDays.add(_today);
    coins += raceJoinCoins;
    _log(raceJoinCoins.toDouble(), 'Joined the daily race');
    _save();
    scheduleMicrotask(notifyListeners);
    return raceJoinCoins;
  }

  Timer? _syncTimer;

  /// Race Club gifts (received minus sent) that are already part of [coins].
  int _clubNet = 0;

  /// The member's coins without the Race Club gifts.
  double get ownCoins => coins - _clubNet;

  /// Takes over the gifts total that the Race Club server holds.
  void applyClubNet(int net) {
    final own = ownCoins;
    final double total = own + net < 0 ? 0 : own + net;
    final change = total - coins;
    if (change == 0) return;
    coins = total;
    _clubNet = (total - own).round();
    _log(change, change > 0 ? 'Gift received' : 'Gift sent');
    _save();
    scheduleMicrotask(notifyListeners);
  }

  /// Every coin added or spent, newest first (the last [_maxHistory]).
  final List<CoinEntry> history = [];
  static const _maxHistory = 80;

  /// Articles that already counted for the daily "Read Article" activity. An
  /// article counts once: another day needs a new article.
  final Set<String> readArticles = {};

  bool hasReadArticle(String title) => readArticles.contains(title);

  /// Counts [title] for today's "Read Article" activity. Returns the coins
  /// earned, or null when this article was already counted on another day.
  double? completeArticle(String title) {
    if (readArticles.contains(title)) return null;
    // Today's activity is already done: this article stays free for later.
    if (isDone('article')) return 0;
    readArticles.add(title);
    return complete('article');
  }

  /// The breathing session of the Day 5 milestone was finished. Until then the
  /// journey stops at Day 5, whatever the daily practice.
  bool breathingDone = false;

  static const breathingStopDay = 5;

  /// The first day of the current journey; null counts every finished day.
  DateTime? _journeyStart;

  /// Starts the journey again from Day 1. Gems, streak and the calendar stay.
  /// When today is already finished, the new journey starts tomorrow.
  void startNewJourney() {
    final now = DateTime.now();
    _journeyStart = DateTime(
      now.year,
      now.month,
      now.day + (practicedOn(now) ? 1 : 0),
    );
    breathingDone = false;
    _save();
    scheduleMicrotask(notifyListeners);
  }

  /// Journey days that count: stops at the breathing milestone until the
  /// breathing session has been completed.
  int get journeyProgress {
    final days = practiceRun().length;
    return breathingDone ? days : days.clamp(0, breathingStopDay);
  }

  void completeBreathing() {
    if (breathingDone) return;
    breathingDone = true;
    _save();
    scheduleMicrotask(notifyListeners);
  }

  /// Every payment made for a program, newest first.
  final List<PaymentEntry> payments = [];

  /// A member is someone who has joined at least one program.
  bool get isMember => registered.isNotEmpty;

  /// When the member joined their first program (null for a non-member).
  DateTime? get memberSince {
    if (_registeredAt.isEmpty) return null;
    final first = _registeredAt.values.reduce((a, b) => a < b ? a : b);
    return DateTime.fromMillisecondsSinceEpoch(first);
  }

  /// Records a verified payment for [program].
  void addPayment(String program, int amount, String paymentId) {
    payments.insert(
      0,
      PaymentEntry(DateTime.now(), program, amount, paymentId),
    );
    _save();
    scheduleMicrotask(notifyListeners);
  }

  /// Coins that pay for one program instead of the fee.
  static const redeemCoins = 1000;

  /// The class the member joined: when it runs and when they joined.
  DateTime? _classStartsAt;
  DateTime? _classJoinedAt;
  DateTime? _classEndsAt;

  /// Time spent back in this app, not in the class, while the class was on.
  Duration _awayFromClass = Duration.zero;

  /// Since when this app has been on screen (null while it is not).
  DateTime? _shownSince = DateTime.now();

  /// A member who joins later than this after the start gets no coins.
  static const joinGrace = Duration(minutes: 10);

  /// More time than this back in the app during the class means they left it.
  static const maxAway = Duration(minutes: 10);

  bool get classJoined => _classJoinedAt != null;

  /// Streak target shown by the progress ring: one week of classes.
  static const weeklyGoal = 6;

  /// The daily class runs Monday to Saturday (DateTime.monday = 1). There is
  /// no class on Sunday, so Sunday never breaks the streak.
  static const classWeekdays = {1, 2, 3, 4, 5, 6};

  static bool isClassDay(DateTime d) => classWeekdays.contains(d.weekday);

  /// How many class days (not Sundays) were missed between the day [lastKey]
  /// and today, not counting either of them. Null when there is no last day.
  static int? _missedClassDays(String lastKey) {
    final parts = lastKey.split('-');
    if (parts.length != 3) return null;
    final last = DateTime(
      int.parse(parts[0]),
      int.parse(parts[1]),
      int.parse(parts[2]),
    );
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    var missed = 0;
    for (
      var d = last.add(const Duration(days: 1));
      d.isBefore(today);
      d = d.add(const Duration(days: 1))
    ) {
      if (isClassDay(d)) missed++;
    }
    return missed;
  }

  /// One missed class day is forgiven; two in a row end the streak.
  static const graceDays = 1;

  /// Does a streak last on [lastKey] without breaking?
  static bool _streakAlive(String lastKey) {
    final missed = _missedClassDays(lastKey);
    return missed != null && missed <= graceDays;
  }

  static String _key(DateTime d) => '${d.year}-${d.month}-${d.day}';

  static String get _today => _key(DateTime.now());

  /// The streak as it stands right now: it drops to 0 as soon as two class
  /// days in a row were missed, even if the app was open the whole time.
  int get currentStreak =>
      (_lastActive == _today || _streakAlive(_lastActive)) ? streak : 0;

  /// The daily tasks start fresh on a new day, even when the app was never
  /// closed (left open overnight, or opened again from the background).
  /// Without this, yesterday's finished tasks would block today's coins.
  void _rollDay() {
    final today = _today;
    if (_tasksDay == today) return;
    _tasksDay = today;
    doneToday.clear();
    _dailyTaskCoins = 0;
  }

  bool isDone(String id) {
    _rollDay();
    return doneToday.contains(id);
  }

  bool isRegistered(String title) => registered.contains(title);

  Future<void> load() async {
    try {
      final p = _prefs = await SharedPreferences.getInstance();
      coins = (p.get('coins') as num?)?.toDouble() ?? 0;
      _clubNet = p.getInt('clubNet') ?? 0;
      streak = p.getInt('streak') ?? 0;
      classesAttended = p.getInt('classes') ?? 0;
      _lastActive = p.getString('lastActive') ?? '';
      _tasksDay = p.getString('tasksDay') ?? '';
      registered.addAll(p.getStringList('registered') ?? const []);
      completedPrograms.addAll(
        p.getStringList('completedPrograms') ?? const [],
      );
      final reg = p.getString('registeredAt');
      if (reg != null) {
        final map = jsonDecode(reg) as Map<String, dynamic>;
        _registeredAt.addAll(
          map.map((k, v) => MapEntry(k, (v as num).toInt())),
        );
      }
      // Programs registered before dates were saved start counting now.
      for (final t in registered) {
        _registeredAt.putIfAbsent(
          t,
          () => DateTime.now().millisecondsSinceEpoch,
        );
      }
      final daily = p.getString('coinDaily');
      if (daily != null) {
        final map = jsonDecode(daily) as Map<String, dynamic>;
        _daily.addAll(map.map((k, v) => MapEntry(k, (v as num).toDouble())));
      }
      _attendedDays.addAll(p.getStringList('attendedDays') ?? const []);
      _raceDays.addAll(p.getStringList('raceDays') ?? const []);
      _wisdomDays.addAll(p.getStringList('wisdomDays') ?? const []);
      final pd = p.getString('practiceDays');
      if (pd != null) {
        (jsonDecode(pd) as Map<String, dynamic>).forEach(
          (k, v) =>
              _practiceDays[k] = {for (final t in v as List<dynamic>) '$t'},
        );
      }
      final hist = p.getString('coinHistory');
      if (hist != null) {
        history.addAll([
          for (final j in jsonDecode(hist) as List<dynamic>)
            CoinEntry.fromJson(j as Map<String, dynamic>),
        ]);
      }
      breathingDone = p.getBool('breathingDone') ?? false;
      _journeyStart = DateTime.tryParse(p.getString('journeyStart') ?? '');
      readArticles.addAll(p.getStringList('readArticles') ?? const []);
      _paidShorts.addAll(p.getStringList('paidShorts') ?? const []);
      final pays = p.getString('payments');
      if (pays != null) {
        payments.addAll([
          for (final j in jsonDecode(pays) as List<dynamic>)
            PaymentEntry.fromJson(j as Map<String, dynamic>),
        ]);
      }
      final starts = p.getInt('classStartsAt');
      final joined = p.getInt('classJoinedAt');
      final ends = p.getInt('classEndsAt');
      if (starts != null && joined != null && ends != null) {
        _classStartsAt = DateTime.fromMillisecondsSinceEpoch(starts);
        _classJoinedAt = DateTime.fromMillisecondsSinceEpoch(joined);
        _classEndsAt = DateTime.fromMillisecondsSinceEpoch(ends);
        _awayFromClass = Duration(seconds: p.getInt('classAwaySeconds') ?? 0);
      }
      if (_tasksDay == _today) {
        doneToday.addAll(p.getStringList('doneToday') ?? const []);
        _dailyTaskCoins = (p.get('dailyTaskCoins') as num?)?.toDouble() ?? 0;
      }
      // Two missed class days in a row break the streak.
      if (_lastActive != _today && !_streakAlive(_lastActive)) streak = 0;
      notifyListeners();
    } catch (_) {
      // Fall back to defaults if storage is unavailable.
    }
  }

  /// Shorts already paid for today, as "day|video id".
  final Set<String> _paidShorts = {};

  /// Gems are counted to two places, so 0.1 + 0.2 shows as 0.3.
  static double _round(double v) => (v * 100).round() / 100;

  /// A Short watched to the end: 0.1 gems for every different Short, within the
  /// daily limit. The first one of the day also completes "Watch Shorts".
  double watchShort(String videoId) {
    _rollDay();
    final key = '$_today|$videoId';
    if (_paidShorts.contains(key)) return 0;
    _paidShorts.removeWhere((k) => !k.startsWith('$_today|'));
    _paidShorts.add(key);
    if (!isDone('shorts')) return complete('shorts');
    final task = rewardTasks.firstWhere((t) => t.id == 'shorts');
    final points = _round(task.points.clamp(0, _room).toDouble());
    if (points > 0) {
      coins = _round(coins + points);
      _daily[_today] = _round((_daily[_today] ?? 0) + points);
      _log(points, 'Watched a Short');
    }
    _save();
    scheduleMicrotask(notifyListeners);
    return points;
  }

  /// Awards the task's coins once per day. Returns the coins earned, or 0 if
  /// it was already done today.
  double complete(String id) {
    _rollDay();
    if (doneToday.contains(id)) return 0;
    final task = rewardTasks.firstWhere((t) => t.id == id);
    doneToday.add(id);
    (_practiceDays[_today] ??= {}).add(id);
    var points = task.points;
    var label = task.label.replaceAll('\n', ' ');
    // The streak counts only days the daily class was attended, and every
    // extra day in a row adds bonus coins to that day's class.
    if (id == 'attend') {
      classesAttended++;
      _attendedDays.add(_today);
      if (_lastActive != _today) {
        streak = _streakAlive(_lastActive) ? streak + 1 : 1;
        _lastActive = _today;
      }
      final bonus = streakBonus(streak);
      points += bonus;
      label = bonus > 0
          ? '$label: day $streak streak (+$bonus bonus)'
          : '$label: day $streak streak';
    }
    // Never more than the daily limit in one day, whatever the member does.
    points = _round(points.clamp(0, _room).toDouble());
    _dailyTaskCoins += points;
    coins = _round(coins + points);
    _daily[_today] = _round((_daily[_today] ?? 0) + points);
    _log(points, label);
    final earnedPoints = points;
    _save();
    // Callers may be inside a build, so notify after it finishes.
    scheduleMicrotask(notifyListeners);
    return earnedPoints;
  }

  /// Extra coins for attending the class on the [days]th day in a row:
  /// 2 more for every day after the first, up to 10.
  static int streakBonus(int days) => 0;

  /// Remembers that the member joined the class. No coins yet: they are added
  /// by [checkClassAttendance] after the class has ended.
  /// Returns false when it is too late to get coins for this class.
  bool recordClassJoin(DateTime startsAt, DateTime endsAt, [DateTime? at]) {
    if (isDone('attend') || _classJoinedAt != null) return true;
    final now = at ?? DateTime.now();
    if (now.isAfter(startsAt.add(joinGrace)) || !now.isBefore(endsAt)) {
      return false;
    }
    _classStartsAt = startsAt;
    _classJoinedAt = now;
    _classEndsAt = endsAt;
    _awayFromClass = Duration.zero;
    _save();
    scheduleMicrotask(notifyListeners);
    return true;
  }

  /// The app came to the screen.
  void appShown([DateTime? at]) => _shownSince ??= at ?? DateTime.now();

  /// The app left the screen (the member went to Zoom or elsewhere).
  void appHidden([DateTime? at]) {
    _awayFromClass += _shownDuringClass(at ?? DateTime.now());
    _shownSince = null;
    if (classJoined) _save();
  }

  /// How long the app has now been on screen while the joined class was on.
  Duration _shownDuringClass(DateTime now) {
    final since = _shownSince;
    final starts = _classStartsAt;
    final joined = _classJoinedAt;
    final ends = _classEndsAt;
    if (since == null || starts == null || joined == null || ends == null) {
      return Duration.zero;
    }
    var from = since;
    if (from.isBefore(starts)) from = starts;
    if (from.isBefore(joined)) from = joined;
    final to = now.isBefore(ends) ? now : ends;
    return to.isAfter(from) ? to.difference(from) : Duration.zero;
  }

  /// Adds the attendance coins once the joined class has ended, unless the
  /// member left it: more than [maxAway] back in this app while it was on.
  /// Returns the coins earned (0 if nothing was due). Call it when the app
  /// opens and on a timer while it is open.
  double checkClassAttendance([DateTime? at]) {
    final ends = _classEndsAt;
    if (_classJoinedAt == null || ends == null) return 0;
    final now = at ?? DateTime.now();
    final left = _awayFromClass + _shownDuringClass(now) > maxAway;
    if (!left && now.isBefore(ends)) return 0;
    _classStartsAt = _classJoinedAt = _classEndsAt = null;
    _awayFromClass = Duration.zero;
    // Coins count for the day of the class, so a later day is too late.
    if (left || _key(now) != _key(ends)) {
      _save();
      scheduleMicrotask(notifyListeners);
      return 0;
    }
    return complete('attend');
  }

  /// True once the daily activities have given the full [dailyCoinLimit].
  bool get dailyLimitReached => coinsToday >= dailyCoinLimit;

  /// Coins that can still be added today before the daily limit.
  double get _room =>
      (dailyCoinLimit - coinsToday).clamp(0, dailyCoinLimit).toDouble();

  /// Coins earned today.
  double get coinsToday => _daily[_today] ?? 0;

  /// For Monday to Saturday of this week: was the class attended that day?
  List<bool> weekAttendance() {
    final now = DateTime.now();
    final monday = DateTime(
      now.year,
      now.month,
      now.day,
    ).subtract(Duration(days: now.weekday - 1));
    return [
      for (var i = 0; i < classWeekdays.length; i++)
        _attendedDays.contains(_key(monday.add(Duration(days: i)))),
    ];
  }

  /// Coins earned on each class day (Monday to Saturday) of this week.
  /// Days that have not come yet are 0.
  List<double> coinsThisWeek() {
    final now = DateTime.now();
    final monday = DateTime(
      now.year,
      now.month,
      now.day,
    ).subtract(Duration(days: now.weekday - 1));
    return [
      for (var i = 0; i < classWeekdays.length; i++)
        _daily[_key(monday.add(Duration(days: i)))] ?? 0.0,
    ];
  }

  /// Registers for a program. Returns false if already registered. The
  /// coins come later, when the program has actually been completed.
  bool register(String title) {
    if (!registered.add(title)) return false;
    _registeredAt[title] = DateTime.now().millisecondsSinceEpoch;
    _save();
    scheduleMicrotask(notifyListeners);
    return true;
  }

  static const programCoins = 20.0;

  /// The day of a registered program the member is on (1 on the day of
  /// registering), or null when not registered.
  int? programDay(String title) {
    final at = _registeredAt[title];
    if (at == null || !registered.contains(title)) return null;
    final start = DateTime.fromMillisecondsSinceEpoch(at);
    final from = DateTime(start.year, start.month, start.day);
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day).difference(from).inDays + 1;
  }

  /// A program is completed once its weeks have passed since registering.
  /// Adds the coins for each newly completed program and returns the total.
  double checkProgramCompletion(int Function(String title) weeksOf) {
    _rollDay();
    var earned = 0.0;
    final now = DateTime.now();
    for (final title in registered) {
      if (completedPrograms.contains(title)) continue;
      final at = _registeredAt[title];
      if (at == null) continue;
      final due = DateTime.fromMillisecondsSinceEpoch(at)
          .add(Duration(days: weeksOf(title) * 7));
      if (now.isBefore(due)) continue;
      // Stays pending until a day with room left, so the coins are not lost.
      final give = programCoins.clamp(0, _room - earned).toDouble();
      if (give <= 0) continue;
      completedPrograms.add(title);
      earned += give;
      _log(give, 'Completed program: $title');
    }
    if (earned > 0) {
      coins += earned;
      doneToday.add('program');
      _daily[_today] = (_daily[_today] ?? 0) + earned;
      _save();
      scheduleMicrotask(notifyListeners);
    }
    return earned;
  }

  void _log(double points, String label) {
    history.insert(0, CoinEntry(DateTime.now(), points, label));
    if (history.length > _maxHistory) {
      history.removeRange(_maxHistory, history.length);
    }
  }

  /// Was any daily practice done on [day] (attend the class, watch shorts,
  /// meditate and record, read an article)?
  /// A journey day counts only when ALL the daily activities were done.
  bool practicedOn(DateTime day) {
    final done = _practiceDays[_key(day)] ?? const <String>{};
    return rewardTasks.every((t) => done.contains(t.id));
  }

  /// Every journey day the member finished, oldest first. A missed day never
  /// resets the journey: it simply continues from where the member stopped,
  /// one finished day at a time.
  List<DateTime> practiceRun() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final start = _journeyStart;
    return [
      for (final d in _practiceDates())
        if (!d.isAfter(today) &&
            (start == null || !d.isBefore(start)) &&
            practicedOn(d))
          d,
    ];
  }

  /// Every day with any practice saved, oldest first.
  List<DateTime> _practiceDates() => [
    for (final k in _practiceDays.keys) DateTime.parse(_isoDay(k)),
  ]..sort();

  /// Was the daily class attended on [day]?
  bool attendedOn(DateTime day) => _attendedDays.contains(_key(day));

  /// Share of the class days (Monday to Saturday) of the last [days] days,
  /// up to today, that the member attended, from 0 to 1.
  double attendanceShare({int days = 30}) {
    final today = DateTime.now();
    var classDays = 0;
    var attended = 0;
    for (var i = 0; i < days; i++) {
      final d = today.subtract(Duration(days: i));
      if (!isClassDay(d)) continue;
      classDays++;
      if (attendedOn(d)) attended++;
    }
    return classDays == 0 ? 0 : attended / classDays;
  }

  /// True when there are enough coins to join a program with them.
  bool get canRedeem => coins >= redeemCoins;

  /// Joins a paid program using [redeemCoins]. Returns false when the coins
  /// are not enough or the member is already registered.
  bool redeemProgram(String title) {
    if (coins < redeemCoins || registered.contains(title)) return false;
    coins -= redeemCoins;
    _log(-redeemCoins.toDouble(), 'Joined program with gems: $title');
    registered.add(title);
    _registeredAt[title] = DateTime.now().millisecondsSinceEpoch;
    _save();
    scheduleMicrotask(notifyListeners);
    return true;
  }

  /// Sends a copy of the coins, daily activities and progress to the server so
  /// the team's dashboard can show them. Waits a few seconds so quick changes
  /// go together; silently skipped when not signed in or offline.
  void _scheduleSync() {
    _syncTimer?.cancel();
    _syncTimer = Timer(const Duration(seconds: 4), () async {
      final token = appAuth.token;
      if (token == null) return;
      try {
        await ApiService.postJson('/progress/sync', {
          'coins': coins,
          'streak': currentStreak,
          'classes': classesAttended,
          'registered': registered.length,
          'completed': completedPrograms.length,
          // The server takes 60 days at a time: send the newest ones.
          'days': [
            for (final d in _practiceDates().reversed.take(60))
              {
                'day': _isoDay(_key(d)),
                'tasks': _practiceDays[_key(d)]!.toList(),
                'coins': _daily[_key(d)] ?? 0,
              },
          ],
          'history': [for (final e in history.take(60)) e.toJson()],
        }, token: token);
      } catch (_) {
        // Offline: the next change sends it again.
      }
    });
  }

  static String _isoDay(String key) {
    final p = key.split('-');
    return '${p[0]}-${p[1].padLeft(2, '0')}-${p[2].padLeft(2, '0')}';
  }

  void _save() {
    final p = _prefs;
    if (p == null) return;
    _scheduleSync();
    _tasksDay = _today;
    p.setDouble('coins', coins);
    p.setInt('clubNet', _clubNet);
    p.setInt('streak', streak);
    p.setInt('classes', classesAttended);
    p.setString('lastActive', _lastActive);
    p.setString('tasksDay', _tasksDay);
    p.setStringList('doneToday', doneToday.toList());
    p.setDouble('dailyTaskCoins', _dailyTaskCoins);
    p.setStringList('registered', registered.toList());
    p.setStringList('completedPrograms', completedPrograms.toList());
    p.setString('registeredAt', jsonEncode(_registeredAt));
    // Keep only the last two weeks of history.
    final keep = {
      for (var i = 0; i < 14; i++)
        _key(DateTime.now().subtract(Duration(days: i))),
    };
    _daily.removeWhere((k, _) => !keep.contains(k));
    p.setString('coinDaily', jsonEncode(_daily));
    final keepAttended = {
      for (var i = 0; i < 400; i++)
        _key(DateTime.now().subtract(Duration(days: i))),
    };
    _attendedDays.removeWhere((k) => !keepAttended.contains(k));
    p.setStringList('attendedDays', _attendedDays.toList());
    _raceDays.removeWhere((k) => !keepAttended.contains(k));
    p.setStringList('raceDays', _raceDays.toList());
    _wisdomDays.removeWhere((k) => !keepAttended.contains(k));
    p.setStringList('wisdomDays', _wisdomDays.toList());
    // Practice days are never removed: the journey counts every finished day,
    // however many calendar days it took.
    p.setString(
      'practiceDays',
      jsonEncode({
        for (final e in _practiceDays.entries) e.key: e.value.toList(),
      }),
    );
    p.setString(
      'coinHistory',
      jsonEncode([for (final e in history) e.toJson()]),
    );
    p.setBool('breathingDone', breathingDone);
    final journeyStart = _journeyStart;
    if (journeyStart != null) {
      p.setString('journeyStart', journeyStart.toIso8601String());
    }
    p.setStringList('readArticles', readArticles.toList());
    p.setStringList('paidShorts', _paidShorts.toList());
    p.setString('payments', jsonEncode([for (final e in payments) e.toJson()]));
    final starts = _classStartsAt;
    final joined = _classJoinedAt;
    final ends = _classEndsAt;
    if (starts == null || joined == null || ends == null) {
      p.remove('classStartsAt');
      p.remove('classJoinedAt');
      p.remove('classEndsAt');
      p.remove('classAwaySeconds');
    } else {
      p.setInt('classStartsAt', starts.millisecondsSinceEpoch);
      p.setInt('classJoinedAt', joined.millisecondsSinceEpoch);
      p.setInt('classEndsAt', ends.millisecondsSinceEpoch);
      p.setInt('classAwaySeconds', _awayFromClass.inSeconds);
    }
  }
}

final appRewards = AppRewards();
