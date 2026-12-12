import 'package:flutter/material.dart' hide Text;
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:video_player/video_player.dart';

import '../data/live_schedule.dart';
import '../services/api_service.dart';
import '../services/audio_service.dart';
import '../services/auth_service.dart';
import '../services/community_service.dart';
import '../services/error_log_service.dart';
import '../services/language_service.dart';
import '../theme/app_theme.dart';
import '../widgets/app_text.dart';
import '../widgets/plain_app_bar.dart';
import '../widgets/ui.dart';

/// The Zoom recordings of the daily class. The server keeps them for a few days
/// and then deletes them. An admin can delete one sooner.
class RecordingsScreen extends StatefulWidget {
  const RecordingsScreen({super.key});

  @override
  State<RecordingsScreen> createState() => _RecordingsScreenState();
}

class _RecordingsScreenState extends State<RecordingsScreen> {
  List<Map<String, dynamic>>? _items;
  String? _error;
  var _isAdmin = false;

  @override
  void initState() {
    super.initState();
    _load();
    _checkAdmin();
  }

  Future<void> _checkAdmin() async {
    if (appAuth.token == null) return;
    try {
      final admin = await CommunityService.isAdmin();
      if (mounted) setState(() => _isAdmin = admin);
    } catch (_) {
      // Without the server the delete button simply stays hidden.
    }
  }

  Future<void> _load() async {
    try {
      final list = await ApiService.getList(
        '/recordings',
        token: appAuth.token,
      );
      if (!mounted) return;
      setState(() {
        _items = list.cast<Map<String, dynamic>>();
        _error = null;
      });
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'Could not reach the server');
    }
  }

  Future<void> _delete(Map<String, dynamic> item) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete recording'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (yes != true) return;
    try {
      await ApiService.deleteJson(
        '/recordings/${item['id']}',
        token: appAuth.token,
      );
      await _load();
    } on ApiException catch (e) {
      if (mounted) showSnack(context, e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final items = _items;
    return Scaffold(
      appBar: plainAppBar('Class Recordings'),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(14),
          children: [
            if (_error != null)
              Center(child: Text(_error!, textAlign: TextAlign.center))
            else if (items == null)
              const Center(child: CircularProgressIndicator())
            else if (items.isEmpty)
              const Center(child: Text('No recordings yet'))
            else
              for (final item in items) ...[
                _card(item),
                const SizedBox(height: 10),
              ],
          ],
        ),
      ),
    );
  }

  Widget _card(Map<String, dynamic> item) {
    final start = DateTime.parse(item['startedAt'] as String).toLocal();
    final until = DateTime.parse(item['expiresAt'] as String).toLocal();
    final time = TimeOfDay.fromDateTime(start).format(context);
    return SoftCard(
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => _PlayerScreen(
            id: item['id'] as int,
            title: item['title'] as String,
          ),
        ),
      ),
      child: Row(
        children: [
          Icon(LucideIcons.circlePlay, size: 36, color: AppColors.accent),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item['title'] as String,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: AppColors.text,
                  ),
                ),
                Text(
                  '${LiveSlot.dayText(start)}   |   $time   |   '
                  '${item['minutes']} min',
                  style: TextStyle(fontSize: 13, color: AppColors.muted),
                ),
                Text(
                  trWith('Available till {}', LiveSlot.dayText(until)),
                  style: TextStyle(fontSize: 13, color: AppColors.muted),
                ),
              ],
            ),
          ),
          if (_isAdmin)
            IconButton(
              tooltip: tr('Delete recording'),
              onPressed: () => _delete(item),
              icon: const Icon(LucideIcons.trash2, color: AppColors.live),
            ),
        ],
      ),
    );
  }
}

class _PlayerScreen extends StatefulWidget {
  const _PlayerScreen({required this.id, required this.title});

  final int id;
  final String title;

  @override
  State<_PlayerScreen> createState() => _PlayerScreenState();
}

class _PlayerScreenState extends State<_PlayerScreen> {
  VideoPlayerController? _video;
  String? _error;

  @override
  void initState() {
    super.initState();
    _open();
  }

  Future<void> _open() async {
    try {
      // The link works only for a few hours, so a new one is asked every time.
      final r = await ApiService.getJson(
        '/recordings/${widget.id}/url',
        token: appAuth.token,
      );
      if (!mounted) return;
      final video = VideoPlayerController.networkUrl(
        Uri.parse(r['url'] as String),
      );
      _video = video;
      await video.initialize();
      if (!mounted) return;
      if (appAudio.playing) await appAudio.pause();
      await video.play();
      if (mounted) setState(() {});
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (e, s) {
      appErrorLog.add('Recording', e, s);
      if (mounted) setState(() => _error = 'Could not play this video');
    }
  }

  @override
  void dispose() {
    _video?.dispose();
    super.dispose();
  }

  String _clock(Duration d) {
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return d.inHours > 0 ? '${d.inHours}:$m:$s' : '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final video = _video;
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(backgroundColor: Colors.black, title: Text(widget.title)),
      body: Center(
        child: _error != null
            ? Text(_error!, style: const TextStyle(color: Colors.white))
            : video == null || !video.value.isInitialized
            ? const CircularProgressIndicator()
            : ValueListenableBuilder<VideoPlayerValue>(
                valueListenable: video,
                builder: (context, value, _) => Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Flexible(
                      child: AspectRatio(
                        aspectRatio: value.aspectRatio,
                        child: VideoPlayer(video),
                      ),
                    ),
                    VideoProgressIndicator(
                      video,
                      allowScrubbing: true,
                      padding: const EdgeInsets.all(14),
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        IconButton(
                          iconSize: 48,
                          color: Colors.white,
                          onPressed: () =>
                              value.isPlaying ? video.pause() : video.play(),
                          icon: Icon(
                            value.isPlaying
                                ? Icons.pause_circle
                                : Icons.play_circle,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Text(
                          '${_clock(value.position)} / '
                          '${_clock(value.duration)}',
                          style: const TextStyle(color: Colors.white),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}
