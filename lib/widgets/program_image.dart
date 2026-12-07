import 'package:flutter/material.dart';

import '../data/mock_data.dart';
import '../theme/app_theme.dart';

/// The picture of a program. Shows its photo (a web link, or a file in the
/// app's assets) and falls back to the colour gradient with an icon while it
/// loads, when there is none, or when there is no internet.
class ProgramImage extends StatelessWidget {
  const ProgramImage({
    super.key,
    required this.program,
    this.height,
    this.width,
    this.radius = 12,
    this.iconSize = 30,
    this.cutout = false,
  });

  final ProgramItem program;
  final double? height;
  final double? width;
  final double radius;
  final double iconSize;

  /// For a transparent cut-out picture: show all of it, on top of the card.
  final bool cutout;

  @override
  Widget build(BuildContext context) {
    final url = program.image;
    final fallback = DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: program.colors),
      ),
      child: Center(
        child: Icon(program.icon, color: Colors.white, size: iconSize),
      ),
    );
    final isAsset = url != null && url.isNotEmpty && !url.startsWith('http');
    // The app's own yoga pictures are cut-outs (no background). Show the whole
    // person on the soft green gradient, or on the parent's card for [cutout].
    final asset = isAsset
        ? Image.asset(
            url,
            fit: BoxFit.contain,
            alignment: Alignment.bottomCenter,
            errorBuilder: (_, _, _) => const SizedBox.shrink(),
          )
        : null;
    if (cutout && asset != null) return asset;
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: SizedBox(
        height: height,
        width: width ?? double.infinity,
        child: url == null || url.isEmpty
            ? fallback
            : Stack(
                fit: StackFit.expand,
                children: [
                  if (asset != null)
                    const DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: AppColors.heroGradient,
                      ),
                    )
                  else
                    fallback,
                  asset ??
                      Image.network(
                        url,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => const SizedBox.shrink(),
                      ),
                ],
              ),
      ),
    );
  }
}
