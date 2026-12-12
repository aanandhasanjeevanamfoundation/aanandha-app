import '../theme/app_theme.dart';
import 'package:flutter/material.dart';

/// Painted landscape: sky, glowing sun, layered mountains, pines and a
/// meditating figure. Used instead of photographs.
class NatureScenePainter extends CustomPainter {
  const NatureScenePainter({required this.colors, this.showSun = true});

  /// Sky colours from the top; the last colour tints the land.
  final List<Color> colors;

  /// Draws the sun and the meditating figure; text-heavy banners turn it off.
  final bool showSun;

  static Color get _ink => AppColors.tint(const Color(0xFF1E3A2F));

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final land = colors.last;
    final variant = colors.first.toARGB32() % 3;

    // Sky.
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: colors,
        ).createShader(Offset.zero & size),
    );

    // Sun with a soft glow.
    final sun = Offset(w * (0.68 + variant * 0.06), h * 0.42);
    if (showSun) {
      canvas.drawCircle(
        sun,
        h * 0.32,
        Paint()
          ..shader = RadialGradient(
            colors: [
              Colors.white.withValues(alpha: 0.55),
              Colors.white.withValues(alpha: 0),
            ],
          ).createShader(Rect.fromCircle(center: sun, radius: h * 0.32)),
      );
      canvas.drawCircle(
        sun,
        h * 0.075,
        Paint()..color = Colors.white.withValues(alpha: 0.85),
      );
    }

    // Mountain ranges, far to near.
    const ridges = [
      [0.00, -0.10, -0.04, -0.13, -0.05],
      [0.00, -0.05, -0.11, -0.03, -0.09],
      [0.00, -0.08, -0.02, -0.10, -0.03],
    ];
    final tones = [
      Color.lerp(land, Colors.white, 0.55)!,
      Color.lerp(land, Colors.white, 0.28)!,
      Color.lerp(land, _ink, 0.15)!,
    ];
    final bases = [0.60, 0.70, 0.80];
    for (var i = 0; i < 3; i++) {
      final heights = ridges[(i + variant) % 3];
      _ridge(canvas, size, h * bases[i], heights, tones[i]);
    }

    // Pines on the left.
    for (final (x, s) in [(0.07, 1.0), (0.15, 0.75), (0.22, 0.9)]) {
      _pine(canvas, Offset(w * x, h * 0.9), h * 0.26 * s);
    }

    // Foreground hill.
    final hill = Path()
      ..moveTo(0, h)
      ..lineTo(0, h * 0.9)
      ..quadraticBezierTo(w * 0.5, h * 0.8, w, h * 0.9)
      ..lineTo(w, h)
      ..close();
    canvas.drawPath(hill, Paint()..color = Color.lerp(land, _ink, 0.55)!);

    if (showSun) _figure(canvas, Offset(w * 0.78, h * 0.885), h * 0.2);
  }

  void _ridge(
    Canvas canvas,
    Size size,
    double baseY,
    List<double> heights,
    Color color,
  ) {
    final w = size.width;
    final step = w / (heights.length - 1);
    final path = Path()..moveTo(0, size.height);
    path.lineTo(0, baseY + heights.first * size.height);
    for (var i = 1; i < heights.length; i++) {
      final prev = Offset(step * (i - 1), baseY + heights[i - 1] * size.height);
      final next = Offset(step * i, baseY + heights[i] * size.height);
      final mid = Offset((prev.dx + next.dx) / 2, (prev.dy + next.dy) / 2);
      path.quadraticBezierTo(prev.dx + step * 0.25, prev.dy, mid.dx, mid.dy);
      path.quadraticBezierTo(next.dx - step * 0.25, next.dy, next.dx, next.dy);
    }
    path
      ..lineTo(w, size.height)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
  }

  void _pine(Canvas canvas, Offset base, double height) {
    final paint = Paint()..color = _ink.withValues(alpha: 0.8);
    for (var i = 0; i < 3; i++) {
      final top = base.dy - height + i * height * 0.26;
      final bottom = top + height * 0.5;
      final half = height * (0.14 + i * 0.07);
      canvas.drawPath(
        Path()
          ..moveTo(base.dx, top)
          ..lineTo(base.dx - half, bottom)
          ..lineTo(base.dx + half, bottom)
          ..close(),
        paint,
      );
    }
    canvas.drawRect(
      Rect.fromCenter(
        center: Offset(base.dx, base.dy - height * 0.04),
        width: height * 0.06,
        height: height * 0.1,
      ),
      paint,
    );
  }

  void _figure(Canvas canvas, Offset base, double s) {
    final paint = Paint()..color = _ink;
    // Crossed legs.
    canvas.drawOval(
      Rect.fromCenter(center: base, width: s * 1.1, height: s * 0.26),
      paint,
    );
    // Body.
    canvas.drawPath(
      Path()
        ..moveTo(base.dx - s * 0.2, base.dy - s * 0.04)
        ..quadraticBezierTo(
          base.dx - s * 0.26,
          base.dy - s * 0.5,
          base.dx - s * 0.08,
          base.dy - s * 0.62,
        )
        ..lineTo(base.dx + s * 0.08, base.dy - s * 0.62)
        ..quadraticBezierTo(
          base.dx + s * 0.26,
          base.dy - s * 0.5,
          base.dx + s * 0.2,
          base.dy - s * 0.04,
        )
        ..close(),
      paint,
    );
    // Head.
    canvas.drawCircle(Offset(base.dx, base.dy - s * 0.76), s * 0.13, paint);
  }

  @override
  bool shouldRepaint(NatureScenePainter old) =>
      old.colors != colors || old.showSun != showSun;
}
