import 'package:flutter/material.dart' hide Text;

import 'app_text.dart';

import '../theme/app_theme.dart';
import 'ui.dart';

/// "Coins this week": a line graph of the coins earned on each of the last
/// seven days, with today on the right.
class CoinsChart extends StatelessWidget {
  const CoinsChart({super.key, required this.values});

  /// Coins for Monday to Saturday of this week (six class days).
  final List<int> values;

  static const _dayNames = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];

  @override
  Widget build(BuildContext context) {
    final total = values.fold<int>(0, (a, b) => a + b);
    // Index of today in the Monday-Saturday row (-1 on Sunday).
    final todayIndex = DateTime.now().weekday - 1;
    final labels = [for (var i = 0; i < values.length; i++) _dayNames[i]];
    return SoftCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.show_chart, color: AppColors.green),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Coins this week',
                  style: TextStyle(
                    fontFamily: AppFonts.heading,
                    fontSize: 18,
                    color: AppColors.text,
                  ),
                ),
              ),
              Text(
                '$total',
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: AppColors.green,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 110,
            width: double.infinity,
            child: CustomPaint(painter: _LinePainter(values, todayIndex)),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              for (var i = 0; i < labels.length; i++)
                Expanded(
                  child: Text(
                    labels[i],
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: i == todayIndex
                          ? FontWeight.w800
                          : FontWeight.w600,
                      color: i == todayIndex
                          ? AppColors.green
                          : AppColors.muted,
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _LinePainter extends CustomPainter {
  _LinePainter(this.values, this.todayIndex);

  final List<int> values;
  final int todayIndex;

  @override
  void paint(Canvas canvas, Size size) {
    const topPad = 18.0;
    const bottomPad = 6.0;
    final n = values.length;
    if (n < 2) return;
    final maxV = values.fold<int>(0, (a, b) => a > b ? a : b);
    final scale = maxV == 0 ? 1 : maxV;
    final h = size.height - topPad - bottomPad;
    final slot = size.width / n;

    final points = [
      for (var i = 0; i < n; i++)
        Offset(slot * i + slot / 2, topPad + h * (1 - values[i] / scale)),
    ];

    // Light guide lines.
    final grid = Paint()
      ..color = AppColors.border
      ..strokeWidth = 1;
    for (final y in [topPad, topPad + h / 2, topPad + h]) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), grid);
    }

    final line = Path()..moveTo(points.first.dx, points.first.dy);
    for (final p in points.skip(1)) {
      line.lineTo(p.dx, p.dy);
    }

    // Soft fill under the line.
    final fill = Path.from(line)
      ..lineTo(points.last.dx, topPad + h)
      ..lineTo(points.first.dx, topPad + h)
      ..close();
    canvas.drawPath(
      fill,
      Paint()..color = AppColors.green.withValues(alpha: 0.12),
    );

    canvas.drawPath(
      line,
      Paint()
        ..color = AppColors.green
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeJoin = StrokeJoin.round
        ..strokeCap = StrokeCap.round,
    );

    // A dot per day, with the coins above it when there are some.
    for (var i = 0; i < n; i++) {
      final today = i == todayIndex;
      canvas.drawCircle(
        points[i],
        today ? 6 : 4.5,
        Paint()..color = today ? AppColors.greenDark : AppColors.green,
      );
      canvas.drawCircle(
        points[i],
        today ? 6 : 4.5,
        Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
      if (values[i] > 0) {
        final tp = TextPainter(
          text: TextSpan(
            text: '${values[i]}',
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: AppColors.text,
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        tp.paint(canvas, points[i] - Offset(tp.width / 2, tp.height + 8));
      }
    }
  }

  @override
  bool shouldRepaint(_LinePainter old) =>
      old.values != values || old.todayIndex != todayIndex;
}
