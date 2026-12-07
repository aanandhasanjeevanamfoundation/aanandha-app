import 'package:flutter/material.dart' hide Text;
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../config/hero_images.dart';
import '../data/mock_data.dart';
import '../services/rewards_service.dart';
import '../theme/app_theme.dart';
import 'app_text.dart';

/// A program as a big white card: a photo with a "N-DAY JOURNEY" label and the
/// price (or "Registered"), the title with the day the member is on, a short
/// text, and a progress bar. Used on Home ("Curated Series for You") and on
/// the Programs page.
class ProgramSeriesCard extends StatelessWidget {
  const ProgramSeriesCard({
    super.key,
    required this.program,
    required this.index,
    required this.onTap,
    this.onRegister,
  });

  final ProgramItem program;

  /// Picks the photo, so neighbouring cards do not look the same.
  final int index;
  final VoidCallback onTap;

  /// When given, a "Register" button shows on a program not registered yet.
  final VoidCallback? onRegister;

  @override
  Widget build(BuildContext context) {
    final p = program;
    final total = p.weeks * 7;
    final day = appRewards.programDay(p.title);
    final shown = day == null ? 0 : day.clamp(1, total);
    final about = p.about.split('\n').first;
    final photo = heroImages[index % heroImages.length];
    const small = TextStyle(fontSize: 11.5, color: AppColors.muted);
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(30),
          boxShadow: AppColors.softShadow,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(22),
              child: SizedBox(
                height: 140,
                width: double.infinity,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Image.asset(
                      photo,
                      fit: BoxFit.cover,
                      alignment: Alignment(0, index.isEven ? -0.3 : 0.2),
                      cacheWidth: 900,
                      errorBuilder: (_, _, _) =>
                          const ColoredBox(color: AppColors.greenLight),
                    ),
                    Positioned(
                      left: 10,
                      top: 10,
                      child: _pill(
                        '$total-DAY JOURNEY',
                        background: AppColors.greenDark,
                        color: Colors.white,
                        letterSpacing: 0.8,
                        weight: FontWeight.w800,
                        size: 10.5,
                      ),
                    ),
                    Positioned(
                      right: 10,
                      bottom: 10,
                      child: _pill(
                        day != null ? 'Registered' : '₹${p.price}',
                        background: Colors.white,
                        color: AppColors.greenDark,
                        weight: FontWeight.w700,
                        size: 12,
                        icon: day != null ? LucideIcons.check : null,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Expanded(
                  child: Text(
                    p.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 16.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.greenDark,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  day == null ? '${p.weeks} weeks' : 'Day $shown of $total',
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: AppColors.muted,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              about,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 13.5,
                height: 1.35,
                color: AppColors.muted,
              ),
            ),
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: total == 0 ? 0 : shown / total,
                minHeight: 6,
                backgroundColor: AppColors.border,
                color: AppColors.greenDark,
              ),
            ),
            const SizedBox(height: 6),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  day == null ? 'Not started' : '$shown days done',
                  style: small,
                ),
                if (day == null && onRegister != null)
                  GestureDetector(
                    onTap: onRegister,
                    child: const Text(
                      'Register  →',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.green,
                      ),
                    ),
                  )
                else
                  Text(
                    day == null
                        ? 'Tap to see more'
                        : '${total - shown} days remain',
                    style: small,
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  static Widget _pill(
    String text, {
    required Color background,
    required Color color,
    required FontWeight weight,
    required double size,
    double letterSpacing = 0,
    IconData? icon,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13, color: color),
            const SizedBox(width: 4),
          ],
          Text(
            text,
            style: TextStyle(
              fontSize: size,
              letterSpacing: letterSpacing,
              fontWeight: weight,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
