import 'dart:async';

import 'package:flutter/material.dart' hide Text;

import '../widgets/app_text.dart';

import 'package:url_launcher/url_launcher.dart';
import 'package:youtube_player_iframe/youtube_player_iframe.dart';

import '../services/rewards_service.dart';
import '../services/youtube_shorts_service.dart';
import '../theme/app_theme.dart';

/// Plays one YouTube Short inside the app. Every Short watched to the end earns
/// 0.1 gems (the same Short once a day).
class ShortPlayerScreen extends StatefulWidget {
  const ShortPlayerScreen({super.key, required this.short});

  final YoutubeShort short;

  @override
  State<ShortPlayerScreen> createState() => _ShortPlayerScreenState();
}

class _ShortPlayerScreenState extends State<ShortPlayerScreen> {
  late final YoutubePlayerController _controller;
  Timer? _timer;
  StreamSubscription<YoutubePlayerValue>? _sub;
  var _progress = 0.0;
  var _rewarded = false;

  /// YouTube refused to play this Short inside the app.
  var _failed = false;

  @override
  void initState() {
    super.initState();
    _controller = YoutubePlayerController.fromVideoId(
      videoId: widget.short.id,
      autoPlay: true,
      params: const YoutubePlayerParams(
        showControls: true,
        showFullscreenButton: false,
        strictRelatedVideos: true,
      ),
    );
    _sub = _controller.listen((v) {
      if (v.hasError != _failed && mounted) {
        setState(() => _failed = v.hasError);
      }
      if (v.playerState == PlayerState.ended) _finished();
    });
    _timer = Timer.periodic(const Duration(milliseconds: 500), (_) => _tick());
  }

  Future<void> _openInYoutube() => launchUrl(
    Uri.parse('https://www.youtube.com/shorts/${widget.short.id}'),
    mode: LaunchMode.externalApplication,
  );

  var _busy = false;
  var _farthest = 0.0; // the most of the Short (0 to 1) reached so far

  /// Moves the progress bar along with the Short, and finishes it when the
  /// end is reached. YouTube does not always report "ended" for a Short, so
  /// the position is checked too: at the end, or after the Short restarts.
  Future<void> _tick() async {
    if (_rewarded || _busy || _failed) return;
    _busy = true;
    try {
      final length = await _controller.duration;
      final at = await _controller.currentTime;
      if (!mounted || _rewarded || length <= 0) return;
      final share = (at / length).clamp(0.0, 1.0);
      final restarted = _farthest > 0.85 && share < 0.3;
      if (share > _farthest) _farthest = share;
      setState(() => _progress = _farthest);
      if (_farthest >= 0.97 || restarted) _finished();
    } catch (_) {
      // The player is not ready yet; try again on the next tick.
    } finally {
      _busy = false;
    }
  }

  /// The whole Short has been watched: add the coins and say so.
  Future<void> _finished() async {
    if (_rewarded || !mounted) return;
    _rewarded = true;
    _timer?.cancel();
    final earned = appRewards.watchShort(widget.short.id);
    setState(() => _progress = 1);
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        icon: Icon(
          Icons.monetization_on,
          color: AppColors.accent,
          size: 44,
        ),
        title: Text(earned > 0 ? '+$earned gems added' : 'Short watched'),
        content: Text(
          earned > 0
              ? 'You watched the whole Short.\nTotal: ${appRewards.coins} gems'
              : 'No new gems: already counted today,\nor today\'s limit is reached.\n'
                    'Total: ${appRewards.coins} gems',
          textAlign: TextAlign.center,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    _sub?.cancel();
    _controller.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: Text(
          widget.short.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(color: Colors.white, fontSize: 16),
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              LinearProgressIndicator(
                value: _progress,
                minHeight: 6,
                borderRadius: BorderRadius.circular(3),
              ),
              const SizedBox(height: 8),
              Text(
                _rewarded
                    ? 'Total: ${appRewards.coins} gems'
                    : 'Watch the whole Short to earn gems',
                style: const TextStyle(color: Colors.white70, fontSize: 13),
              ),
            ],
          ),
        ),
      ),
      body: SafeArea(
        child: Center(
          child: _failed
              ? Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.error_outline,
                        color: Colors.white70,
                        size: 48,
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'This Short cannot be played inside the app.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.white, fontSize: 16),
                      ),
                      const SizedBox(height: 16),
                      FilledButton.icon(
                        onPressed: _openInYoutube,
                        icon: const Icon(Icons.open_in_new),
                        label: const Text('Open in YouTube'),
                      ),
                    ],
                  ),
                )
              : YoutubePlayer(controller: _controller, aspectRatio: 9 / 16),
        ),
      ),
    );
  }
}
