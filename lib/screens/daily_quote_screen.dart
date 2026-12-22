import 'package:flutter/material.dart' hide Text;
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/daily_quotes.dart';
import '../services/language_service.dart';
import '../theme/app_theme.dart';
import '../widgets/app_text.dart';

const _seenKey = 'daily_quote_seen';

/// The dark green of the night sky picture, also used while the app starts.
const _night = Color(0xFF03150D);

/// True only the first time it is asked on each day: the caller must then show
/// today's quote.
Future<bool> takeDailyQuote() async {
  final now = DateTime.now();
  final today = '${now.year}-${now.month}-${now.day}';
  try {
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getString(_seenKey) == today) return false;
    await prefs.setString(_seenKey, today);
    return true;
  } catch (_) {
    // Storage is not available: open the app without the quote.
    return false;
  }
}

/// Opens today's quote over the app, if it was not shown yet today.
Future<void> showDailyQuoteIfNew(BuildContext context) async {
  final now = DateTime.now();
  if (!await takeDailyQuote() || !context.mounted) return;
  await Navigator.of(context).push(
    PageRouteBuilder<void>(
      pageBuilder: (_, _, _) => DailyQuoteScreen(date: now),
      transitionDuration: Duration.zero,
      reverseTransitionDuration: Duration.zero,
    ),
  );
}

class DailyQuoteScreen extends StatelessWidget {
  const DailyQuoteScreen({super.key, required this.date, this.nextPage});

  final DateTime date;

  /// The page Continue opens when the quote is the app's first screen. Without
  /// it, Continue just closes the quote.
  final WidgetBuilder? nextPage;

  void _continue(BuildContext context) {
    HapticFeedback.selectionClick();
    final next = nextPage;
    if (next == null) {
      Navigator.pop(context);
    } else {
      Navigator.pushReplacement(
        context,
        PageRouteBuilder<void>(
          pageBuilder: (context, _, _) => next(context),
          transitionDuration: Duration.zero,
          reverseTransitionDuration: Duration.zero,
        ),
      );
    }
  }

  Future<void> _share(BuildContext context) async {
    // Tablets need to know where to open the share sheet from.
    final box = context.findRenderObject() as RenderBox?;
    await SharePlus.instance.share(
      ShareParams(
        text: '"${tr(quoteFor(date))}"\n\n— Sanjeevi',
        sharePositionOrigin: box == null
            ? null
            : box.localToGlobal(Offset.zero) & box.size,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // White time and battery icons over the dark sky.
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(
        statusBarColor: Colors.transparent,
      ),
      child: Scaffold(
        backgroundColor: _night,
        body: Stack(
          fit: StackFit.expand,
          children: [
            Image.asset('assets/images/universe.jpg', fit: BoxFit.cover),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color(0x99000000),
                    Color(0x55000000),
                    Color(0xCC000000),
                  ],
                ),
              ),
            ),
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: Column(
                  children: [
                    Expanded(
                      child: Center(
                        // Scrolls on small screens or with large text.
                        child: SingleChildScrollView(
                          child: Column(
                            children: [
                              const Icon(
                                LucideIcons.quote,
                                size: 40,
                                color: Colors.white70,
                              ),
                              const SizedBox(height: 24),
                              Text(
                                quoteFor(date),
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontFamily: AppFonts.heading,
                                  fontSize: 30,
                                  height: 1.35,
                                  color: Colors.white,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    Builder(
                      builder: (context) => OutlinedButton.icon(
                        onPressed: () => _share(context),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          side: const BorderSide(color: Colors.white70),
                          minimumSize: const Size.fromHeight(48),
                        ),
                        icon: const Icon(LucideIcons.share2, size: 18),
                        label: const Text('Share'),
                      ),
                    ),
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: () => _continue(context),
                      style: FilledButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: _night,
                        minimumSize: const Size.fromHeight(48),
                      ),
                      child: const Text('Continue'),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
