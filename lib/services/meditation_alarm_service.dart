import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../data/health_tips.dart';
import 'error_log_service.dart';
import 'rewards_service.dart';

/// Taps on a notification button while the app is closed need a handler. There
/// is nothing to do: "Stop" only has to take the notification away.
@pragma('vm:entry-point')
void _backgroundTap(NotificationResponse response) {}

/// What an alarm rings with: [kind] is 'app' or 'file'.
typedef AlarmSound = ({String kind, String value, String name});

AlarmSound? _soundFrom(Object? j) {
  if (j is! List || j.length != 3) return null;
  final kind = j[0] as String;
  final value = j[1] as String;
  // Sounds that were taken off the list ring as the Singing Bowl.
  if (kind == 'phone' || value == 'gentle_rain' || value == 'peaceful_pad') {
    return (kind: 'app', value: 'singing_bowl', name: 'Singing Bowl');
  }
  return (kind: kind, value: value, name: j[2] as String);
}

/// One more alarm the member added besides the first one.
class ExtraAlarm {
  ExtraAlarm(
    this.id,
    this.time, {
    this.on = true,
    this.name = '',
    Set<int>? days,
    this.sound,
  }) : days = days ?? {...allDays};

  /// Monday (1) to Sunday (7).
  static const allDays = {1, 2, 3, 4, 5, 6, 7};

  final int id;
  TimeOfDay time;
  bool on;
  String name;

  /// The weekdays it rings on.
  Set<int> days;

  /// Its own music. Null rings with the sound of the first alarm.
  AlarmSound? sound;

  bool get everyDay => days.length == 7;

  Map<String, dynamic> toJson() => {
    'id': id,
    'h': time.hour,
    'm': time.minute,
    'on': on,
    'name': name,
    'days': days.toList(),
    if (sound case final s?) 'sound': [s.kind, s.value, s.name],
  };

  factory ExtraAlarm.fromJson(Map<String, dynamic> j) => ExtraAlarm(
    j['id'] as int,
    TimeOfDay(hour: j['h'] as int, minute: j['m'] as int),
    on: j['on'] as bool,
    name: j['name'] as String? ?? '',
    days: j['days'] == null ? null : {...(j['days'] as List).cast<int>()},
    sound: _soundFrom(j['sound']),
  );
}

/// The daily meditation alarms: a notification with sound at each chosen time,
/// every day, even when the app is closed.
class MeditationAlarm extends ChangeNotifier {
  static const _id = 1001;

  /// The alarm sounds that come with the app: label -> raw resource name
  /// (android/app/src/main/res/raw).
  static const appSounds = {
    'Singing Bowl': 'singing_bowl',
    'Krishna Flute': 'krishna_flute',
    'Krishna Flute 2': 'krishna_flute_2',
  };

  static const _picker = MethodChannel('asf/alarm_sound');

  /// The sound of the meditation alarm: 'app' (one of [appSounds]) or 'file'
  /// (a song the member picked from the phone).
  String soundKind = 'app';
  String soundValue = 'singing_bowl';
  String soundName = 'Singing Bowl';

  /// Android keeps the sound of a channel for good, so every sound gets its
  /// own channel.
  String get _channelId => _channelFor(mainSound);

  /// The sound of the first alarm.
  AlarmSound get mainSound =>
      (kind: soundKind, value: soundValue, name: soundName);

  static const _channelPrefix = 'meditation_alarm_';

  static String _channelFor(AlarmSound s) =>
      '$_channelPrefix${s.kind}_${s.value.hashCode.abs()}';
  static const _testId = 1003;

  static const _payload = 'meditation';

  /// Set by the app: opens the meditation page when the alarm is tapped.
  VoidCallback? onOpenMeditation;

  static const _classPayload = 'live';

  /// Set by the app: opens the live class page when its reminder is tapped.
  VoidCallback? onOpenLive;

  /// Set by the app: opens the class a "New session" notification is about.
  void Function(String title)? onOpenSession;
  static const sessionPayload = 'session:'; // then the class title

  static const _alarmPayload = 'alarm:'; // then [name, kind, value, sound]
  static const _snoozeId = 4500;
  static const snoozeMinutes = 10;

  void _open(NotificationResponse? response) {
    final payload = response?.payload;
    if (response?.actionId == 'snooze') {
      _snooze(payload);
      return;
    }
    if (response?.actionId == 'stop') return;
    if (payload == _payload) onOpenMeditation?.call();
    if (payload == _classPayload) onOpenLive?.call();
    if (payload != null && payload.startsWith(sessionPayload)) {
      onOpenSession?.call(payload.substring(sessionPayload.length));
    }
  }

