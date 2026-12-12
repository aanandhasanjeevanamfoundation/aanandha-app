import 'package:flutter/material.dart' hide Text;
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../widgets/app_text.dart';

import '../services/audio_service.dart';
import '../theme/app_theme.dart';
import '../widgets/sound_card.dart';
import '../widgets/ui.dart';
import 'live_sessions_screen.dart';
import 'recordings_screen.dart';

/// Premium library for members: audio sessions play here, live sessions
/// open in Zoom.
class PremiumSessionsScreen extends StatelessWidget {
  const PremiumSessionsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Premium Session')),
      body: ListView(
        padding: const EdgeInsets.all(14),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              gradient: LinearGradient(
                colors: [AppColors.greenDark, AppColors.greenLight],
              ),
            ),
            child: Row(
              children: [
                Icon(LucideIcons.crown, color: AppColors.gold, size: 32),
                SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Premium Member',
                        style: TextStyle(
                          fontFamily: AppFonts.heading,
                          color: Colors.white,
                          fontSize: 18,
                        ),
                      ),
                      Text(
                        'Active till 16 Oct 2027',
                        style: TextStyle(color: Colors.white70, fontSize: 15),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          SoftCard(
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const LiveSessionsScreen()),
            ),
            child: Row(
              children: [
                IconBadge(
                  icon: LucideIcons.video,
                  size: 48,
                  color: AppColors.live,
                ),
                SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Live Zoom Sessions',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: AppColors.text,
                        ),
                      ),
                      Text(
                        'Join live video sessions with the teacher',
                        style: TextStyle(fontSize: 15, color: AppColors.muted),
                      ),
                    ],
                  ),
                ),
                Icon(LucideIcons.chevronRight, color: AppColors.muted),
              ],
            ),
          ),
          const SizedBox(height: 10),
          SoftCard(
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const RecordingsScreen()),
            ),
            child: Row(
              children: [
                Icon(LucideIcons.circlePlay, color: AppColors.accent),
                const SizedBox(width: 12),
                const Expanded(child: Text('Class Recordings')),
                Icon(LucideIcons.chevronRight, color: AppColors.muted),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Text(
            'Audio Sessions',
            style: TextStyle(
              fontFamily: AppFonts.heading,
              fontSize: 16,
              color: AppColors.premium,
            ),
          ),
          const SizedBox(height: 8),
          for (final track in soundTracks) ...[
            SoundCard(
              track: track,
              loop: false,
              showProgress: true,
              badge: 'Premium',
              accent: AppColors.premium,
              tint: AppColors.premiumTint,
            ),
            const SizedBox(height: 10),
          ],
        ],
      ),
    );
  }
}
