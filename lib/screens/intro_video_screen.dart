import 'package:flutter/material.dart' hide Text;

import '../widgets/app_text.dart';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:video_player/video_player.dart';

import '../services/auth_service.dart';
import '../services/error_log_service.dart';
import '../theme/app_theme.dart';
import 'register_screen.dart';
import 'main_shell.dart';

/// The ASF promo video shown every time the app opens. When it ends, or the
/// member taps Skip, the app goes on to the Home page (or Login when the
/// member is not signed in).
class IntroVideoScreen extends StatefulWidget {
  const IntroVideoScreen({super.key});

  static const asset = 'assets/media/ASF.mp4';
  static const _seenKey = 'introSeen';

  /// True once the video has been shown on this phone: it plays only on the
  /// very first open of the app.
  static Future<bool> seen() async {
    try {
      final p = await SharedPreferences.getInstance();
      return p.getBool(_seenKey) ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<void> markSeen() async {
    try {
      final p = await SharedPreferences.getInstance();
      await p.setBool(_seenKey, true);
    } catch (_) {}
  }

  /// The page after the video: Home when signed in, otherwise Register.
  static Widget nextPage() =>
      appAuth.isLoggedIn ? const MainShell() : const RegisterScreen();

  @override
  State<IntroVideoScreen> createState() => _IntroVideoScreenState();
}

class _IntroVideoScreenState extends State<IntroVideoScreen> {
  final _controller = VideoPlayerController.asset(IntroVideoScreen.asset);
  bool _ready = false;
  bool _left = false;

  @override
  void initState() {
    super.initState();
    _start();
  }

  Future<void> _start() async {
    // Counts as seen as soon as it starts, so it never plays a second time.
    await IntroVideoScreen.markSeen();
    try {
      await _controller.initialize();
      _controller.addListener(_onTick);
      await _controller.play();
      if (mounted) setState(() => _ready = true);
    } catch (e, s) {
      // A video that cannot play must never block the app.
      appErrorLog.add('Intro video', e, s);
      _continue();
    }
  }

  void _onTick() {
    final v = _controller.value;
    if (v.hasError) {
      appErrorLog.add('Intro video', v.errorDescription ?? 'Playback error');
      _continue();
    } else if (v.isInitialized && v.position >= v.duration) {
      _continue();
    }
  }

  /// Goes to Home (signed in) or Register, once.
  void _continue() {
    if (_left || !mounted) return;
    _left = true;
    _controller.removeListener(_onTick);
    Navigator.of(context).pushReplacement(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 400),
        pageBuilder: (_, _, _) => IntroVideoScreen.nextPage(),
        transitionsBuilder: (_, animation, _, child) =>
            FadeTransition(opacity: animation, child: child),
      ),
    );
  }

  @override
  void dispose() {
    _controller.removeListener(_onTick);
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          if (_ready)
            // Fills the whole screen (a thin edge may be cropped).
            SizedBox.expand(
              child: FittedBox(
                fit: BoxFit.cover,
                child: SizedBox(
                  width: _controller.value.size.width,
                  height: _controller.value.size.height,
                  child: VideoPlayer(_controller),
                ),
              ),
            )
          else
            const Center(
              child: CircularProgressIndicator(color: AppColors.greenLight),
            ),
          if (_ready)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: VideoProgressIndicator(
                _controller,
                allowScrubbing: false,
                padding: EdgeInsets.zero,
                colors: const VideoProgressColors(
                  playedColor: AppColors.greenLight,
                  bufferedColor: Colors.white24,
                  backgroundColor: Colors.white12,
                ),
              ),
            ),
          SafeArea(
            child: Align(
              alignment: Alignment.topRight,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: TextButton(
                  onPressed: _continue,
                  style: TextButton.styleFrom(
                    backgroundColor: Colors.black54,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 8,
                    ),
                  ),
                  child: const Text(
                    'Skip',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