  /// Rings the same alarm once more after [snoozeMinutes].
  Future<void> _snooze(String? payload) async {
    var name = '';
    var sound = mainSound;
    try {
      if (payload != null && payload.startsWith(_alarmPayload)) {
        final j = jsonDecode(payload.substring(_alarmPayload.length)) as List;
        name = j[0] as String;
        sound = _soundFrom(j.sublist(1)) ?? sound;
      }
      final exact = await _android?.canScheduleExactNotifications() ?? false;
      await _plugin.zonedSchedule(
        id: _snoozeId,
        title: name.isEmpty ? 'Alarm' : name,
        body: 'Snoozed alarm',
        payload: payload,
        scheduledDate: tz.TZDateTime.now(tz.local)
            .add(const Duration(minutes: snoozeMinutes)),
        notificationDetails: _details(
          _channelFor(sound),
          'Alarm: ${sound.name}',
          alarm: true,
          sound: sound,
        ),
        androidScheduleMode: exact
            ? AndroidScheduleMode.alarmClock
            : AndroidScheduleMode.inexactAllowWhileIdle,
      );
    } catch (e, st) {
      appErrorLog.add('Alarm', e, st);
    }
  }

  final _plugin = FlutterLocalNotificationsPlugin();
  SharedPreferences? _prefs;
  bool _ready = false;

  bool enabled = false;
  TimeOfDay time = const TimeOfDay(hour: 5, minute: 0);

  /// Notification 10 minutes before the 5:00 AM daily class.
  static const _classId = 1002;
  static const _classTime = TimeOfDay(hour: 4, minute: 50);
  // The weekly evening session: Thursdays 7:00 PM, reminded 10 minutes before.
  static const _weeklyId = 1030;
  static const _weeklyTime = TimeOfDay(hour: 18, minute: 50);
  bool classReminder = true;

  String get timeLabel => label(time);

  static String label(TimeOfDay at) {
    final h = at.hourOfPeriod == 0 ? 12 : at.hourOfPeriod;
    final m = at.minute.toString().padLeft(2, '0');
    return '$h:$m ${at.period == DayPeriod.am ? 'AM' : 'PM'}';
  }

  // ---- More alarms -----------------------------------------------------

  static const maxExtra = 20;
  static const _extraBase = 4000; // 4000 + the alarm's own id
  static const _extraKey = 'extraAlarms';

  /// The added alarms, earliest first.
  final List<ExtraAlarm> extra = [];

  /// Is there already an alarm (other than [except]) at [at] on one of [days]?
  bool _taken(TimeOfDay at, Set<int> days, [ExtraAlarm? except]) {
    bool same(TimeOfDay t) => t.hour == at.hour && t.minute == at.minute;
    return (enabled && same(time)) ||
        extra.any(
          (a) => a != except && same(a.time) && a.days.any(days.contains),
        );
  }

  /// Adds an alarm at [at] on [days] (every day when not given). Returns null
  /// when it was set, or the reason it could not be.
  Future<String?> addExtra(
    TimeOfDay at, {
    Set<int>? days,
    String name = '',
    AlarmSound? sound,
  }) {
    if (extra.length >= maxExtra) {
      return Future.value('You can add up to 20 alarms');
    }
    var id = 0;
    while (extra.any((a) => a.id == id)) {
      id++;
    }
    return _setExtra(ExtraAlarm(id, at), at, days, name, sound);
  }

  /// Changes [alarm] and turns it on. What is not given stays as it is.
  Future<String?> changeExtra(
    ExtraAlarm alarm,
    TimeOfDay at, {
    Set<int>? days,
    String? name,
    AlarmSound? sound,
  }) => _setExtra(alarm, at, days, name, sound);

  Future<String?> _setExtra(
    ExtraAlarm alarm,
    TimeOfDay at,
    Set<int>? days,
    String? name,
    AlarmSound? sound,
  ) async {
    final on = days ?? alarm.days;
    if (on.isEmpty) return 'Choose at least one day';
    if (_taken(at, on, alarm)) return 'That alarm is already set';
    try {
      await _init();
      final allowed = await _android?.requestNotificationsPermission() ?? true;
      if (!allowed) return 'Allow notifications';
      await _android?.requestExactAlarmsPermission();
      alarm
        ..time = at
        ..days = {...on}
        ..name = (name ?? alarm.name).trim()
        ..sound = sound ?? alarm.sound
        ..on = true;
      await _scheduleExtra(
        alarm,
        await _android?.canScheduleExactNotifications() ?? false,
      );
    } catch (e, st) {
      appErrorLog.add('Alarm', e, st);
      return 'Could not set the alarm';
    }
    if (!extra.contains(alarm)) extra.add(alarm);
    await _saveExtra();
    return null;
  }

