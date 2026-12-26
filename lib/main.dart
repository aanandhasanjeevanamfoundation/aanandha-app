import 'dart:async';
import 'dart:ui';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart' show kIsWeb, kReleaseMode;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'firebase_web_options.dart';
import 'services/remote_data.dart';
import 'screens/live_sessions_screen.dart';
import 'screens/daily_quote_screen.dart';
import 'screens/intro_video_screen.dart';
import 'screens/login_screen.dart';
import 'screens/meditation_sound_screen.dart';
import 'data/live_schedule.dart';
import 'screens/session_countdown_screen.dart';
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
  // The screens are made for an upright phone; turning the phone sideways
  // would stretch and misalign them. Only the Zoom class page may go wide
  // (it sets its own orientation and comes back here).
  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  // Draw the first screen at once; the saved data loads behind it.
  runApp(const _Boot());
}

const _sky = AssetImage('assets/images/universe.jpg');

/// Shows the night sky straight away while the app loads, then opens the app.
class _Boot extends StatefulWidget {
  const _Boot();

  @override
  State<_Boot> createState() => _BootState();
}

class _BootState extends State<_Boot> with WidgetsBindingObserver {
  late final Future<bool> _ready = _load();

  /// Today's quote is not shown yet, so the app opens on it.
  bool _quoteDue = false;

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

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Ready in memory, so the quote screen does not blink when it opens.
    precacheImage(_sky, context);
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
    MeditationSoundScreen.onNotificationTap(
      () => appAlarm.onOpenMeditation?.call(),
    );
    // Tapping the morning class reminder opens the live class page.
    appAlarm.onOpenLive = () {
      if (!appAuth.isLoggedIn) return;
      // Straight into the daily class: it joins the Zoom meeting by itself.
      // No daily class is fixed any more; only sessions added on the server.
      final all = [...liveSlots, ...serverSlots];
      if (all.isEmpty) return;
      final slot = all.firstWhere(
        (s) => s.awardsAttendance,
        orElse: () => all.first,
      );
      _navKey.currentState?.push(
        MaterialPageRoute<void>(
          builder: (_) => SessionCountdownScreen(
            title: slot.title,
            startsAt: slot.nextStart(),
            awardsAttendance: slot.awardsAttendance,
            classLength: Duration(minutes: slot.minutes),
            zoomUrl: slot.zoomUrl,
            autoJoin: true,
          ),
        ),
      );
    };
    // Tapping a "New session" notification opens that class and joins it as
    // soon as joining is open (10 minutes before it starts).
    appAlarm.onOpenSession = (title) async {
      if (!appAuth.isLoggedIn) return;
      (LiveSlot, DateTime)? find() => upcomingSlots()
          .where((e) => e.$1.title == title)
          .firstOrNull;
      var found = find();
      if (found == null) {
        // Just added: ask the server for it.
        await appData.refresh();
        found = find();
      }
      final match = found;
      _navKey.currentState?.push(
        MaterialPageRoute<void>(
          builder: (_) => match == null
              ? const LiveSessionsScreen()
              : SessionCountdownScreen(
                  title: match.$1.title,
                  startsAt: match.$2,
                  awardsAttendance: match.$1.awardsAttendance,
                  classLength: Duration(minutes: match.$1.minutes),
                  zoomUrl: match.$1.zoomUrl,
                  autoJoin: true,
                ),
        ),
      );
    };
    // The saved login stopped working: go to the Login page and say why.
    appAuth.onSessionExpired = () {
      final navigator = _navKey.currentState;
      if (navigator == null) return;
      ScaffoldMessenger.of(navigator.context).showSnackBar(
        SnackBar(
          content: Text(tr('Your login has expired. Please login again.')),
        ),
      );
      navigator.pushAndRemoveUntil(
        MaterialPageRoute<void>(builder: (_) => const LoginScreen()),
        (_) => false,
      );
    };
    final showIntro = results.last != true;
    // The quote is for signed-in members and leads straight to Home. A new
    // member gets the intro video and Register first, and sees the quote on
    // reaching Home. A test build opens on the quote every time, so it can be
    // checked; the released app shows it once a day.
    if (!showIntro && appAuth.isLoggedIn) {
      _quoteDue = await takeDailyQuote() || !kReleaseMode;
    }
    // Not needed for the first screen: start them after it is up.
    unawaited(_loadLater());
    return showIntro;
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
          // The same sky as the quote screen, so the quote just appears on it.
          return ColoredBox(
            color: AppColors.tint(const Color(0xFF03150D)),
            child: SizedBox.expand(
              child: Image(image: _sky, fit: BoxFit.cover),
            ),
          );
        }
        return MyApp(showIntro: snap.data!, quoteDue: _quoteDue);
      },
    );
  }
}

final _navKey = GlobalKey<NavigatorState>();

class MyApp extends StatelessWidget {
  const MyApp({super.key, required this.showIntro, this.quoteDue = false});

  /// The intro video plays only the first time the app is opened.
  final bool showIntro;

  /// Open on today's quote.
  final bool quoteDue;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appSettings,
      builder: (context, _) {
        _repaintOnThemeChange(context);
        return _app();
      },
    );
  }

  static (bool, ThemeColor)? _shownTheme;

  /// Many widgets read [AppColors] directly and are not rebuilt by a Theme
  /// change, so after one every widget is built again. Open pages stay open.
  static void _repaintOnThemeChange(BuildContext context) {
    final now = (appSettings.darkMode, appSettings.themeColor);
    final before = _shownTheme;
    _shownTheme = now;
    if (before == null || before == now) return;
    void visit(Element e) {
      e.markNeedsBuild();
      e.visitChildren(visit);
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (context.mounted) (context as Element).visitChildren(visit);
    });
  }

  Widget _app() {
    return MaterialApp(
      navigatorKey: _navKey,
      title: 'Sanjeevi',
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
              color: AppColors.cream,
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
      home: showIntro
          ? const IntroVideoScreen()
          : quoteDue
          ? DailyQuoteScreen(
              date: DateTime.now(),
              nextPage: (_) => IntroVideoScreen.nextPage(),
            )
          : IntroVideoScreen.nextPage(),
    );
  }
}
