import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// A drawn yoga illustration (a woman meditating, hands joined above her
/// head, between leaves and clouds), in the green theme. It is painted, so it
/// stays sharp at any size and needs no image file.
class YogaIllustration extends StatelessWidget {
  const YogaIllustration({super.key, this.size = 200, this.backdrop = true});

  final double size;

  /// Draws the soft round circle behind the figure.
  final bool backdrop;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: size,
      child: CustomPaint(painter: _YogaPainter(backdrop)),
    );
  }
}

class _YogaPainter extends CustomPainter {
  _YogaPainter(this.backdrop);

  final bool backdrop;

  static Color get _skin => AppColors.fill(const Color(0xFFE9B99A));
  static const _hair = Color(0xFF4A2C2A);

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    Offset p(double x, double y) => Offset(x * s, y * s);
    final fill = Paint()..style = PaintingStyle.fill;

    if (backdrop) {
      canvas.drawCircle(
        p(.5, .5),
        s * .47,
        fill..color = Colors.white.withValues(alpha: 0.55),
      );
    }

    // Clouds.
    void cloud(double x, double y, double w) {
      fill.color = Colors.white.withValues(alpha: 0.9);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: p(x, y), width: w * s, height: .05 * s),
          Radius.circular(.03 * s),
        ),
        fill,
      );
      canvas.drawCircle(p(x - w * .1, y - .02), .035 * s, fill);
      canvas.drawCircle(p(x + w * .12, y - .015), .028 * s, fill);
    }

    cloud(.2, .26, .2);
    cloud(.8, .18, .18);

    // Leaves behind the figure.
    void leaf(double x, double y, double angle, Color c) {
      canvas.save();
      canvas.translate(x * s, y * s);
      canvas.rotate(angle);
      canvas.drawOval(
        Rect.fromCenter(center: Offset.zero, width: .11 * s, height: .3 * s),
        fill..color = c,
      );
      canvas.restore();
    }

    leaf(.22, .66, -.5, AppColors.greenLight.withValues(alpha: 0.75));
    leaf(.15, .72, -1.0, AppColors.green.withValues(alpha: 0.55));
    leaf(.78, .66, .5, AppColors.greenLight.withValues(alpha: 0.75));
    leaf(.85, .72, 1.0, AppColors.green.withValues(alpha: 0.55));

    // Ground.
    canvas.drawOval(
      Rect.fromCenter(center: p(.5, .87), width: .8 * s, height: .11 * s),
      fill..color = AppColors.mint,
    );

    // Crossed legs.
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: p(.5, .77), width: .64 * s, height: .15 * s),
        Radius.circular(.075 * s),
      ),
      fill..color = AppColors.greenLight,
    );
    fill.color = _skin;
    canvas.drawCircle(p(.4, .81), .028 * s, fill);
    canvas.drawCircle(p(.6, .81), .028 * s, fill);

    // Body.
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTRB(.4 * s, .4 * s, .6 * s, .74 * s),
        Radius.circular(.07 * s),
      ),
      fill..color = AppColors.greenDark,
    );
    // Waist skin line.
    canvas.drawRect(
      Rect.fromLTRB(.42 * s, .575 * s, .58 * s, .6 * s),
      fill..color = _skin,
    );

    // Arms: from the shoulders, bent at the elbows, hands joined overhead.
    final arm = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = .045 * s
      ..color = _skin;
    canvas.drawPath(
      Path()
        ..moveTo(.42 * s, .45 * s)
        ..lineTo(.32 * s, .33 * s)
        ..lineTo(.485 * s, .1 * s),
      arm,
    );
    canvas.drawPath(
      Path()
        ..moveTo(.58 * s, .45 * s)
        ..lineTo(.68 * s, .33 * s)
        ..lineTo(.515 * s, .1 * s),
      arm,
    );

    // Head, hair and bun.
    canvas.drawCircle(p(.5, .21), .04 * s, fill..color = _hair);
    canvas.drawCircle(p(.5, .295), .08 * s, fill..color = _hair);
    canvas.drawCircle(p(.5, .31), .07 * s, fill..color = _skin);
  }

  @override
  bool shouldRepaint(covariant _YogaPainter old) => old.backdrop != backdrop;
}