  /// Switches an added alarm off, keeping its time.
  Future<void> stopExtra(ExtraAlarm alarm) async {
    alarm.on = false;
    await _cancelExtra(alarm);
    await _saveExtra();
  }

  Future<void> removeExtra(ExtraAlarm alarm) async {
    extra.remove(alarm);
    await _cancelExtra(alarm);
    await _saveExtra();
  }

  /// Each alarm has ten notification ids: 0 for "every day", or one for each
  /// weekday it rings on.
  static int _idOf(ExtraAlarm alarm, int weekday) =>
      _extraBase + alarm.id * 10 + weekday;

  Future<void> _cancelExtra(ExtraAlarm alarm) async {
    try {
      await _init();
      for (var weekday = 0; weekday <= 7; weekday++) {
        await _plugin.cancel(id: _idOf(alarm, weekday));
      }
    } catch (e, st) {
      appErrorLog.add('Alarm', e, st);
    }
  }

  Future<void> _scheduleExtra(ExtraAlarm alarm, bool exact) async {
    final sound = alarm.sound ?? mainSound;
    // Days switched off since the last time must not keep ringing.
    await _cancelExtra(alarm);
    for (final weekday in <int?>[if (alarm.everyDay) null else ...alarm.days]) {
      await _scheduleDaily(
        id: _idOf(alarm, weekday ?? 0),
        at: alarm.time,
        title: alarm.name.isEmpty ? 'Alarm' : alarm.name,
        body: label(alarm.time),
        channelId: _channelFor(sound),
        channelName: 'Alarm: ${sound.name}',
        sound: sound,
        exact: exact,
        weekday: weekday,
        payload:
            '$_alarmPayload'
            '${jsonEncode([alarm.name, sound.kind, sound.value, sound.name])}',
      );
    }
  }

  Future<void> _saveExtra() async {
    extra.sort(
      (a, b) => (a.time.hour * 60 + a.time.minute).compareTo(
        b.time.hour * 60 + b.time.minute,
      ),
    );
    await _prefs?.setString(
      _extraKey,
      jsonEncode([for (final a in extra) a.toJson()]),
    );
    notifyListeners();
  }

  void _loadExtra() {
    final raw = _prefs?.getString(_extraKey);
    if (raw == null) return;
    try {
      final list = [
        for (final j in jsonDecode(raw) as List<dynamic>)
          ExtraAlarm.fromJson(j as Map<String, dynamic>),
      ];
      extra
        ..clear()
        ..addAll(list);
    } catch (_) {
      // A broken saved list must never stop the app from starting.
    }
  }

  Future<void> load() async {
    try {
      final prefs = _prefs = await SharedPreferences.getInstance();
      // The alarm is set by itself (5:00 AM unless changed). Once the member
      // switches it off, it stays off.
      if (!(prefs.getBool('alarmAuto') ?? false)) {
        await prefs.setBool('alarmAuto', true);
        await prefs.setBool('alarmOn', true);
      }
      enabled = prefs.getBool('alarmOn') ?? true;
      time = TimeOfDay(
        hour: prefs.getInt('alarmHour') ?? 5,
        minute: prefs.getInt('alarmMinute') ?? 0,
      );
      classReminder = prefs.getBool('classReminderOn') ?? true;
      mealReminder = prefs.getBool('mealReminderOn') ?? false;
      soundKind = prefs.getString('alarmSoundKind') ?? soundKind;
      soundValue = prefs.getString('alarmSoundValue') ?? soundValue;
      soundName = prefs.getString('alarmSoundName') ?? soundName;
      // A sound that is no longer offered goes back to the Singing Bowl.
      if (soundKind == 'phone' ||
          (soundKind == 'app' && !appSounds.containsValue(soundValue))) {
        soundKind = 'app';
        soundValue = 'singing_bowl';
        soundName = 'Singing Bowl';
      }
      _loadExtra();
      await _init();
      // A tap on a reminder while the app was closed is what started the app.
      final launch = await _plugin.getNotificationAppLaunchDetails();
      if (launch?.didNotificationLaunchApp ?? false) {
        _open(launch?.notificationResponse);
      }
      _loadReminders();
      await _restoreReminders();
      if (classReminder) await _refreshClassReminder(askFirstTime: true);
      await _scheduleMeditation();
      await _removeWater(prefs);
      waterReminder = prefs.getBool('waterSilentOn') ?? false;
      if (waterReminder &&
          (await _android?.areNotificationsEnabled() ?? true)) {
        await _scheduleWater();
      }
      if (mealReminder && (await _android?.areNotificationsEnabled() ?? true)) {
        await _scheduleMeals();
      }
    } catch (e, s) {
      appErrorLog.add('Alarm', e, s);
    }
  }

