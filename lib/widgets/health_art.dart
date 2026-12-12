import '../theme/app_theme.dart';
import 'dart:math';

import 'package:flutter/material.dart';

/// The drawings of the Health page: the wheel at the top and one picture for
/// each part of the daily routine.

/// A ring in four quarters, clockwise from the top. Each quarter fills as its
/// part of the routine gets done.
class HealthWheelPainter extends CustomPainter {
  HealthWheelPainter(this.values, this.colors);

  /// How full each quarter is, 0 to 1.
  final List<double> values;
  final List<Color> colors;

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 18.0;
    // The space left between two quarters, in radians.
    const gap = 0.32;
    const sweep = pi / 2 - gap;
    final rect = (Offset.zero & size).deflate(stroke / 2);
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < values.length; i++) {
      final start = -pi / 2 + i * pi / 2 + gap / 2;
      canvas.drawArc(
        rect,
        start,
        sweep,
        false,
        line..color = colors[i].withValues(alpha: 0.36),
      );
      final value = values[i].clamp(0.0, 1.0);
      if (value > 0) {
        canvas.drawArc(
          rect,
          start,
          sweep * value,
          false,
          line..color = colors[i],
        );
      }
    }
  }

  @override
  bool shouldRepaint(HealthWheelPainter old) => true;
}

/// Water filling a card from the bottom, with two moving waves.
class WavePainter extends CustomPainter {
  WavePainter({required this.level, required this.color, required this.motion})
    : super(repaint: motion);

  /// How high the water stands, 0 to 1.
  final double level;
  final Color color;
  final Animation<double> motion;

  @override
  void paint(Canvas canvas, Size size) {
    // An empty glass still shows a little water at the bottom.
    final top = size.height * (1 - (0.07 + 0.93 * level.clamp(0.0, 1.0)));
    for (final (shift, alpha) in [(pi, 0.18), (0.0, 0.28)]) {
      final path = Path()..moveTo(0, size.height);
      for (var x = 0.0; x <= size.width + 4; x += 4) {
        final angle = x / size.width * 2 * pi + motion.value * 2 * pi + shift;
        path.lineTo(x, top + sin(angle) * 6);
      }
      path
        ..lineTo(size.width, size.height)
        ..close();
      canvas.drawPath(path, Paint()..color = color.withValues(alpha: alpha));
    }
  }

  @override
  bool shouldRepaint(WavePainter old) =>
      old.level != level || old.color != color;
}

/// A plate in three slices (morning, afternoon, evening). A slice is coloured
/// once that meal is eaten.
class PlatePainter extends CustomPainter {
  PlatePainter({required this.eaten, required this.color});

  final List<bool> eaten;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final centre = size.center(Offset.zero);
    final radius = size.shortestSide / 2;
    canvas.drawCircle(centre, radius, Paint()..color = Colors.white);
    final slice = 2 * pi / eaten.length;
    final rect = Rect.fromCircle(center: centre, radius: radius - 7);
    for (var i = 0; i < eaten.length; i++) {
      canvas.drawArc(
        rect,
        -pi / 2 + i * slice + 0.05,
        slice - 0.1,
        true,
        Paint()..color = color.withValues(alpha: eaten[i] ? 1 : 0.18),
      );
    }
    canvas.drawCircle(centre, radius * 0.28, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(PlatePainter old) => true;
}

/// Rising steps, one for each activity. A step is coloured once it is done.
class StairsPainter extends CustomPainter {
  StairsPainter({required this.done, required this.color});

  final List<bool> done;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    const space = 8.0;
    final width = (size.width - space * (done.length - 1)) / done.length;
    for (var i = 0; i < done.length; i++) {
      final height = size.height * (i + 1.4) / (done.length + 0.4);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(
            i * (width + space),
            size.height - height,
            width,
            height,
          ),
          const Radius.circular(12),
        ),
        Paint()..color = color.withValues(alpha: done[i] ? 1 : 0.2),
      );
    }
  }

  @override
  bool shouldRepaint(StairsPainter old) => true;
}

