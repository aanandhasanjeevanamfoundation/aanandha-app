import 'dart:async';
import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart' hide Text;

import '../services/language_service.dart';
import '../widgets/app_text.dart';

import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';

import '../services/audio_service.dart';
import '../theme/app_theme.dart';
import '../widgets/ui.dart';

/// Records the member's voice (for example a meditation), keeps the
/// recordings on the device and plays them back.
class RecordVoiceScreen extends StatefulWidget {
  const RecordVoiceScreen({super.key});

  @override
  State<RecordVoiceScreen> createState() => _RecordVoiceScreenState();
}

class _RecordVoiceScreenState extends State<RecordVoiceScreen> {
  final _recorder = AudioRecorder();
  AudioPlayer? _player;
  StreamSubscription<void>? _completeSub;

  bool _recording = false;
  bool _paused = false;
  Duration _elapsed = Duration.zero;
  Timer? _ticker;

  List<File> _files = [];
  String? _playingPath;

  @override
  void initState() {
    super.initState();
    _loadFiles();
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _completeSub?.cancel();
    _player?.dispose();
    _recorder.dispose();
    super.dispose();
  }

  Future<Directory> _folder() async {
    final docs = await getApplicationDocumentsDirectory();
    final dir = Directory('${docs.path}/recordings');
    if (!dir.existsSync()) dir.createSync(recursive: true);
    return dir;
  }

  Future<void> _loadFiles() async {
    final dir = await _folder();
    final files =
        dir
            .listSync()
            .whereType<File>()
            .where((f) => f.path.endsWith('.m4a'))
            .toList()
          ..sort((a, b) => b.path.compareTo(a.path));
    if (mounted) setState(() => _files = files);
  }

  Future<void> _start() async {
    if (!await _recorder.hasPermission()) {
      if (mounted) {
        showSnack(
          context,
          'Microphone permission is off. Allow it in your phone Settings, '
          'then try again.',
        );
      }
      return;
    }
    await appAudio.stop();
    await _stopPlayback();
    final dir = await _folder();
    final path = '${dir.path}/rec_${DateTime.now().millisecondsSinceEpoch}.m4a';
    await _recorder.start(
      const RecordConfig(encoder: AudioEncoder.aacLc),
      path: path,
    );
    _elapsed = Duration.zero;
    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!_paused) setState(() => _elapsed += const Duration(seconds: 1));
    });
    setState(() {
      _recording = true;
      _paused = false;
    });
  }

  Future<void> _togglePause() async {
    if (_paused) {
      await _recorder.resume();
    } else {
      await _recorder.pause();
    }
    setState(() => _paused = !_paused);
  }

  Future<void> _stop() async {
    _ticker?.cancel();
    await _recorder.stop();
    setState(() {
      _recording = false;
      _paused = false;
    });
    await _loadFiles();
    if (mounted) showSnack(context, 'Recording saved');
  }

  Future<void> _stopPlayback() async {
    await _player?.stop();
    if (mounted) setState(() => _playingPath = null);
  }

  Future<void> _togglePlay(File file) async {
    if (_recording) return;
    final player = _player ??= AudioPlayer();
    _completeSub ??= player.onPlayerComplete.listen((_) {
      if (mounted) setState(() => _playingPath = null);
    });
    if (_playingPath == file.path) {
      await _stopPlayback();
      return;
    }
    await appAudio.stop();
    await player.play(DeviceFileSource(file.path));
    setState(() => _playingPath = file.path);
  }

  Future<void> _delete(File file) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: const Text('Delete recording'),
        content: Text('Delete "${_label(file)}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialog).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialog).pop(true),
            child: const Text(
              'Delete',
              style: TextStyle(color: Colors.redAccent),
            ),
          ),
        ],
      ),
    );
    if (ok != true) return;
    if (_playingPath == file.path) await _stopPlayback();
    await file.delete();
    await _loadFiles();
  }

  static const _months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  String _label(File file) {
    final name = file.uri.pathSegments.last;
    final millis = int.tryParse(
      name.replaceAll('rec_', '').replaceAll('.m4a', ''),
    );
    if (millis == null) return name;
    final d = DateTime.fromMillisecondsSinceEpoch(millis);
    final h = d.hour % 12 == 0 ? 12 : d.hour % 12;
    final m = d.minute.toString().padLeft(2, '0');
    final ampm = d.hour >= 12 ? 'PM' : 'AM';
    return '${d.day} ${_months[d.month - 1]}, $h:$m $ampm';
  }

  String _size(File file) {
    final kb = file.lengthSync() / 1024;
    return kb < 1024
        ? '${kb.toStringAsFixed(0)} KB'
        : '${(kb / 1024).toStringAsFixed(1)} MB';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Record Voice')),
      body: ListView(
        padding: const EdgeInsets.all(14),
        children: [
          SoftCard(
            padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
            child: Column(
              children: [
                Text(
                  formatDuration(_elapsed),
                  style: const TextStyle(
                    fontFamily: AppFonts.heading,
                    fontSize: 40,
                    color: AppColors.text,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  !_recording
                      ? 'Tap the microphone to start'
                      : _paused
                      ? 'Paused'
                      : 'Recording...',
                  style: TextStyle(
                    color: _recording && !_paused
                        ? Colors.redAccent
                        : AppColors.muted,
                  ),
                ),
                const SizedBox(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (_recording)
                      IconButton.outlined(
                        tooltip: tr(_paused ? 'Resume' : 'Pause'),
                        onPressed: _togglePause,
                        icon: Icon(_paused ? Icons.mic : Icons.pause),
                      ),
                    if (_recording) const SizedBox(width: 20),
                    GestureDetector(
                      onTap: _recording ? _stop : _start,
                      child: Container(
                        width: 84,
                        height: 84,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: _recording
                              ? Colors.redAccent
                              : AppColors.green,
                          boxShadow: [
                            BoxShadow(
                              color:
                                  (_recording
                                          ? Colors.redAccent
                                          : AppColors.green)
                                      .withValues(alpha: 0.35),
                              blurRadius: 18,
                              spreadRadius: 2,
                            ),
                          ],
                        ),
                        child: Icon(
                          _recording ? Icons.stop : Icons.mic,
                          color: Colors.white,
                          size: 40,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          const Text(
            'My Recordings',
            style: TextStyle(
              fontFamily: AppFonts.heading,
              fontSize: 16,
              color: AppColors.green,
            ),
          ),
          const SizedBox(height: 8),
          if (_files.isEmpty)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: Text('No recordings yet')),
            ),
          for (final file in _files)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: SoftCard(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                child: Row(
                  children: [
                    IconButton.filled(
                      style: IconButton.styleFrom(
                        backgroundColor: AppColors.green,
                      ),
                      tooltip: tr(_playingPath == file.path ? 'Stop' : 'Play'),
                      icon: Icon(
                        _playingPath == file.path
                            ? Icons.stop
                            : Icons.play_arrow,
                      ),
                      onPressed: () => _togglePlay(file),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _label(file),
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              color: AppColors.text,
                            ),
                          ),
                          Text(
                            _size(file),
                            style: const TextStyle(
                              fontSize: 15,
                              color: AppColors.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: tr('Delete'),
                      icon: const Icon(
                        Icons.delete_outline,
                        color: Colors.redAccent,
                      ),
                      onPressed: () => _delete(file),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