  AndroidFlutterLocalNotificationsPlugin? get _android => _plugin
      .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >();

  /// (Re)schedules the daily class reminder. The permission is asked only
  /// the first time the app starts.
  Future<void> _refreshClassReminder({bool askFirstTime = false}) async {
    final prefs = _prefs;
    var allowed = await _android?.areNotificationsEnabled() ?? true;
    if (!allowed && askFirstTime && !(prefs?.getBool('askedNotif') ?? false)) {
      await prefs?.setBool('askedNotif', true);
      allowed = await _android?.requestNotificationsPermission() ?? true;
    }
    if (!allowed) return;
    var exact = await _android?.canScheduleExactNotifications() ?? false;
    // Without "Alarms & reminders" Android may ring up to an hour late. Ask
    // for it once (it opens the phone's settings page for this app).
    if (!exact && askFirstTime && !(prefs?.getBool('askedExact') ?? false)) {
      await prefs?.setBool('askedExact', true);
      await _android?.requestExactAlarmsPermission();
      exact = await _android?.canScheduleExactNotifications() ?? false;
    }
    // The old every-day reminder is replaced by Monday-Saturday ones.
    await _plugin.cancel(id: _classId);
    for (final day in AppRewards.classWeekdays) {
      await _scheduleDaily(
        id: _classId + day,
        at: _classTime,
        title: 'Zoom class starts in 10 minutes',
        body: 'Relax & Reconnect begins at 5:00 AM. Tap to join.',
        channelId: 'daily_class',
        channelName: 'Daily class reminder',
        exact: exact,
        weekday: day,
      );
    }
    await _scheduleDaily(
      id: _weeklyId,
      at: _weeklyTime,
      title: 'Live session starts in 10 minutes',
      body: 'Weekly Live Session begins at 7:00 PM.',
      channelId: 'weekly_session',
      channelName: 'Weekly live session reminder',
      exact: exact,
      weekday: DateTime.thursday,
    );
  }

  Future<void> setClassReminder(bool on) async {
    classReminder = on;
    await _init();
    if (on) {
      await _refreshClassReminder(askFirstTime: true);
    } else {
      await _plugin.cancel(id: _classId);
      await _plugin.cancel(id: _weeklyId);
      for (final day in AppRewards.classWeekdays) {
        await _plugin.cancel(id: _classId + day);
      }
    }
    await _prefs?.setBool('classReminderOn', on);
    notifyListeners();
  }

  // ---- Meal reminders (Health tab) -------------------------------------

  static const _mealId = 1010; // old repeating ones, cancelled
  static const _mealBase = 2000; // 2000..2020, one per meal per day
  static const _mealTimes = [
    TimeOfDay(hour: 5, minute: 0),
    TimeOfDay(hour: 12, minute: 0),
    TimeOfDay(hour: 17, minute: 0),
  ];
  static const _mealNames = ['Morning', 'Afternoon', 'Evening'];
  bool mealReminder = false;

  /// Puts the next 7 days of meal reminders on the phone, each one naming that
  /// day's food. The app does this again every time it opens, so the week
  /// ahead is always filled.
  Future<void> _scheduleMeals() async {
    final exact = await _android?.canScheduleExactNotifications() ?? false;
    await _cancelMeals();
    final now = tz.TZDateTime.now(tz.local);
    for (var d = 0; d < 7; d++) {
      final day = DateTime.now().add(Duration(days: d));
      final meals = mealsForDate(day);
      for (var i = 0; i < 3; i++) {
        final t = _mealTimes[i];
        final when = tz.TZDateTime(
          tz.local,
          day.year,
          day.month,
          day.day,
          t.hour,
          t.minute,
        );
        if (!when.isAfter(now)) continue;
        await _plugin.zonedSchedule(
          id: _mealBase + d * 3 + i,
          title: '${_mealNames[i]} meal time',
          body: meals[i].$1,
          scheduledDate: when,
          notificationDetails: _details('meal_reminder', 'Meal reminder'),
          androidScheduleMode: exact
              ? AndroidScheduleMode.exactAllowWhileIdle
              : AndroidScheduleMode.inexactAllowWhileIdle,
        );
      }
    }
  }

