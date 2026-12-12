import 'package:flutter/material.dart' hide Text;
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'app_text.dart';

import '../services/audio_service.dart';
import '../theme/app_theme.dart';
import 'ui.dart';

/// One playable sound or session with a play / pause button and, for the
/// track that is playing, a progress bar.
class SoundCard extends StatelessWidget {
  SoundCard({
    super.key,
    required this.track,
    this.loop = true,
    this.showProgress = false,
    this.badge,
    Color? accent,
    Color? tint,
  }) : _accent = accent, _tint = tint;

  final SoundTrack track;
  final bool loop;
  final bool showProgress;
  final String? badge;

  /// Color of the icon, badge, play button and progress bar.
  Color get accent => _accent ?? AppColors.accent;
  final Color? _accent;

  /// Card background while this track is playing.
  Color get tint => _tint ?? AppColors.mint;
  final Color? _tint;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appAudio,
      builder: (context, _) {
        final active = appAudio.isCurrent(track);
        final playing = active && appAudio.playing;
        final total = appAudio.duration.inMilliseconds;
        final progress = active && total > 0
            ? (appAudio.position.inMilliseconds / total).clamp(0.0, 1.0)
            : 0.0;
        return SoftCard(
          color: active ? tint : AppColors.card,
          onTap: () => appAudio.toggle(track, loop: loop),
          child: Column(
            children: [
              Row(
                children: [
                  Container(
                    width: 60,
                    height: 60,
                    clipBehavior: Clip.antiAlias,
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: track.image == null
                        ? Icon(track.icon, size: 28, color: accent)
                        : Image.asset(
                            track.image!,
                            cacheHeight: 220,
                            fit: BoxFit.cover,
                            // Keeps the bowl and the striker in view.
                            alignment: const Alignment(0.4, 0),
                            errorBuilder: (_, _, _) =>
                                Icon(track.icon, size: 28, color: accent),
                          ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          track.title,
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: AppColors.text,
                          ),
                        ),
                        Text(
                          track.subtitle,
                          style: TextStyle(
                            fontSize: 15,
                            color: AppColors.muted,
                          ),
                        ),
                        if (badge != null) ...[
                          const SizedBox(height: 6),
                          StatusChip(badge!, color: accent),
                        ],
                      ],
                    ),
                  ),
                  GestureDetector(
                    onTap: () => appAudio.toggle(track, loop: loop),
                    child: Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: accent,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        playing ? LucideIcons.pause : LucideIcons.play,
                        size: 20,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
              if (showProgress && active) ...[
                const SizedBox(height: 10),
                Slider(
                  value: progress,
                  activeColor: accent,
                  onChanged: total == 0
                      ? null
                      : (v) => appAudio.seek(
                          Duration(milliseconds: (v * total).round()),
                        ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        formatDuration(appAudio.position),
                        style: const TextStyle(fontSize: 14),
                      ),
                      Text(
                        formatDuration(appAudio.duration),
                        style: const TextStyle(fontSize: 14),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}
