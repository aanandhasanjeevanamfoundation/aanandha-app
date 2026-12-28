import 'dart:async';

import 'package:flutter/material.dart' as m show Text;
import 'package:flutter/material.dart' hide Text;
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../widgets/app_text.dart';

import '../services/audio_service.dart';
import '../services/language_service.dart';
import '../services/meditation_alarm_service.dart';
import '../services/rewards_service.dart';
import '../theme/app_theme.dart';
import '../widgets/plain_app_bar.dart';
import '../widgets/sound_card.dart';
import '../widgets/ui.dart';

class MeditationSoundScreen extends StatelessWidget {
  const MeditationSoundScreen({super.key});

  /// Calls [open] when the "Meditation is running" notification is tapped
  /// while the member is on some other page.
  static void onNotificationTap(VoidCallback open) {
    _MeditationRun._service.setMethodCallHandler((call) async {
      if (call.method != 'open') return;
      final card = _SessionCardState.shown;
      if (card != null && (ModalRoute.of(card.context)?.isCurrent ?? false)) {
        return; // already looking at it
      }
      open();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // No app bar: the page starts with its own header (back button,
      // greeting and today's numbers).
      body: AnnotatedRegion<SystemUiOverlayStyle>(
        value: AppColors.overlay,
        child: SafeArea(
          child: ListenableBuilder(
            listenable: appAudio,
            builder: (context, _) => ListView(
              padding: const EdgeInsets.fromLTRB(14, 6, 14, 14),
              children: [
                const _Header(),
                const SizedBox(height: 16),
                // The alarm is part of the meditation card, joined at its bottom.
                const _SessionCard(),
                const SizedBox(height: 14),
                for (final track in soundTracks) ...[
                  SoundCard(track: track),
                  const SizedBox(height: 10),
                ],
                const SizedBox(height: 6),
                SoftCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Volume',
                        style: TextStyle(
                          fontFamily: AppFonts.heading,
                          color: AppColors.accent,
                        ),
                      ),
                      Row(
                        children: [
                          Icon(LucideIcons.volume1, color: AppColors.muted),
                          Expanded(
                            child: Slider(
                              value: appAudio.volume,
                              activeColor: AppColors.greenDark,
                              onChanged: appAudio.setVolume,
                            ),
                          ),
                          Icon(LucideIcons.volume2, color: AppColors.muted),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The top of the page: a round back button, the greeting, a big line, and
/// today's numbers (coins and streak) as two small tiles.
class _Header extends StatelessWidget {
  const _Header();

  String get _greeting {
    final h = DateTime.now().hour;
    if (h < 12) return 'Good morning';
    if (h < 17) return 'Good afternoon';
    return 'Good evening';
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appRewards,
      builder: (context, _) {
        final done = appRewards.isDone('meditate');

        Widget tile(IconData icon, String value, String label) => Expanded(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: AppColors.card,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.mint,
                  ),
                  child: Icon(icon, size: 18, color: AppColors.accentDark),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          value,
                          style: TextStyle(
                            fontFamily: AppFonts.heading,
                            fontSize: 19,
                            height: 1.1,
                            fontWeight: FontWeight.w700,
                            color: AppColors.accentDark,
                          ),
                        ),
                      ),
                      Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 12, color: AppColors.muted),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Material(
                  color: AppColors.card,
                  shape: const CircleBorder(),
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: () => Navigator.of(context).maybePop(),
                    child: SizedBox(
                      width: 44,
                      height: 44,
                      child: Icon(
                        LucideIcons.arrowLeft,
                        size: 20,
                        color: AppColors.accentDark,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Text(
                  _greeting.toUpperCase(),
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.6,
                    color: AppColors.accent,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            Text(
              done ? 'Well done today' : 'Take a quiet\nmoment',
              style: TextStyle(
                fontFamily: AppFonts.heading,
                fontSize: 32,
                height: 1.15,
                fontWeight: FontWeight.w700,
                color: AppColors.accentDark,
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                tile(LucideIcons.coins, '${gems(appRewards.coins)}', 'gems'),
                const SizedBox(width: 10),
                tile(
                  LucideIcons.flame,
                  '${appRewards.currentStreak}',
                  'day streak',
                ),
              ],
            ),
          ],
        );
      },
    );
  }
}

/// The alarm page (the alarm button of the Calendar): the list of alarms and a
/// "+" button, like the clock of the phone.
Future<void> showMeditationAlarm(BuildContext context) => Navigator.of(
  context,
  rootNavigator: true,
).push(MaterialPageRoute<void>(builder: (_) => const _AlarmPage()));

class _AlarmPage extends StatelessWidget {
  const _AlarmPage();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: plainAppBar('Alarm'),
      floatingActionButton: FloatingActionButton(
        tooltip: tr('Add alarm'),
        backgroundColor: AppColors.greenDark,
        foregroundColor: Colors.white,
        onPressed: () => _newAlarm(context),
        child: const Icon(LucideIcons.plus),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(14, 8, 14, 90),
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: const _AlarmCard(inPage: true),
          ),
        ],
      ),
    );
  }
}

/// The sounds an alarm can ring with: app sounds or any song
/// from the phone. [onPick] is given the one that was tapped.
Future<void> _chooseAlarmSound(
  BuildContext context,
  AlarmSound current,
  Future<void> Function(AlarmSound) onPick,
) async {
  var chosen = current;
  await showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    useRootNavigator: true,
    isScrollControlled: true,
    builder: (sheet) => StatefulBuilder(
      builder: (_, setSheet) {
        Future<void> pick(AlarmSound sound) async {
          await appAlarm.preview(sound);
          await onPick(sound);
          if (sheet.mounted) setSheet(() => chosen = sound);
        }

        Widget option(bool selected, String title, VoidCallback onTap) =>
            ListTile(
              leading: Icon(
                selected ? LucideIcons.circleDot : LucideIcons.circle,
                color: AppColors.accent,
              ),
              title: Text(title),
              onTap: onTap,
            );

        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final e in MeditationAlarm.appSounds.entries)
                option(
                  chosen.kind == 'app' && chosen.value == e.value,
                  e.key,
                  () => pick((kind: 'app', value: e.value, name: e.key)),
                ),
              option(
                chosen.kind == 'file',
                chosen.kind == 'file' ? chosen.name : 'My song',
                () async {
                  final song = await appAlarm.pickSong();
                  if (!sheet.mounted) return;
                  if (song == null) return showSnack(sheet, 'No song chosen');
                  await pick(song);
                },
              ),
              const SizedBox(height: 8),
            ],
          ),
        );
      },
    ),
  );
  await appAlarm.stopPreview();
}