  Future<void> _cancelMeals() async {
    for (var i = 0; i < 3; i++) {
      await _plugin.cancel(id: _mealId + i);
    }
    for (var n = 0; n < 21; n++) {
      await _plugin.cancel(id: _mealBase + n);
    }
  }

  /// Fills the week ahead again (call when the app opens).
  Future<void> refreshMealReminders() async {
    if (!mealReminder) return;
    try {
      await _init();
      if (await _android?.areNotificationsEnabled() ?? true) {
        await _scheduleMeals();
      }
    } catch (e, st) {
      appErrorLog.add('Meal reminder', e, st);
    }
  }

  /// Turns the three daily meal reminders on or off. Returns false when the
  /// member did not allow notifications.
  Future<bool> setMealReminder(bool on) async {
    await _init();
    if (on) {
      final allowed = await _android?.requestNotificationsPermission() ?? true;
      if (!allowed) return false;
      await _android?.requestExactAlarmsPermission();
      try {
        await _scheduleMeals();
      } catch (e, st) {
        appErrorLog.add('Meal reminder', e, st);
        return false;
      }
    } else {
      await _cancelMeals();
    }
    mealReminder = on;
    await _prefs?.setBool('mealReminderOn', on);
    notifyListeners();
    return true;
  }

  // ---- Water alarm (removed) ------------------------------------------

  /// The drink-water alarm is no longer in the app. A phone that had it on
  /// still holds its alarms, so they are cancelled once, at the next start.
  Future<void> _removeWater(SharedPreferences prefs) async {
    if (prefs.getBool('waterRemoved') ?? false) return;
    const older = [1020, 1021, 1022, 1023, 1024, 1025, 1026, 1027, 1030];
    // 3000..3047 were the alarms that rang every 2 hours.
    for (final id in [...older, for (var n = 0; n < 48; n++) 3000 + n]) {
      await _plugin.cancel(id: id);
    }
    for (final key in ['waterReminderOn', 'waterAtMs', 'waterAnchorMs']) {
      await prefs.remove(key);
    }
    await prefs.setBool('waterRemoved', true);
  }

  // ---- Silent water reminder ------------------------------------------

  /// A quiet nudge to drink a glass: it shows in the notification list with
  /// no sound and no vibration. Eight a day, two hours apart.
  static const _waterIdBase = 3100;
  static const _waterHours = [7, 9, 11, 13, 15, 17, 19, 21];
  bool waterReminder = false;

  /// Switches the silent water reminder on or off. Returns false when the
  /// phone does not allow notifications for the app.
  Future<bool> setWaterReminder(bool on) async {
    await _init();
    if (on) {
      final allowed = await _android?.requestNotificationsPermission() ?? true;
      if (!allowed) return false;
      await _scheduleWater();
    } else {
      await _cancelWater();
    }
    waterReminder = on;
    await _prefs?.setBool('waterSilentOn', on);
    notifyListeners();
    return true;
  }

  Future<void> _cancelWater() async {
    for (var n = 0; n < _waterHours.length; n++) {
      await _plugin.cancel(id: _waterIdBase + n);
    }
  }

