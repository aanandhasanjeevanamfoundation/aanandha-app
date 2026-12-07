import 'dart:async';
import 'dart:ui';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';

import 'firebase_web_options.dart';
import 'screens/intro_video_screen.dart';
import 'screens/meditation_sound_screen.dart';
import 'services/api_service.dart';
import 'services/language_service.dart';
import 'services/auth_service.dart';
import 'services/error_log_service.dart';
import 'services/meditation_alarm_service.dart';
import 'services/notification_service.dart';
import 'services/profile_service.dart';
import 'services/push_service.dart';
import 'services/rewards_service.dart';
import 'services/saved_articles.dart';
import 'services/settings_service.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Draw the first screen at once; the saved data loads behind it.
  runApp(const _Boot());
}

/// Shows a plain logo screen straight away while the app loads, then opens
/// the app. This removes the long blank wait when the app starts.
class _Boot extends StatefulWidget {
  const _Boot();

  @override
  State<_Boot> createState() => _BootState();
}

class _BootState extends State<_Boot> with WidgetsBindingObserver {
  late final Future<bool> _ready = _load();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Class coins depend on how long the member is away in the class.
    if (state == AppLifecycleState.resumed) appRewards.appShown();
    if (state == AppLifecycleState.paused) appRewards.appHidden();
    // Back on screen: make sure the alarms are set with the latest permission.
    if (state == AppLifecycleState.resumed) appAlarm.refresh();
  }

  /// Loads what the first screen needs. Returns true when the intro video
  /// must be shown (first open only).
  Future<bool> _load() async {
    await appErrorLog.load();
    // Screen errors and any other uncaught errors go to the Error Log page.
    FlutterError.onError = (details) {
      FlutterError.presentError(details);
      appErrorLog.add('Screen', details.exception, details.stack);
    };
    PlatformDispatcher.instance.onError = (error, stack) {
      appErrorLog.add('App', error, stack);
      return true;
    };
    // These only read saved settings, so they run together (faster start).
    final results = await Future.wait<Object?>([
      ApiService.loadServer(),
      appAuth.load(),
      appSettings.load(),
      appLanguage.load(),
      appProfile.load(),
      appNotifications.load(),
      savedArticles.load(),
      appRewards.load(),
      IntroVideoScreen.seen(),
    ]);
    // Tapping the meditation alarm opens the meditation page.
    appAlarm.onOpenMeditation = () => _navKey.currentState?.push(
      MaterialPageRoute<void>(builder: (_) => const MeditationSoundScreen()),
    );
    // Not needed for the first screen: start them after it is up.
    unawaited(_loadLater());
    return results.last != true;
  }

  Future<void> _loadLater() async {
    try {
      await Firebase.initializeApp(
        // Android/iOS read google-services.json / GoogleService-Info.plist.
        options: kIsWeb ? firebaseWebOptions : null,
      );
    } catch (e, s) {
      // Without Firebase set up the app still opens; only OTP is unavailable.
      appErrorLog.add('Firebase', e, s);
    }
    await appAlarm.load();
    // After the alarm service: both use the same notification plugin.
    await appPush.start();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<bool>(
      future: _ready,
      builder: (context, snap) {
        if (!snap.hasData) {
          return const Directionality(
            textDirection: TextDirection.ltr,
            // Same green as the phone's start screen, so it looks like one.
            child: ColoredBox(
              color: Color(0xFF2D4326),
              child: Center(
                child: Image(
                  image: AssetImage('assets/images/logo.webp'),
                  width: 160,
                ),
              ),
            ),
          );
        }
        return MyApp(showIntro: snap.data!);
      },
    );
  }
}

final _navKey = GlobalKey<NavigatorState>();

class MyApp extends StatelessWidget {
  const MyApp({super.key, required this.showIntro});

  /// The intro video plays only the first time the app is opened.
  final bool showIntro;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: _navKey,
      title: 'Aara',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      builder: (context, child) => ListenableBuilder(
        listenable: appSettings,
        builder: (context, _) {
          final mq = MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(appSettings.textSize.scale));
          // On a laptop or other wide screen show the app at phone width in
          // the middle, so every screen is laid out the same as on a phone.
          if (mq.size.width > 600) {
            const phoneWidth = 440.0;
            return ColoredBox(
              color: const Color(0xFFE6ECE6),
              child: Center(
                child: SizedBox(
                  width: phoneWidth,
                  child: MediaQuery(
                    data: mq.copyWith(size: Size(phoneWidth, mq.size.height)),
                    child: ClipRect(child: child!),
                  ),
                ),
              ),
            );
          }
          return MediaQuery(data: mq, child: child!);
        },
      ),
      home: showIntro ? const IntroVideoScreen() : IntroVideoScreen.nextPage(),
    );
  }
}
