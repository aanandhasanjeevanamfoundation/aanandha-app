import 'dart:async';
import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// A sound or session the app can play from its bundled audio files.
class SoundTrack {
  const SoundTrack({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.asset,
    required this.icon,
    this.image,
  });

  /// A picture (an app asset) shown on the card in place of [icon].
  final String? image;

  final String id;
  final String title;
  final String subtitle;

  /// Web address of the sound file (streamed, so it is not inside the app).
  final String asset;
  final IconData icon;
}

const soundTracks = <SoundTrack>[
  SoundTrack(
    id: 'pad',
    title: 'Peaceful Calm',
    subtitle: 'Soft ambient tones for meditation',
    asset: 'https://github.com/aanandhasanjeevanamfoundation/aanandha-app/releases/download/media-v1/peaceful_pad.wav',
    icon: Icons.spa,
  ),
  SoundTrack(
    id: 'rain',
    title: 'Gentle Rain',
    subtitle: 'Light rain to relax and sleep',
    asset: 'https://github.com/aanandhasanjeevanamfoundation/aanandha-app/releases/download/media-v1/gentle_rain.wav',
    icon: Icons.water_drop_outlined,
  ),
  SoundTrack(
    id: 'bowl',
    title: 'Singing Bowl',
    subtitle: 'Slow bowl strikes for focus',
    asset: 'https://github.com/aanandhasanjeevanamfoundation/aanandha-app/releases/download/media-v1/singing_bowl.wav',
    icon: Icons.notifications_active_outlined,
    image: 'assets/images/sounds/singing_bowl.webp',
  ),
];

/// Plays one sound at a time for the whole app, so the Home button, the
/// Meditation Sound screen and the session lists always agree.
class AudioService extends ChangeNotifier {
  AudioPlayer? _player;
  final List<StreamSubscription<dynamic>> _subs = [];

  SoundTrack? current;
  bool playing = false;
  bool looping = true;
  double volume = 0.8;
  Duration position = Duration.zero;
  Duration duration = Duration.zero;

  Timer? _sleepTimer;
  Timer? _sleepTick;
  Duration? sleepLeft;

  /// The length chosen for the sleep timer, kept so the screen can show it.
  Duration? sleepChoice;

  AudioPlayer _ensurePlayer() {
    final existing = _player;
    if (existing != null) return existing;
    final player = _player = AudioPlayer();
    _subs
      ..add(
        player.onPlayerStateChanged.listen((state) {
          playing = state == PlayerState.playing;
          notifyListeners();
        }),
      )
      ..add(
        player.onPositionChanged.listen((p) {
          position = p;
          notifyListeners();
        }),
      )
      ..add(
        player.onDurationChanged.listen((d) {
          duration = d;
          notifyListeners();
        }),
      )
      ..add(
        player.onPlayerComplete.listen((_) {
          playing = false;
          position = Duration.zero;
          notifyListeners();
        }),
      );
    return player;
  }

  bool isCurrent(SoundTrack track) => current?.id == track.id;

  // ---- A song the member chose from the phone, for meditation sessions ----

  static const _picker = MethodChannel('asf/alarm_sound');

  /// The song file inside the app (null until the member chooses one).
  String? sessionSongPath;
  String sessionSongName = '';