  Future<void> _scheduleWater() async {
    await _cancelWater();
    final now = tz.TZDateTime.now(tz.local);
    for (var n = 0; n < _waterHours.length; n++) {
      var when = tz.TZDateTime(
        tz.local,
        now.year,
        now.month,
        now.day,
        _waterHours[n],
      );
      if (!when.isAfter(now)) when = when.add(const Duration(days: 1));
      await _plugin.zonedSchedule(
        id: _waterIdBase + n,
        title: 'Time for a glass of water',
        body: 'A small sip now keeps you fresh. Open Water and tick it.',
        scheduledDate: when,
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            'water_silent',
            'Water reminder (silent)',
            channelDescription: 'A quiet reminder to drink water',
            importance: Importance.low,
            priority: Priority.low,
            playSound: false,
            enableVibration: false,
            silent: true,
            visibility: NotificationVisibility.public,
          ),
        ),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        matchDateTimeComponents: DateTimeComponents.time,
      );
    }
  }

  // ---- Date reminders (events and special days) -----------------------

  /// Reminders the member asked for: key -> {title, body, at (ms)}. They are
  /// saved, and put on the phone again every time the app starts, because
  /// reinstalling or updating the app clears the phone's alarms.
  final Map<String, Map<String, dynamic>> _reminders = {};

  static const _reminderChannel = 'date_reminders';

  bool hasReminder(String key) => _reminders.containsKey(key);

  /// A stable notification id for [key] (positive, away from the other ids).
  static int _reminderId(String key) {
    var h = 7;
    for (final c in key.codeUnits) {
      h = (h * 31 + c) & 0x3fffffff;
    }
    return 10000 + h % 2000000000;
  }

  void _loadReminders() {
    final raw = _prefs?.getString('dateReminders');
    if (raw == null) return;
    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      _reminders
        ..clear()
        ..addAll(
          map.map((k, v) => MapEntry(k, Map<String, dynamic>.from(v as Map))),
        );
    } catch (_) {
      // A broken saved list must never stop the app from starting.
    }
  }

  Future<void> _saveReminders() async {
    await _prefs?.setString('dateReminders', jsonEncode(_reminders));
  }

  /// Schedules every saved reminder that is still in the future.
  Future<void> _restoreReminders() async {
    try {
      final now = DateTime.now().millisecondsSinceEpoch;
      _reminders.removeWhere((_, v) => (v['at'] as num).toInt() <= now);
      await _saveReminders();
      if (!(await _android?.areNotificationsEnabled() ?? true)) return;
      for (final e in _reminders.entries) {
        await _scheduleReminder(e.key, e.value);
      }
    } catch (e, st) {
      appErrorLog.add('Reminder', e, st);
    }
  }

  Future<void> _scheduleReminder(String key, Map<String, dynamic> r) async {
    final exact = await _android?.canScheduleExactNotifications() ?? false;
    final when = tz.TZDateTime.fromMillisecondsSinceEpoch(
      tz.local,
      (r['at'] as num).toInt(),
    );
    // An event rings like an alarm, with Stop and Snooze. Other dates only
    // show a notification.
    final ring = key.startsWith('event|');
    final sound = mainSound;
    await _plugin.zonedSchedule(
      id: _reminderId(key),
      title: r['title'] as String,
      body: r['body'] as String,
      scheduledDate: when,
      payload: ring
          ? '$_alarmPayload'
                '${jsonEncode([r['title'], sound.kind, sound.value, sound.name])}'
          : null,
      notificationDetails: ring
          ? _details(_channelId, 'Alarm: ${sound.name}', alarm: true)
          : _details(_reminderChannel, 'Date reminders'),
      androidScheduleMode: !exact
          ? AndroidScheduleMode.inexactAllowWhileIdle
          : ring
          ? AndroidScheduleMode.alarmClock
          : AndroidScheduleMode.exactAllowWhileIdle,
    );
  }

  /// Adds a reminder that shows as a notification at [when]. Returns null
  /// when it was set, or the reason it could not be.
  Future<String?> addReminder({
    required String key,
    required String title,
    required String body,
    required DateTime when,
  }) async {
    if (!when.isAfter(DateTime.now())) {
      return 'That time has already passed';
    }
    try {
      await _init();
      final allowed = await _android?.requestNotificationsPermission() ?? true;
      if (!allowed) return 'Allow notifications to get reminders';
      // Without this Android may ring an event alarm late.
      if (key.startsWith('event|')) {
        await _android?.requestExactAlarmsPermission();
      }
      final r = {
        'title': title,
        'body': body,
        'at': when.millisecondsSinceEpoch,
      };
      await _scheduleReminder(key, r);
      _reminders[key] = r;
      await _saveReminders();
      notifyListeners();
      return null;
    } catch (e, st) {
      appErrorLog.add('Reminder', e, st);
      return 'Could not set the reminder';
    }
  }

  Future<void> removeReminder(String key) async {
    try {
      await _init();
      await _plugin.cancel(id: _reminderId(key));
    } catch (e, st) {
      appErrorLog.add('Reminder', e, st);
    }
    _reminders.remove(key);
    await _saveReminders();
    notifyListeners();
  }

  /// Called when "Event Reminders" is switched in Settings: off cancels every
  /// reminder on the phone (they stay saved), on puts them back.
  Future<void> applyEventReminders(bool on) async {
    try {
      await _init();
      for (final e in _reminders.entries) {
        if (on) {
          await _scheduleReminder(e.key, e.value);
        } else {
          await _plugin.cancel(id: _reminderId(e.key));
        }
      }
    } catch (e, st) {
      appErrorLog.add('Reminder', e, st);
    }
  }

  Future<void> _init() async {
    if (_ready) return;
    tz_data.initializeTimeZones();
    final zone = await FlutterTimezone.getLocalTimezone();
    tz.setLocalLocation(tz.getLocation(zone.identifier));
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      ),
      // Tapping a reminder opens its page.
      onDidReceiveNotificationResponse: _open,
      onDidReceiveBackgroundNotificationResponse: _backgroundTap,
    );
    _ready = true;
  }

  /// Turns the alarm on for [at], asking for the notification permission.
  /// Returns false when the member did not allow notifications.
  Future<bool> enable(TimeOfDay at) async {
    await _init();
    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    final allowed = await android?.requestNotificationsPermission() ?? true;
    if (!allowed) return false;
    // Exact alarms keep the time accurate; fall back if not permitted.
    await android?.requestExactAlarmsPermission();

    time = at;
    enabled = true;
    try {
      await _schedule(await android?.canScheduleExactNotifications() ?? false);
    } catch (e, st) {
      appErrorLog.add('Alarm', e, st);
      return false;
    }
    await _save();
    notifyListeners();
    return true;
  }

  /// Puts the alarms on the phone again. Called when the app comes back to the
  /// screen, e.g. after the member allowed "Alarms & reminders" in the phone
  /// settings, so the alarm becomes exact without opening the app again.
  Future<void> refresh() async {
    if (!_ready) return;
    try {
      await _scheduleMeditation();
      if (classReminder) await _refreshClassReminder();
      await refreshMealReminders();
    } catch (e, s) {
      appErrorLog.add('Alarm', e, s);
    }
  }

  /// False when the phone does not let the app ring at the exact minute
  /// (Settings > Apps > Sanjeevi > Alarms & reminders). Alarms then come late.
  Future<bool> exactAllowed() async {
    await _init();
    return await _android?.canScheduleExactNotifications() ?? true;
  }

  Future<void> disable() async {
    enabled = false;
    await _init();
    await _plugin.cancel(id: _id);
    await _save();
    notifyListeners();
  }

  /// Puts the daily meditation alarms that are on onto the phone again.
  Future<void> _scheduleMeditation() async {
    try {
      final allowed = await _android?.areNotificationsEnabled() ?? true;
      if (!allowed) return;
      final exact = await _android?.canScheduleExactNotifications() ?? false;
      if (enabled) await _schedule(exact);
      for (final alarm in extra) {
        if (alarm.on) await _scheduleExtra(alarm, exact);
      }
    } catch (e, st) {
      appErrorLog.add('Alarm', e, st);
    }
  }

  /// Rings once in about 10 seconds, to check that the alarm really works on
  /// this phone. Returns false when notifications are not allowed.
  Future<bool> testAlarm() async {
    await _init();
    final allowed = await _android?.requestNotificationsPermission() ?? true;
    if (!allowed) return false;
    final exact = await _android?.canScheduleExactNotifications() ?? false;
    final when = tz.TZDateTime.now(tz.local).add(const Duration(seconds: 10));
    await _plugin.zonedSchedule(
      id: _testId,
      title: 'Test alarm',
      body: 'This is how your meditation alarm will ring.',
      payload: _payload,
      scheduledDate: when,
      notificationDetails: _details(
        _channelId,
        'Meditation alarm',
        alarm: true,
      ),
      androidScheduleMode: exact
          ? AndroidScheduleMode.alarmClock
          : AndroidScheduleMode.inexactAllowWhileIdle,
    );
    return true;
  }

  AndroidNotificationSound _alarmSound(AlarmSound s) => s.kind == 'file'
      ? UriAndroidNotificationSound(s.value)
      : RawResourceAndroidNotificationSound(s.value);

  /// Plays [s] so it can be heard before it is chosen.
  Future<void> preview(AlarmSound s) async {
    try {
      await _picker.invokeMethod('preview', {'kind': s.kind, 'value': s.value});
    } on PlatformException catch (e, st) {
      appErrorLog.add('Alarm', e, st);
    } on MissingPluginException {
      // Only Android has the preview.
    }
  }

  Future<void> stopPreview() async {
    try {
      await _picker.invokeMethod('stopPreview');
    } on PlatformException catch (e, st) {
      appErrorLog.add('Alarm', e, st);
    } on MissingPluginException {
      // Only Android has the preview.
    }
  }

  /// Opens the phone's file picker to choose a song for an alarm. Null when
  /// nothing was chosen.
  Future<AlarmSound?> pickSong() async {
    try {
      final r = await _picker.invokeMapMethod<String, String>('pick');
      if (r == null) return null; // cancelled
      return (kind: 'file', value: r['uri']!, name: r['name'] ?? 'My song');
    } on PlatformException catch (e, st) {
      appErrorLog.add('Alarm', e, st);
      return null;
    }
  }

  /// Chooses the alarm sound. When the alarm is on it is scheduled again with
  /// the new sound.
  Future<void> setSound(String kind, String value, String name) async {
    await _init();
    final old = _channelId;
    soundKind = kind;
    soundValue = value;
    soundName = name;
    final stillUsed = extra.any(
      (a) => a.sound != null && _channelFor(a.sound!) == old,
    );
    if (old != _channelId && !stillUsed) {
      try {
        await _android?.deleteNotificationChannel(channelId: old);
      } catch (_) {
        // The old channel may not exist yet.
      }
    }
    final p = _prefs;
    if (p != null) {
      await p.setString('alarmSoundKind', kind);
      await p.setString('alarmSoundValue', value);
      await p.setString('alarmSoundName', name);
    }
    await _scheduleMeditation();
    // Event alarms ring with the same sound.
    await _restoreReminders();
    notifyListeners();
  }

  /// The look and sound of a notification. The meditation alarm plays on the
  /// alarm volume and keeps ringing until it is tapped (or after a minute).
  NotificationDetails _details(
    String channelId,
    String channelName, {
    bool alarm = false,
    AlarmSound? sound,
  }) => NotificationDetails(
    android: AndroidNotificationDetails(
      channelId,
      channelName,
      channelDescription: 'Daily reminder',
      importance: Importance.max,
      priority: Priority.high,
      category: AndroidNotificationCategory.alarm,
      playSound: true,
      enableVibration: true,
      sound: alarm ? _alarmSound(sound ?? mainSound) : null,
      audioAttributesUsage: alarm
          ? AudioAttributesUsage.alarm
          : AudioAttributesUsage.notification,
      // FLAG_INSISTENT (4): the sound repeats until the notification is seen.
      additionalFlags: alarm ? Int32List.fromList(<int>[4]) : null,
      timeoutAfter: alarm ? 300000 : null,
      actions: alarm
          ? const [
              AndroidNotificationAction('stop', 'Stop'),
              AndroidNotificationAction(
                'snooze',
                'Snooze 10 min',
                showsUserInterface: true,
              ),
            ]
          : null,
      visibility: NotificationVisibility.public,
    ),
  );

  Future<void> _schedule(bool exact) => _scheduleDaily(
    id: _id,
    at: time,
    title: 'Time to meditate',
    body: 'Take a few quiet minutes for yourself. Aanma Aanandham.',
    channelId: _channelId,
    channelName: 'Meditation alarm',
    exact: exact,
  );

  /// Schedules a notification that repeats every day at [at].
  Future<void> _scheduleDaily({
    required int id,
    required TimeOfDay at,
    required String title,
    required String body,
    required String channelId,
    required String channelName,
    required bool exact,
    int? weekday,
    String? payload,
    AlarmSound? sound,
  }) async {
    final now = tz.TZDateTime.now(tz.local);
    var when = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      at.hour,
      at.minute,
    );
    // With a [weekday] the reminder repeats weekly on that day only.
    while (!when.isAfter(now) || (weekday != null && when.weekday != weekday)) {
      when = when.add(const Duration(days: 1));
    }

    await _plugin.zonedSchedule(
      id: id,
      title: title,
      body: body,
      payload:
          payload ??
          (channelId == _channelId
              ? _payload
              : channelId == 'daily_class'
              ? _classPayload
              : null),
      scheduledDate: when,
      notificationDetails: _details(
        channelId,
        channelName,
        alarm: channelId.startsWith(_channelPrefix),
        sound: sound,
      ),
      androidScheduleMode: exact
          ? AndroidScheduleMode.alarmClock
          : AndroidScheduleMode.inexactAllowWhileIdle,
      matchDateTimeComponents: weekday == null
          ? DateTimeComponents.time
          : DateTimeComponents.dayOfWeekAndTime,
    );
  }

  Future<void> _save() async {
    final p = _prefs;
    if (p == null) return;
    await p.setBool('alarmOn', enabled);
    await p.setInt('alarmHour', time.hour);
    await p.setInt('alarmMinute', time.minute);
  }
}

final appAlarm = MeditationAlarm();
