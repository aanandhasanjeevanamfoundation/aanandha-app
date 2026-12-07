import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

import '../data/mock_data.dart';
import 'ui.dart';

/// The picture of an article. Shows its photo (web link or asset) and keeps
/// the painted nature scene underneath while it loads or when there is no
/// internet.
///
/// With [whole] the picture is shown completely (nothing is cut off), on a
/// soft blurred copy of itself. Without it the picture fills the box and
/// its edges may be cropped, which suits small thumbnails.
class ArticleImage extends StatelessWidget {
  const ArticleImage({
    super.key,
    required this.article,
    required this.height,
    this.radius = 12,
    this.showSun = true,
    this.whole = false,
  });

  final Article article;
  final double height;
  final double radius;
  final bool showSun;
  final bool whole;

  Widget _picture(String url, BoxFit fit, Alignment alignment) {
    const none = SizedBox.shrink();
    return url.startsWith('http')
        ? Image.network(
            url,
            fit: fit,
            alignment: alignment,
            errorBuilder: (_, _, _) => none,
          )
        : Image.asset(
            url,
            fit: fit,
            alignment: alignment,
            errorBuilder: (_, _, _) => none,
          );
  }

  @override
  Widget build(BuildContext context) {
    final url = article.image;
    final has = url != null && url.isNotEmpty;
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: SizedBox(
        height: height,
        width: double.infinity,
        child: LayoutBuilder(
          builder: (context, box) => Stack(
            fit: StackFit.expand,
            children: [
              NatureArt(
                colors: article.colors,
                icon: article.icon,
                height: height,
                radius: 0,
                showSun: showSun,
              ),
              if (has && whole) ...[
                // A soft blurred copy fills the sides.
                ImageFiltered(
                  imageFilter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                  child: _picture(url, BoxFit.cover, Alignment.center),
                ),
                _picture(url, BoxFit.contain, Alignment.center),
              ] else if (has)
                _picture(url, BoxFit.cover, const Alignment(0, -0.15)),
            ],
          ),
        ),
      ),
    );
  }
}
