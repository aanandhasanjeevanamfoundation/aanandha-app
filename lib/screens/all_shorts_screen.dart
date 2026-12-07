import 'package:flutter/material.dart' hide Text;

import '../widgets/app_text.dart';

import '../services/youtube_shorts_service.dart';
import '../theme/app_theme.dart';
import '../widgets/plain_app_bar.dart';
import '../widgets/short_tile.dart';
import 'short_player_screen.dart';

/// "View All" for Shorts: every YouTube Short of the channel in a grid.
class AllShortsScreen extends StatefulWidget {
  const AllShortsScreen({super.key});

  @override
  State<AllShortsScreen> createState() => _AllShortsScreenState();
}

class _AllShortsScreenState extends State<AllShortsScreen> {
  @override
  void initState() {
    super.initState();
    // Pull down for the newest, but also refresh when the page opens.
    youtubeShorts.load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: plainAppBar('Shorts'),
      body: ListenableBuilder(
        listenable: youtubeShorts,
        builder: (context, _) {
          final items = youtubeShorts.items;
          if (items.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'No shorts yet.\nCheck your internet and try again.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 16, color: AppColors.muted),
                ),
              ),
            );
          }
          return GridView.builder(
            padding: const EdgeInsets.all(16),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 14,
              mainAxisSpacing: 14,
              // Tall picture + two lines of title.
              childAspectRatio: 0.6,
            ),
            itemCount: items.length,
            itemBuilder: (_, i) {
              final s = items[i];
              return ShortTile(
                title: s.title,
                image: s.thumbnail,
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => ShortPlayerScreen(short: s),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
