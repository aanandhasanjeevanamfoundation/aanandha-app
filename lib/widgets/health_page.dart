import 'package:flutter/material.dart' hide Text;
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../theme/app_theme.dart';
import 'app_text.dart';

/// The green shades of the four parts of the daily routine, all from the app's
/// theme. A part keeps its shade on the Health page and on its own page.
class HealthTones {
  static Color get water => AppColors.green;
  static Color get food => AppColors.tint(const Color(0xFF1C6B2B));
  static Color get activity => AppColors.greenDark;
  static Color get meditation => AppColors.tint(const Color(0xFF0B4A38));
}

/// The frame of a routine page: a rounded top in the part's [color] with the
/// back button, the [title] and the page's own [hero], then [children].
class HealthPage extends StatelessWidget {
  const HealthPage({
    super.key,
    required this.title,
    required this.color,
    required this.hero,
    required this.children,
  });

  final String title;
  final Color color;
  final Widget hero;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    // On a wide screen (laptop) keep the content phone width, centred.
    final side =
        16 + ((MediaQuery.sizeOf(context).width - 520).clamp(0.0, 4000.0) / 2);
    final top = MediaQuery.paddingOf(context).top;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: AppColors.cream,
        body: Stack(
          children: [
            ListView(
              padding: EdgeInsets.only(
                bottom: 24 + MediaQuery.paddingOf(context).bottom,
              ),
              children: [
                Container(
                  padding: EdgeInsets.fromLTRB(side, top + 8, side, 24),
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: const BorderRadius.vertical(
                      bottom: Radius.circular(40),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [_bar(context), const SizedBox(height: 14), hero],
                  ),
                ),
                Padding(
                  padding: EdgeInsets.fromLTRB(side, 18, side, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: children,
                  ),
                ),
              ],
            ),
            // Keeps the phone's clock readable while the page scrolls.
            Positioned(
              left: 0,
              right: 0,
              top: 0,
              height: top,
              child: ColoredBox(color: color),
            ),
          ],
        ),
      ),
    );
  }

  /// The back button on the left and the title in the middle.
  Widget _bar(BuildContext context) {
    return Row(
      children: [
        Material(
          color: Colors.white.withValues(alpha: 0.16),
          shape: const CircleBorder(),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: () => Navigator.of(context).maybePop(),
            child: const SizedBox(
              width: 44,
              height: 44,
              child: Icon(LucideIcons.arrowLeft, size: 22, color: Colors.white),
            ),
          ),
        ),
        Expanded(
          child: Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontFamily: AppFonts.heading,
              fontSize: 22,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
        ),
        // As wide as the back button, so the title sits in the middle.
        const SizedBox(width: 44),
      ],
    );
  }
}

/// A section title on a routine page.
class HealthHeading extends StatelessWidget {
  const HealthHeading(this.title, {super.key});

  final String title;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Text(
      title,
      style: TextStyle(
        fontFamily: AppFonts.heading,
        fontSize: 19,
        fontWeight: FontWeight.w700,
        color: AppColors.accentDark,
      ),
    ),
  );
}

/// The small advice at the foot of a routine page.
class HealthNote extends StatelessWidget {
  const HealthNote(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 18),
    child: Text(
      text,
      textAlign: TextAlign.center,
      style: TextStyle(fontSize: 12.5, color: AppColors.muted),
    ),
  );
}

/// Runs an animation round and round for a moving picture. It stays still when
/// the phone is set to remove animations.
class Looping extends StatefulWidget {
  const Looping({super.key, required this.builder});

  final Widget Function(BuildContext context, Animation<double> motion) builder;

  @override
  State<Looping> createState() => _LoopingState();
}

class _LoopingState extends State<Looping> with SingleTickerProviderStateMixin {
  late final AnimationController _motion = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 4),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _motion.stop();
    } else if (!_motion.isAnimating) {
      _motion.repeat();
    }
  }

  @override
  void dispose() {
    _motion.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      RepaintBoundary(child: widget.builder(context, _motion));
}