/// "+": first the time, then the days and the name.
Future<void> _newAlarm(BuildContext context) async {
  final picked = await showTimePicker(
    context: context,
    initialTime: TimeOfDay.now(),
    helpText: 'Alarm time',
  );
  if (picked == null || !context.mounted) return;
  await _editAlarm(context, picked);
}

/// The days, the name and the music of a new alarm at [time], or of [alarm].
Future<void> _editAlarm(
  BuildContext context,
  TimeOfDay time, [
  ExtraAlarm? alarm,
]) async {
  final done = await showModalBottomSheet<String>(
    context: context,
    showDragHandle: true,
    useRootNavigator: true,
    isScrollControlled: true,
    builder: (_) => _AlarmEditor(time: time, alarm: alarm),
  );
  if (done != null && context.mounted) showSnack(context, done);
}

class _AlarmEditor extends StatefulWidget {
  const _AlarmEditor({required this.time, this.alarm});

  final TimeOfDay time;
  final ExtraAlarm? alarm;

  @override
  State<_AlarmEditor> createState() => _AlarmEditorState();
}

class _AlarmEditorState extends State<_AlarmEditor> {
  late TimeOfDay _time = widget.time;
  late final Set<int> _days = {...widget.alarm?.days ?? ExtraAlarm.allDays};
  late final _name = TextEditingController(text: widget.alarm?.name ?? '');
  late AlarmSound _sound = widget.alarm?.sound ?? appAlarm.mainSound;
  String? _problem;

  @override
  void dispose() {
    appAlarm.stopPreview();
    _name.dispose();
    super.dispose();
  }