/// Rings that grow and shrink slowly, like calm breathing.
class BreathPainter extends CustomPainter {
  BreathPainter({required this.done, required this.color, required this.motion})
    : super(repaint: motion);

  final bool done;
  final Color color;
  final Animation<double> motion;

  @override
  void paint(Canvas canvas, Size size) {
    final centre = size.center(Offset.zero);
    final breath = 0.9 + 0.1 * sin(motion.value * 2 * pi);
    final radius = size.shortestSide / 2;
    for (final (part, alpha) in [(1.0, 0.12), (0.74, 0.2), (0.48, 0.34)]) {
      canvas.drawCircle(
        centre,
        radius * part * breath,
        Paint()..color = color.withValues(alpha: alpha),
      );
    }
    canvas.drawCircle(centre, radius * 0.24, Paint()..color = color);
    if (!done) return;
    // A tick in the middle once the session is done.
    final r = radius * 0.24;
    canvas.drawPath(
      Path()
        ..moveTo(centre.dx - r * 0.5, centre.dy)
        ..lineTo(centre.dx - r * 0.1, centre.dy + r * 0.4)
        ..lineTo(centre.dx + r * 0.55, centre.dy - r * 0.35),
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(BreathPainter old) =>
      old.done != done || old.color != color;
}

/// A drinking glass that holds water up to [level], with a moving surface.
class GlassPainter extends CustomPainter {
  GlassPainter({required this.level, required this.motion})
    : super(repaint: motion);

  /// How full the glass is, 0 to 1.
  final double level;
  final Animation<double> motion;

  @override
  void paint(Canvas canvas, Size size) {
    // Wider at the top than at the bottom, with round lower corners.
    final inset = size.width * 0.13;
    final glass = Path()
      ..moveTo(0, 0)
      ..lineTo(inset, size.height - 18)
      ..quadraticBezierTo(inset + 2, size.height, inset + 22, size.height)
      ..lineTo(size.width - inset - 22, size.height)
      ..quadraticBezierTo(
        size.width - inset - 2,
        size.height,
        size.width - inset,
        size.height - 18,
      )
      ..lineTo(size.width, 0);
    canvas.drawPath(
      glass,
      Paint()..color = Colors.white.withValues(alpha: 0.1),
    );
    final full = level.clamp(0.0, 1.0);
    if (full > 0) {
      canvas.save();
      canvas.clipPath(glass);
      // A full glass stops a little below the rim.
      final top = size.height * (1 - 0.92 * full);
      for (final (shift, alpha) in [(pi, 0.45), (0.0, 0.85)]) {
        final water = Path()..moveTo(0, size.height);
        for (var x = 0.0; x <= size.width + 4; x += 4) {
          final angle = x / size.width * 2 * pi + motion.value * 2 * pi + shift;
          water.lineTo(x, top + sin(angle) * 5);
        }
        water
          ..lineTo(size.width, size.height)
          ..close();
        canvas.drawPath(
          water,
          Paint()..color = AppColors.fill(const Color(0xFFBDF0CB)).withValues(alpha: alpha),
        );
      }
      canvas.restore();
    }
    canvas.drawPath(
      glass,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(GlassPainter old) => old.level != level;
}

/// An open ring, like a speed meter, that fills up to [value].
class GaugePainter extends CustomPainter {
  GaugePainter(this.value);

  /// 0 to 1.
  final double value;

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 16.0;
    const start = pi * 0.75, sweep = pi * 1.5;
    final rect = (Offset.zero & size).deflate(stroke / 2);
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(
      rect,
      start,
      sweep,
      false,
      line..color = Colors.white.withValues(alpha: 0.18),
    );
    final done = value.clamp(0.0, 1.0);
    if (done > 0) {
      canvas.drawArc(
        rect,
        start,
        sweep * done,
        false,
        line..color = AppColors.tint(const Color(0xFFC6EE8B)),
      );
    }
  }

  @override
  bool shouldRepaint(GaugePainter old) => old.value != value;
}
