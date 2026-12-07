import 'dart:async';

import 'package:flutter/material.dart' hide Text;

import '../widgets/app_text.dart';

import '../theme/app_theme.dart';
import '../widgets/ui.dart';
import 'intro_video_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer(const Duration(milliseconds: 1500), () {
      if (!mounted) return;
      // Logo first, then the promo video, then Home (or Login).
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const IntroVideoScreen()),
      );
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: AppColors.cream,
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                BrandLogo(width: 160),
                SizedBox(height: 24),
                Text(
                  'Health  •  Mind  •  Happiness',
                  style: TextStyle(color: AppColors.green, fontSize: 15),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