  Future<void> _changeTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _time,
      helpText: 'Alarm time',
    );
    if (picked != null && mounted) setState(() => _time = picked);
  }

  Widget _soundChip(String name, bool chosen, VoidCallback onTap) => ChoiceChip(
    label: Text(name, maxLines: 1, overflow: TextOverflow.ellipsis),
    labelStyle: TextStyle(color: chosen ? Colors.white : AppColors.text),
    checkmarkColor: Colors.white,
    selected: chosen,
    onSelected: (_) => onTap(),
  );

  /// Chooses [sound] and plays it.
  void _choose(AlarmSound sound) {
    setState(() => _sound = sound);
    appAlarm.preview(sound);
  }

  /// A song from the member's own phone.
  Future<void> _pickOwnSong() async {
    final song = await appAlarm.pickSong();
    if (!mounted) return;
    setState(() {
      if (song == null) {
        _problem = 'No song chosen';
      } else {
        _sound = song;
        _problem = null;
      }
    });
    if (song != null) await appAlarm.preview(song);
  }

  Future<void> _save() async {
    final alarm = widget.alarm;
    final problem = alarm == null
        ? await appAlarm.addExtra(
            _time,
            days: _days,
            name: _name.text,
            sound: _sound,
          )
        : await appAlarm.changeExtra(
            alarm,
            _time,
            days: _days,
            name: _name.text,
            sound: _sound,
          );
    if (!mounted) return;
    // A snack bar would be hidden behind this sheet, so a problem shows in it.
    if (problem != null) return setState(() => _problem = problem);
    Navigator.pop(context, 'Alarm set for ${MeditationAlarm.label(_time)}');
  }

  @override
  Widget build(BuildContext context) {
    final alarm = widget.alarm;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        0,
        20,
        16 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: TextButton(
                onPressed: _changeTime,
                child: Text(
                  MeditationAlarm.label(_time),
                  style: TextStyle(
                    fontFamily: AppFonts.heading,
                    fontSize: 40,
                    color: AppColors.accentDark,
                  ),
                ),
              ),
            ),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 6,
              children: [
                for (final (i, day) in const [
                  'Mon',
                  'Tue',
                  'Wed',
                  'Thu',
                  'Fri',
                  'Sat',
                  'Sun',
                ].indexed)
                  FilterChip(
                    label: Text(day),
                    // White on the dark green of a chosen day, so it can be read.
                    labelStyle: TextStyle(
                      color: _days.contains(i + 1)
                          ? Colors.white
                          : AppColors.text,
                    ),
                    checkmarkColor: Colors.white,
                    selected: _days.contains(i + 1),
                    onSelected: (on) => setState(
                      () => on ? _days.add(i + 1) : _days.remove(i + 1),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _name,
              maxLength: 30,
              decoration: InputDecoration(labelText: tr('Alarm name')),
            ),
            // Every song is right here: one tap chooses it.
            Row(
              children: [
                Icon(LucideIcons.music, color: AppColors.accent),
                const SizedBox(width: 8),
                const Text(
                  'Music',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              children: [
                for (final e in MeditationAlarm.appSounds.entries)
                  _soundChip(
                    e.key,
                    _sound.kind == 'app' && _sound.value == e.value,
                    () => _choose((kind: 'app', value: e.value, name: e.key)),
                  ),
                _soundChip(
                  _sound.kind == 'file' ? _sound.name : 'My song',
                  _sound.kind == 'file',
                  _pickOwnSong,
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (_problem != null)
              Text(
                _problem!,
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.live),
              ),
            Row(
              children: [
                if (alarm != null)
                  TextButton.icon(
                    onPressed: () {
                      appAlarm.removeExtra(alarm);
                      Navigator.pop(context);
                    },
                    icon: const Icon(LucideIcons.trash2, size: 18),
                    label: const Text('Delete'),
                  ),
                const Spacer(),
                // The theme makes filled buttons full width, which cannot be
                // laid out inside a Row: give this one its own size.
                FilledButton(
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(110, 48),
                  ),
                  onPressed: _save,
                  child: const Text('Save'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Daily meditation alarms: the times with their switches, then the sound
/// (the same for all of them), a test and a tip.
/// It sits at the bottom of the meditation card.
class _AlarmCard extends StatelessWidget {
  const _AlarmCard({this.inPage = false});

  /// On the alarm page the "+" button of the page adds alarms.
  final bool inPage;

  Future<void> _pickTime(BuildContext context) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: appAlarm.time,
      helpText: 'Alarm time',
    );
    if (picked == null || !context.mounted) return;
    final ok = await appAlarm.enable(picked);
    final exact = ok && await appAlarm.exactAllowed();
    if (!context.mounted) return;
    showSnack(
      context,
      !ok
          ? 'Allow notifications'
          : exact
          ? 'Alarm set for ${appAlarm.timeLabel}'
          : 'Alarm set, but turn ON "Alarms & reminders" for this app in '
                'phone settings, or it can ring late',
    );
  }

  Future<void> _toggle(BuildContext context, bool on) async {
    if (!on) {
      await appAlarm.disable();
      if (context.mounted) showSnack(context, 'Alarm off');
      return;
    }
    await _pickTime(context);
  }

  /// "Every day", or the weekdays the alarm rings on.
  static String _when(ExtraAlarm alarm) {
    const names = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    final days = alarm.everyDay
        ? tr('Every day')
        : [for (final d in alarm.days.toList()..sort()) tr(names[d - 1])]
              .join(', ');
    final text = alarm.name.isEmpty ? days : '${alarm.name} · $days';
    return '$text · ${tr((alarm.sound ?? appAlarm.mainSound).name)}';
  }

  Widget _extraRow(BuildContext context, ExtraAlarm alarm) => Row(
    children: [
      Expanded(
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => _editAlarm(context, alarm.time, alarm),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  MeditationAlarm.label(alarm.time),
                  style: TextStyle(
                    fontFamily: AppFonts.heading,
                    fontSize: 24,
                    color: alarm.on ? AppColors.accentDark : AppColors.muted,
                  ),
                ),
                m.Text(
                  _when(alarm),
                  style: TextStyle(fontSize: 12, color: AppColors.muted),
                ),
              ],
            ),
          ),
        ),
      ),
      IconButton(
        tooltip: tr('Delete alarm'),
        onPressed: () => appAlarm.removeExtra(alarm),
        icon: Icon(LucideIcons.trash2, size: 19, color: AppColors.muted),
      ),
      Switch(
        value: alarm.on,
        onChanged: (v) async {
          if (!v) return appAlarm.stopExtra(alarm);
          final problem = await appAlarm.changeExtra(alarm, alarm.time);
          if (problem != null && context.mounted) showSnack(context, problem);
        },
      ),
    ],
  );

  Future<void> _test(BuildContext context) async {
    final ok = await appAlarm.testAlarm();
    if (!context.mounted) return;
    showSnack(context, ok ? 'Rings in 10 seconds' : 'Allow notifications');
  }

  /// The phone-settings tip, kept out of the card until it is asked for.
  void _tip(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (dialog) => AlertDialog(
        icon: Icon(LucideIcons.info, color: AppColors.accent),
        content: const Text(
          'No ring when the app is closed? Open phone Settings, find this '
          'app, turn on Auto-start and set Battery to No restrictions.',
          textAlign: TextAlign.center,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialog).pop(),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appAlarm,
      builder: (context, _) {
        final on = appAlarm.enabled;

        Widget roundTool(IconData icon, String tip, VoidCallback onTap) =>
            Material(
              color: AppColors.card,
              shape: const CircleBorder(),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: onTap,
                child: Tooltip(
                  message: tip,
                  child: SizedBox(
                    width: 44,
                    height: 44,
                    child: Icon(icon, size: 20, color: AppColors.accentDark),
                  ),
                ),
              ),
            );

        // A strip joined to the bottom of the meditation card.
        return Container(
          color: AppColors.mint,
          padding: const EdgeInsets.fromLTRB(20, 14, 14, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () => _pickTime(context),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  LucideIcons.alarmClock,
                                  size: 14,
                                  color: AppColors.accent,
                                ),
                                SizedBox(width: 6),
                                Text(
                                  'DAILY ALARM',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 1.4,
                                    color: AppColors.accent,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 2),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                on ? appAlarm.timeLabel : 'Tap to set time',
                                style: TextStyle(
                                  fontFamily: AppFonts.heading,
                                  fontSize: on ? 30 : 20,
                                  height: 1.15,
                                  color: on
                                      ? AppColors.accentDark
                                      : AppColors.muted,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  Switch(value: on, onChanged: (v) => _toggle(context, v)),
                ],
              ),
              for (final alarm in appAlarm.extra) _extraRow(context, alarm),
              if (!inPage)
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    onPressed: () => _newAlarm(context),
                    icon: const Icon(LucideIcons.plus, size: 18),
                    label: const Text('Add alarm'),
                  ),
                ),
              const SizedBox(height: 8),
              Padding(
                padding: const EdgeInsets.only(right: 6),
                child: Row(
                  children: [
                    Expanded(
                      child: InkWell(
                        borderRadius: BorderRadius.circular(22),
                        onTap: () => _chooseAlarmSound(
                          context,
                          appAlarm.mainSound,
                          (s) => appAlarm.setSound(s.kind, s.value, s.name),
                        ),
                        child: Container(
                          height: 44,
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          decoration: BoxDecoration(
                            color: AppColors.card,
                            borderRadius: BorderRadius.circular(22),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                LucideIcons.music,
                                size: 17,
                                color: AppColors.accentDark,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  appAlarm.soundName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.text,
                                  ),
                                ),
                              ),
                              Icon(
                                LucideIcons.chevronDown,
                                size: 16,
                                color: AppColors.muted,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    roundTool(
                      LucideIcons.bellRing,
                      'Test',
                      () => _test(context),
                    ),
                    const SizedBox(width: 8),
                    roundTool(LucideIcons.info, 'Help', () => _tip(context)),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// A real meditation session: pick the minutes, start, and keep going until
/// the timer ends. The coins are earned only when the session is completed.
class _SessionCard extends StatefulWidget {
  const _SessionCard();

  @override
  State<_SessionCard> createState() => _SessionCardState();
}

/// The running meditation. It lives outside the page, so leaving the page or
/// the app does not end it: only "End session" or the time running out does.
class _MeditationRun extends ChangeNotifier with WidgetsBindingObserver {
  /// A call or another app's sound pauses ours: it goes on again when the
  /// member is back in the app.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && running) appAudio.resume();
  }

  Timer? _timer;

  /// The time left is worked out from this, so the clock stays right even if
  /// the phone is locked for a while.
  DateTime? _endsAt;

  Duration left = Duration.zero;

  /// The full length of the session (the ring fills up against it).
  Duration total = Duration.zero;

  /// Coins of a session that finished and was not announced yet.
  double? earned;

  bool get running => _timer != null;

  static const _service = MethodChannel('asf/meditation');

  /// Starts or stops the "Meditation is running" notification (Android), which
  /// keeps the app alive in the background.
  void _keepAlive(String method) =>
      _service.invokeMethod<void>(method).catchError((_) {});

  Future<void> start(int minutes, {required bool useSong}) async {
    total = Duration(minutes: minutes);
    left = total;
    earned = null;
    _endsAt = DateTime.now().add(total);
    _timer?.cancel();
    final timer = _timer = Timer.periodic(
      const Duration(milliseconds: 500),
      (_) => _tick(),
    );
    notifyListeners();
    _keepAlive('start');
    WidgetsBinding.instance.removeObserver(this);
    WidgetsBinding.instance.addObserver(this);
    // Only one sound is heard. "Calm sound" is the one the member last tapped
    // in the list below, or the first of the list when none was tapped.
    final track = soundTracks.firstWhere(
      appAudio.isCurrent,
      orElse: () => soundTracks.first,
    );
    await appAudio.stop();
    if (_timer != timer) return;
    if (useSong && appAudio.sessionSongPath != null) {
      await appAudio.playSessionSong();
    } else {
      await appAudio.play(track);
    }
    // Ended while the sound was still loading.
    if (!running) await appAudio.stop();
  }

  void _tick() {
    final next = _endsAt!.difference(DateTime.now());
    if (next <= Duration.zero) {
      _stop();
      earned = appRewards.complete('meditate');
      notifyListeners();
    } else if (next.inSeconds != left.inSeconds) {
      left = next;
      notifyListeners();
    }
  }

  void _stop() {
    _timer?.cancel();
    _timer = null;
    _endsAt = null;
    left = Duration.zero;
    appAudio.stop();
    _keepAlive('stop');
    WidgetsBinding.instance.removeObserver(this);
  }

  /// The member pressed "End session".
  void end() {
    _stop();
    notifyListeners();
  }
}

final _run = _MeditationRun();

class _SessionCardState extends State<_SessionCard>
    with SingleTickerProviderStateMixin {
  /// The session card on screen, if any.
  static _SessionCardState? shown;

  int _minutes = 10;

  /// Drives the breathing glow: 4 seconds in, 4 seconds out.
  late final AnimationController _breath = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 4),
  );

  /// Play the member's own song for the session instead of the calm sound.
  bool _useSong = false;

  bool get _running => _run.running;
  Duration get _left => _run.left;
  Duration get _total => _run.total;

  @override
  void initState() {
    super.initState();
    shown = this;
    _run.addListener(_onRun);
    // Back on the page while a session is running, or after one finished.
    if (_running) _breath.repeat(reverse: true);
    WidgetsBinding.instance.addPostFrameCallback((_) => _onRun());
    appAudio.loadSessionSong().then((_) {
      if (mounted && appAudio.sessionSongPath != null) {
        setState(() => _useSong = true);
      }
    });
  }

  /// Redraws the clock, and announces a session that reached its end.
  void _onRun() {
    if (!mounted) return;
    if (!_running) _breath.stop();
    final earned = _run.earned;
    if (earned != null) {
      _run.earned = null;
      showCoinSnack(context, 'Meditation complete', earned);
    }
    setState(() {});
  }

  /// Opens the phone's file chooser and uses the chosen song.
  Future<void> _chooseSong() async {
    final ok = await appAudio.pickSessionSong();
    if (!mounted) return;
    if (ok) {
      setState(() => _useSong = true);
      showSnack(context, 'Song chosen: ${appAudio.sessionSongName}');
    } else if (appAudio.sessionSongPath == null) {
      showSnack(context, 'No song was chosen');
    }
  }

  Future<void> _showGuide() async {
    final begin = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (_) => _MeditationGuide(minutes: _minutes),
    );
    if (begin == true && mounted) {
      await _start();
    }
  }

  @override
  void dispose() {
    if (shown == this) shown = null;
    _run.removeListener(_onRun);
    _breath.dispose();
    super.dispose();
  }

  Future<void> _start() async {
    HapticFeedback.mediumImpact();
    _breath.repeat(reverse: true);
    await _run.start(_minutes, useSong: _useSong);
  }

  void _endSession() {
    // Leave at once, without first redrawing the session list.
    _run.removeListener(_onRun);
    _run.end();
    showSnack(context, 'Session ended early. No gems this time.');
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    } else {
      _run.addListener(_onRun);
      _onRun();
    }
  }

  String _clock(Duration d) {
    String two(int n) => n.toString().padLeft(2, '0');
    // Round up so the clock never shows 00:00 while time is still left.
    final secs = (d.inMilliseconds / 1000).ceil();
    return '${two(secs ~/ 60)}:${two(secs % 60)}';
  }

  /// The sessions to pick from: minutes, name and a short line.
  static const _plans = [
    (5, 'Quick reset', 'A short pause'),
    (10, 'Calm mind', 'The daily habit'),
    (15, 'Steady focus', 'Settle in deeper'),
    (20, 'Deep focus', 'A full practice'),
    (30, 'Long sit', 'Go further'),
    (60, 'One hour', 'Complete stillness'),
  ];

  /// A row in the session list. The chosen row is highlighted.
  Widget _planRow(int minutes, String name, String line) {
    final selected = _minutes == minutes;
    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: () {
        HapticFeedback.selectionClick();
        setState(() => _minutes = minutes);
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          // No outline: the chosen row is mint, the others a soft grey-green.
          color: selected ? AppColors.mint : AppColors.cream,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Row(
          children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: selected ? AppColors.greenDark : AppColors.mint,
              ),
              child: Center(
                child: Text(
                  '$minutes',
                  style: TextStyle(
                    fontFamily: AppFonts.heading,
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: selected ? Colors.white : AppColors.accentDark,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.text,
                    ),
                  ),
                  Text(
                    line,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 12, color: AppColors.muted),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(
              'min',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: selected ? AppColors.accentDark : AppColors.muted,
              ),
            ),
            const SizedBox(width: 8),
            Icon(
              selected ? LucideIcons.circleCheck : LucideIcons.circle,
              size: 22,
              color: selected ? AppColors.accentDark : AppColors.border,
            ),
          ],
        ),
      ),
    );
  }

  /// One half of the two-part sound switch.
  Widget _half(String label, IconData icon, bool selected, VoidCallback onTap) {
    final color = selected ? Colors.white : AppColors.greenDark;
    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          height: 46,
          padding: const EdgeInsets.symmetric(horizontal: 6),
          decoration: BoxDecoration(
            color: selected ? AppColors.greenDark : Colors.transparent,
            borderRadius: BorderRadius.circular(23),
          ),
          child: Center(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, size: 18, color: color),
                  const SizedBox(width: 8),
                  Text(
                    label,
                    maxLines: 1,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: color,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final done = appRewards.isDone('meditate');
    final reward = rewardTasks.firstWhere((t) => t.id == 'meditate').points;
    final total = _total.inMilliseconds == 0 ? 1 : _total.inMilliseconds;
    final progress = _running
        ? (1 - _left.inMilliseconds / total).clamp(0.0, 1.0)
        : 0.0;

    // ---- Top row: the title and the coin pill ------------------------------
    final top = Row(
      children: [
        Expanded(
          child: Text(
            'Daily Meditation',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontFamily: AppFonts.heading,
              fontSize: 19,
              fontWeight: FontWeight.w700,
              color: AppColors.accentDark,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: done ? AppColors.greenDark : AppColors.mint,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                done ? LucideIcons.check : LucideIcons.coins,
                size: 14,
                color: done ? Colors.white : AppColors.accentDark,
              ),
              const SizedBox(width: 6),
              Text(
                done ? 'Done' : '+$reward',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: done ? Colors.white : AppColors.accentDark,
                ),
              ),
            ],
          ),
        ),
      ],
    );

    // ---- Running: breathing circles with the time inside -------------------
    final running = LayoutBuilder(
      builder: (context, c) {
        final box = c.maxWidth.clamp(0.0, 250.0);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 8),
            Center(
              child: SizedBox(
                width: box,
                height: box,
                child: AnimatedBuilder(
                  animation: _breath,
                  builder: (context, _) {
                    final t = Curves.easeInOut.transform(_breath.value);
                    Widget ring(double f, double a) => Container(
                      width: box * f,
                      height: box * f,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppColors.green.withValues(alpha: a),
                      ),
                    );
                    return Stack(
                      alignment: Alignment.center,
                      children: [
                        ring(0.80 + 0.20 * t, 0.07),
                        ring(0.68 + 0.14 * t, 0.12),
                        Container(
                          width: box * 0.56,
                          height: box * 0.56,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: AppColors.greenDark,
                          ),
                          child: Center(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Padding(
                                padding: const EdgeInsets.all(8),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      _clock(_left),
                                      style: const TextStyle(
                                        fontFamily: AppFonts.heading,
                                        fontSize: 34,
                                        height: 1.1,
                                        color: Colors.white,
                                      ),
                                    ),
                                    Text(
                                      t < 0.5 ? 'Breathe in' : 'Breathe out',
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: Colors.white70,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ),
            const SizedBox(height: 18),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 6,
                backgroundColor: AppColors.mint,
                color: AppColors.accentDark,
              ),
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(52),
                backgroundColor: AppColors.mint,
                foregroundColor: AppColors.accent,
                shape: const StadiumBorder(),
              ),
              onPressed: _endSession,
              icon: const Icon(LucideIcons.square, size: 18),
              label: const Text('End session'),
            ),
          ],
        );
      },
    );

    // ---- Setup: the list of sessions, the sound switch, start --------------
    final setup = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final p in _plans) ...[
          _planRow(p.$1, p.$2, p.$3),
          const SizedBox(height: 8),
        ],
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: AppColors.mint,
            borderRadius: BorderRadius.circular(27),
          ),
          child: Row(
            children: [
              _half(
                'Calm sound',
                LucideIcons.waves,
                !_useSong,
                () => setState(() => _useSong = false),
              ),
              _half('My song', LucideIcons.music, _useSong, () {
                if (appAudio.sessionSongPath == null) {
                  _chooseSong();
                } else {
                  setState(() => _useSong = true);
                }
              }),
            ],
          ),
        ),
        if (_useSong && appAudio.sessionSongPath != null)
          Align(
            alignment: Alignment.center,
            child: TextButton.icon(
              onPressed: _chooseSong,
              icon: const Icon(LucideIcons.repeat, size: 16),
              label: Text(
                appAudio.sessionSongName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
        const SizedBox(height: 16),
        FilledButton.icon(
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.greenDark,
            foregroundColor: Colors.white,
            minimumSize: const Size.fromHeight(58),
            shape: const StadiumBorder(),
            textStyle: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
            ),
          ),
          onPressed: _showGuide,
          icon: const Icon(LucideIcons.play, size: 20),
          label: Text(done ? 'Meditate again' : 'Start Meditation'),
        ),
      ],
    );

    return Container(
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(28),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                top,
                const SizedBox(height: 14),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 250),
                  child: KeyedSubtree(
                    key: ValueKey(_running),
                    child: _running ? running : setup,
                  ),
                ),
              ],
            ),
          ),
          // The daily alarm, joined to the card (hidden while meditating).
          if (!_running) const _AlarmCard(),
        ],
      ),
    );
  }
}

