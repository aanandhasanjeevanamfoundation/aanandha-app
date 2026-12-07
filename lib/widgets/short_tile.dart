import 'package:flutter/material.dart' hide Text;

import 'app_text.dart';

import '../theme/app_theme.dart';

/// One Short: a tall picture with a play icon and a two line title. Used in
/// the Home row and in the View All grid, so both look the same. It fills the
/// space it is given.
class ShortTile extends StatelessWidget {
  const ShortTile({
    super.key,
    required this.title,
    required this.onTap,
    this.image,
    this.colors,
    this.badge,
    this.onDark = false,
  });

  final String title;
  final VoidCallback onTap;

  /// YouTube thumbnail, or null to show only the colour gradient.
  final String? image;
  final List<Color>? colors;
  final String? badge;

  /// White title, for a tile that sits straight on a dark background.
  final bool onDark;

  @override
  Widget build(BuildContext context) {
    final gradient = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: colors ?? const [AppColors.greenLight, AppColors.greenDark],
    );
    return GestureDetector(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  DecoratedBox(decoration: BoxDecoration(gradient: gradient)),
                  if (image != null)
                    Image.network(
                      image!,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => const SizedBox.shrink(),
                    ),
                  // Darker at the bottom so the play icon is easy to see.
                  const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Colors.transparent, Colors.black45],
                      ),
                    ),
                  ),
                  const Positioned(
                    left: 6,
                    bottom: 6,
                    child: Icon(
                      Icons.play_circle_fill,
                      color: Colors.white,
                      size: 22,
                    ),
                  ),
                  if (badge != null)
                    Positioned(
                      right: 8,
                      bottom: 8,
                      child: Text(
                        badge!,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 6),
          SizedBox(
            height: 34,
            child: Text(
              title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 13,
                height: 1.25,
                fontWeight: FontWeight.w700,
                color: onDark ? Colors.white : AppColors.text,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
