import 'dart:async';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart' show MethodChannel;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import 'api_service.dart';
import 'auth_service.dart';
import 'error_log_service.dart';
import 'meditation_alarm_service.dart';
import 'notification_service.dart';
import 'settings_service.dart';

/// Push notifications from the server (chat messages, new programs and
/// sessions). The phone gets a token from Firebase, and the server stores it
/// for the signed-in member.
///
/// When the app is closed or in the background Android shows the push by
/// itself. While the app is open Firebase shows nothing, so this shows it.
class PushService {
  static const _channelId = 'push_messages';
  static const _system = MethodChannel('asf/system');

  String? _token;
  String? _sentFor; // the login token the push token was sent with
  bool _started = false;

  /// Call once, after Firebase and the local notification plugin are ready.
  Future<void> start() async {
    if (_started || kIsWeb) return;
    _started = true;
    try {
      final fm = FirebaseMessaging.instance;
      // A tap on a push, with the app in the background or closed.
      FirebaseMessaging.onMessageOpenedApp.listen(_opened);
      final first = await fm.getInitialMessage();
      if (first != null) _opened(first);
      // Android 13+ and iPhone ask the member here.
      await fm.requestPermission();
      await _createChannel();
      // getToken/onTokenRefresh are marked deprecated, but they still give
      // the FCM token our server sends pushes to. The newer onRegistered gives
      // a Firebase Installation ID instead, which this server does not use.
      // ignore: deprecated_member_use
      _token = await fm.getToken();
      // ignore: deprecated_member_use
      fm.onTokenRefresh.listen((t) {
        _token = t;
        _sentFor = null;
        unawaited(register());
      });
      FirebaseMessaging.onMessage.listen(_showInApp);
      // Send the token again whenever the member logs in or out.
      appAuth.addListener(() => unawaited(register()));
      await register();
    } catch (e, s) {
      appErrorLog.add('Push', e, s);
    }
  }

  Future<void> _createChannel() async {
    final android = FlutterLocalNotificationsPlugin()
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    await android?.createNotificationChannel(
      const AndroidNotificationChannel(
        _channelId,
        'Messages and updates',
        description: 'Chat messages, new programs and sessions',
        importance: Importance.max,
        playSound: true,
        enableVibration: true,
      ),
    );
  }

  /// Gives the server this phone's token for the signed-in member.
  Future<void> register() async {
    final login = appAuth.token;
    final t = _token;
    if (!appSettings.pushNotifications) return;
    if (t == null || login == null || _sentFor == login) return;
    try {
      await ApiService.postJson('/devices', {'token': t}, token: login);
      _sentFor = login;
    } catch (e, s) {
      appErrorLog.add('Push', e, s);
    }
  }

  /// True when the phone lets this app show notifications.
  Future<bool> allowed() async {
    if (kIsWeb) return true;
    try {
      final android = FlutterLocalNotificationsPlugin()
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      return await android?.areNotificationsEnabled() ?? true;
    } catch (_) {
      return true;
    }
  }

  /// Asks the phone for the notification permission (the system popup).
  /// Returns true when notifications are allowed afterwards.
  Future<bool> askPermission() async {
    try {
      await FirebaseMessaging.instance.requestPermission();
    } catch (e, s) {
      appErrorLog.add('Push', e, s);
    }
    return allowed();
  }

  /// The "Push Notifications" switch in Settings. On: asks the permission and
  /// tells the server this phone wants pushes. Off: the server stops sending.
  /// Returns false when the phone does not allow notifications yet.
  Future<bool> setEnabled(bool on) async {
    appSettings.setPush(on);
    if (!on) {
      await unregister();
      return true;
    }
    final ok = await askPermission();
    _sentFor = null;
    await register();
    return ok;
  }

  Future<void> openNotificationSettings() => _open('notificationSettings');

  /// The phone's battery list: set this app to "Unrestricted" / "Don't
  /// optimise", or some phones stop its notifications.
  Future<void> openBatterySettings() => _open('batterySettings');

  Future<void> _open(String page) async {
    try {
      await _system.invokeMethod<bool>(page);
    } catch (e, s) {
      appErrorLog.add('Push', e, s);
    }
  }

  /// Logout: the server stops sending this member's pushes to this phone.
  Future<void> unregister() async {
    final login = appAuth.token;
    final t = _token;
    _sentFor = null;
    if (t == null || login == null) return;
    try {
      await ApiService.deleteJson(
        '/devices?token=${Uri.encodeQueryComponent(t)}',
        token: login,
      );
    } catch (_) {
      // The server may be unreachable; the token is replaced at next login.
    }
  }

  /// A "New session" push carries the class title as its text.
  void _opened(RemoteMessage m) {
    if (m.data['type'] != 'session') return;
    appAlarm.onOpenSession?.call(m.notification?.body ?? '');
  }

  Future<void> _showInApp(RemoteMessage m) async {
    if (!appSettings.pushNotifications) return;
    final n = m.notification;
    if (n == null) return;
    final title = n.title ?? 'Aanandha Sanjeevanam';
    final body = n.body ?? '';
    final type = m.data['type'];
    appNotifications.receive(
      title: title,
      body: body,
      kind: (type == 'session' || type == 'program')
          ? NotificationKind.session
          : NotificationKind.general,
    );
    await FlutterLocalNotificationsPlugin().show(
      id: m.hashCode & 0x3fffffff,
      title: title,
      body: body,
      payload: type == 'session'
          ? '${MeditationAlarm.sessionPayload}$body'
          : null,
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          _channelId,
          'Messages and updates',
          importance: Importance.max,
          priority: Priority.high,
          playSound: true,
          enableVibration: true,
        ),
      ),
    );
  }
}

final appPush = PushService();
