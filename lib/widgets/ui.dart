import 'package:flutter/material.dart' hide Text;

import 'app_text.dart';

import '../services/rewards_service.dart';
import '../theme/app_theme.dart';
import 'nature_scene.dart';

void showSnack(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

/// Tells the member how many coins an activity added and the new total, or
/// that the coins of that activity were already earned today.
void showCoinSnack(BuildContext context, String what, int earned) {
  if (earned > 0) {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        icon: const Icon(
          Icons.monetization_on,
          color: AppColors.green,
          size: 52,
        ),
        title: Text('+$earned coins added'),
        content: Text(
          '$what\nTotal: ${appRewards.coins} coins'
          '${appRewards.currentStreak > 0 ? '\nDay ${appRewards.currentStreak} streak' : ''}',
          textAlign: TextAlign.center,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('OK'),
          ),
        ],
      ),
    );
    return;
  }
  showSnack(
    context,
    appRewards.dailyLimitReached
        ? '$what. Daily limit of $dailyCoinLimit coins reached  |  Total: ${appRewards.coins} coins'
        : '$what. Coins for this were already added today  |  Total: ${appRewards.coins} coins',
  );
}

/// Painted landscape used instead of photographs. [icon] is unused and kept
/// only so existing callers still compile.
class NatureArt extends StatelessWidget {
  const NatureArt({
    super.key,
    required this.colors,
    this.icon = Icons.self_improvement,
    this.height = 160,
    this.radius = 16,
    this.showSun = true,
    this.child,
  });

  final List<Color> colors;
  final IconData icon;
  final double height;
  final double radius;
  final bool showSun;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: SizedBox(
        height: height,
        width: double.infinity,
        child: Stack(
          fit: StackFit.expand,
          children: [
            CustomPaint(
              painter: NatureScenePainter(colors: colors, showSun: showSun),
            ),
            ?child,
          ],
        ),
      ),
    );
  }
}

/// Cream rounded card with a thin border.
class SoftCard extends StatelessWidget {
  const SoftCard({
    super.key,
    required this.child,
    this.onTap,
    this.color,
    this.padding = const EdgeInsets.all(14),
    this.shadow = true,
  });

  final Widget child;
  final VoidCallback? onTap;
  final Color? color;
  final EdgeInsets padding;

  /// Set false for a flat card with no shadow.
  final bool shadow;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: color ?? AppColors.glass,
        borderRadius: BorderRadius.circular(26),
        boxShadow: shadow ? AppColors.softShadow : null,
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(26),
        child: InkWell(
          borderRadius: BorderRadius.circular(26),
          onTap: onTap,
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}

class IconBadge extends StatelessWidget {
  const IconBadge({
    super.key,
    required this.icon,
    this.color = AppColors.green,
    this.size = 44,
  });

  final IconData icon;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color.withValues(alpha: 0.14),
      ),
      child: Icon(icon, color: color, size: size * 0.5),
    );
  }
}

/// Round avatar showing the first letter of a member's name.
class MemberAvatar extends StatelessWidget {
  const MemberAvatar({super.key, required this.name, this.radius = 20});

  final String name;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return CircleAvatar(
      radius: radius,
      backgroundColor: AppColors.mint,
      child: Text(
        name.isEmpty ? '?' : name[0].toUpperCase(),
        style: const TextStyle(
          color: AppColors.green,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class StatusChip extends StatelessWidget {
  const StatusChip(this.label, {super.key, this.color = AppColors.green});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: const TextStyle(color: Colors.white, fontSize: 15),
      ),
    );
  }
}

const _logoAsset = 'assets/images/logo.webp';

/// The app logo: a rounded green square with the white meditating figure.
class BrandLogo extends StatelessWidget {
  const BrandLogo({super.key, this.width, this.height});

  final double? width;
  final double? height;

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      _logoAsset,
      width: width,
      height: height,
      fit: BoxFit.contain,
    );
  }
}

/// Compact header logo: the green emblem with the white tree, then the name
/// in the logo green. Readable at app bar size, unlike the full banner.
class BrandHeader extends StatelessWidget {
  const BrandHeader({super.key});

  @override
  Widget build(BuildContext context) {
    // Fixed text size so the name fits between the menu and the icons.
    return MediaQuery.withNoTextScaling(
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          BrandEmblem(size: 46),
          SizedBox(width: 10),
          Flexible(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Aanandha Sanjeevanam',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: AppFonts.heading,
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: AppColors.green,
                  ),
                ),
                Text(
                  'Aanma Aanandham',
                  maxLines: 1,
                  style: TextStyle(fontSize: 13, color: AppColors.green),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Only the round tree emblem, cropped from the full logo.
class BrandEmblem extends StatelessWidget {
  const BrandEmblem({super.key, this.size = 40});

  final double size;

  @override
  Widget build(BuildContext context) {
    // The emblem is the left 433 x 444 px of the 2113 x 444 logo.
    return SizedBox(
      width: size,
      height: size,
      child: ClipOval(
        child: FittedBox(
          fit: BoxFit.cover,
          alignment: Alignment.centerLeft,
          child: ClipRect(
            child: Align(
              alignment: Alignment.centerLeft,
              widthFactor: 433 / 2113,
              child: Image.asset('assets/images/logo_full.webp', height: 444),
            ),
          ),
        ),
      ),
    );
  }
}

/// Fades and slides each item in one after the other when the page opens.
class FadeSlideIn extends StatelessWidget {
  const FadeSlideIn({super.key, required this.index, required this.child});

  final int index;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 350 + index * 90),
      curve: Curves.easeOutCubic,
      builder: (context, t, child) => Opacity(
        opacity: t,
        child: Transform.translate(
          offset: Offset(0, (1 - t) * 24),
          child: child,
        ),
      ),
      child: child,
    );
  }
}
