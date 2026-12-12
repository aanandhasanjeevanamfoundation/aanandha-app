import 'package:flutter/material.dart' hide Text;
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../widgets/app_text.dart';

import '../services/audio_service.dart';
import '../services/rewards_service.dart';
import '../theme/app_theme.dart';
import '../widgets/plain_app_bar.dart';
import '../widgets/sound_card.dart';
import '../widgets/ui.dart';

/// Audio-only sessions that every member can play.
class FreeSessionsScreen extends StatefulWidget {
  const FreeSessionsScreen({super.key});

  @override
  State<FreeSessionsScreen> createState() => _FreeSessionsScreenState();
}

class _FreeSessionsScreenState extends State<FreeSessionsScreen> {
  @override
  void initState() {
    super.initState();
    appAudio.addListener(_onAudio);
  }

  @override
  void dispose() {
    appAudio.removeListener(_onAudio);
    super.dispose();
  }

  /// Coins are earned after listening to a session for a minute (or most of
  /// it when it is shorter), not just by opening this page.
  void _onAudio() {
    if (!appAudio.playing || appRewards.isDone('shorts')) return;
    final total = appAudio.duration;
    final need = (total > Duration.zero && total < const Duration(seconds: 75))
        ? total * 0.8
        : const Duration(seconds: 60);
    if (appAudio.position < need) return;
    final earned = appRewards.complete('shorts');
    if (mounted) showCoinSnack(context, 'Session listened', earned);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: plainAppBar('Free Session'),
      body: ListView(
        padding: const EdgeInsets.all(14),
        children: [
          SoftCard(
            color: AppColors.freeTint,
            child: Row(
              children: [
                Icon(LucideIcons.headphones, color: AppColors.free),
                SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Audio-only recorded sessions. Tap a session to play it, '
                    'drag the bar to jump to any point.',
                    style: TextStyle(fontSize: 15),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          for (final track in soundTracks) ...[
            SoundCard(
              track: track,
              loop: false,
              showProgress: true,
              badge: 'Free',
              accent: AppColors.free,
              tint: AppColors.freeTint,
            ),
            const SizedBox(height: 10),
          ],
        ],
      ),
    );
  }
}