  /// Remembers the chosen song between app starts.
  Future<void> loadSessionSong() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final path = prefs.getString('sessionSongPath');
      if (path != null && File(path).existsSync()) {
        sessionSongPath = path;
        sessionSongName = prefs.getString('sessionSongName') ?? 'My song';
        notifyListeners();
      }
    } catch (_) {
      // No saved song: the calm sound is used.
    }
  }

  /// Opens the phone's file chooser. Returns true when a song was chosen.
  Future<bool> pickSessionSong() async {
    try {
      final r = await _picker.invokeMapMethod<String, String>('pickSession');
      if (r == null) return false; // cancelled
      sessionSongPath = r['path'];
      sessionSongName = r['name'] ?? 'My song';
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('sessionSongPath', sessionSongPath!);
      await prefs.setString('sessionSongName', sessionSongName);
      notifyListeners();
      return true;
    } on PlatformException {
      return false;
    }
  }

  /// Plays the member's own song (looping) for the session.
  Future<void> playSessionSong() async {
    final path = sessionSongPath;
    if (path == null) return;
    final player = _ensurePlayer();
    current = SoundTrack(
      id: 'my_song',
      title: sessionSongName,
      subtitle: 'My song',
      asset: '',
      icon: Icons.music_note,
    );
    looping = true;
    position = Duration.zero;
    await player.setReleaseMode(ReleaseMode.loop);
    await player.play(DeviceFileSource(path), volume: volume);
    playing = true;
    notifyListeners();
  }

  /// The loud bell that marks the start of a meditation session. It plays
  /// through the phone speaker at full volume on its own player, so it does not
  /// disturb the calm sound. Returns when the bell ends (or after 12 seconds).
  Future<void> playStartBell() async {
    final bell = AudioPlayer();
    try {
      await bell.setAudioContext(
        AudioContextConfig(
          route: AudioContextConfigRoute.speaker,
          focus: AudioContextConfigFocus.mixWithOthers,
        ).build(),
      );
      await bell.setReleaseMode(ReleaseMode.stop);
      // If the bell cannot play, the player is disposed and this stream closes
      // with no event; that must not become an uncaught error.
      final ended = bell.onPlayerComplete.first.then<void>(
        (_) {},
        onError: (_) {},
      );
      await bell.play(
        UrlSource(
          'https://github.com/aanandhasanjeevanamfoundation/aanandha-app/releases/download/media-v1/singing_bowl.wav',
        ),
        volume: 1.0,
      );
      await ended.timeout(const Duration(seconds: 12), onTimeout: () {});
    } catch (_) {
      // A sound problem must never stop the meditation from starting.
    } finally {
      await bell.dispose();
    }
  }

  /// Starts [track]. Ambient sounds loop; sessions play once.
  Future<void> play(SoundTrack track, {bool loop = true}) async {
    final player = _ensurePlayer();
    current = track;
    looping = loop;
    position = Duration.zero;
    await player.setReleaseMode(loop ? ReleaseMode.loop : ReleaseMode.stop);
    await player.play(UrlSource(track.asset), volume: volume);
    playing = true;
    notifyListeners();
  }

  Future<void> pause() async {
    await _player?.pause();
    playing = false;
    notifyListeners();
  }

  Future<void> resume() async {
    await _player?.resume();
    playing = true;
    notifyListeners();
  }

  /// Plays [track], or pauses/resumes it when it is already the current one.
  Future<void> toggle(SoundTrack track, {bool loop = true}) async {
    if (!isCurrent(track)) return play(track, loop: loop);
    return playing ? pause() : resume();
  }

  /// Home button: pause/resume what is loaded, or start the first sound.
  Future<void> toggleCurrentOrDefault() {
    final track = current ?? soundTracks.first;
    return toggle(track);
  }

  Future<void> stop() async {
    cancelSleepTimer();
    await _player?.stop();
    playing = false;
    position = Duration.zero;
    notifyListeners();
  }

  Future<void> seek(Duration to) async {
    await _player?.seek(to);
    position = to;
    notifyListeners();
  }

  Future<void> setVolume(double value) async {
    volume = value;
    await _player?.setVolume(value);
    notifyListeners();
  }

  /// Stops the sound after [after]. Pass null to switch the timer off.
  void startSleepTimer(Duration? after) {
    cancelSleepTimer();
    if (after == null) return;
    sleepChoice = after;
    sleepLeft = after;
    _sleepTimer = Timer(after, stop);
    _sleepTick = Timer.periodic(const Duration(seconds: 1), (_) {
      final left = sleepLeft;
      if (left == null) return;
      sleepLeft = left - const Duration(seconds: 1);
      notifyListeners();
    });
    notifyListeners();
  }

  void cancelSleepTimer() {
    _sleepTimer?.cancel();
    _sleepTick?.cancel();
    _sleepTimer = _sleepTick = null;
    sleepChoice = null;
    if (sleepLeft != null) {
      sleepLeft = null;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    for (final s in _subs) {
      s.cancel();
    }
    _sleepTimer?.cancel();
    _sleepTick?.cancel();
    _player?.dispose();
    super.dispose();
  }
}

final appAudio = AudioService();

String formatDuration(Duration d) {
  final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
  final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
  return d.inHours > 0 ? '${d.inHours}:$m:$s' : '$m:$s';
}