class _MeditationGuide extends StatelessWidget {
  const _MeditationGuide({required this.minutes});

  final int minutes;

  static const _steps = [
    (
      'Prepare',
      'Choose a quiet place, silence notifications and keep a glass of water nearby.',
    ),
    (
      'Posture',
      'Sit comfortably with your back straight, shoulders relaxed and hands resting gently.',
    ),
    (
      'Breathe',
      'Close your eyes softly. Inhale naturally through your nose, then breathe out slowly.',
    ),
    (
      'Duration',
      'Stay with this practice for the selected time. Begin with a shorter session if you are new.',
    ),
    (
      'During meditation',
      'Follow the breathing cue. If thoughts arise, gently return your attention to the breath.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          12,
          20,
          MediaQuery.viewInsetsOf(context).bottom + 20,
        ),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * 0.88,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 42,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.border,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Text(
                'How to begin meditation',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: AppFonts.heading,
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                  color: AppColors.accentDark,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                '$minutes-minute guided session',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13, color: AppColors.muted),
              ),
              const SizedBox(height: 16),
              Flexible(
                child: SingleChildScrollView(
                  child: Column(
                    children: [
                      for (var i = 0; i < _steps.length; i++) ...[
                        _GuideStep(
                          number: i + 1,
                          title: _steps[i].$1,
                          description: _steps[i].$2,
                        ),
                        if (i < _steps.length - 1) const SizedBox(height: 10),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 18),
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.greenDark,
                  foregroundColor: Colors.white,
                  minimumSize: const Size.fromHeight(54),
                  shape: const StadiumBorder(),
                ),
                onPressed: () => Navigator.pop(context, true),
                icon: const Icon(LucideIcons.play, size: 20),
                label: const Text('Begin meditation'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GuideStep extends StatelessWidget {
  const _GuideStep({
    required this.number,
    required this.title,
    required this.description,
  });

  final int number;
  final String title;
  final String description;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.cream,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.greenDark,
            ),
            child: Center(
              child: Text(
                '$number',
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: AppColors.accentDark,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  description,
                  style: TextStyle(
                    fontSize: 13,
                    height: 1.4,
                    color: AppColors.text,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
