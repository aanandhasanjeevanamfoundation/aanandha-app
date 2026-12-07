import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'settings_service.dart';

enum NotificationKind { general, session, event }

class AppNotification {
  const AppNotification({
    required this.id,
    required this.title,
    required this.body,
    required this.time,
    this.kind = NotificationKind.general,
    this.read = false,
  });

  final String id;
  final String title;
  final String body;
  final DateTime time;
  final NotificationKind kind;
  final bool read;

  AppNotification copyWith({bool? read}) => AppNotification(
    id: id,
    title: title,
    body: body,
    time: time,
    kind: kind,
    read: read ?? this.read,
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'title': title,
    'body': body,
    'time': time.millisecondsSinceEpoch,
    'kind': kind.name,
    'read': read,
  };

  static AppNotification fromJson(Map<String, dynamic> json) => AppNotification(
    id: json['id'] as String,
    title: json['title'] as String,
    body: json['body'] as String,
    time: DateTime.fromMillisecondsSinceEpoch(json['time'] as int),
    kind: NotificationKind.values.firstWhere(
      (k) => k.name == json['kind'],
      orElse: () => NotificationKind.general,
    ),
    read: json['read'] as bool? ?? false,
  );
}

/// Notifications received by the app, newest first, saved on the device.
///
/// A push service (for example Firebase Cloud Messaging) should call
/// [receive] for every message it gets, so the bell badge and the list
/// update without any other change.
class NotificationStore extends ChangeNotifier {
  final List<AppNotification> _items = [];
  SharedPreferences? _prefs;

  List<AppNotification> get items => List.unmodifiable(_items);

  int get unreadCount => _items.where((n) => !n.read).length;

  Future<void> load() async {
    try {
      final prefs = _prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString('notifications');
      if (raw != null) {
        final list = jsonDecode(raw) as List<dynamic>;
        _items
          ..clear()
          ..addAll(
            list.map(
              (e) => AppNotification.fromJson(e as Map<String, dynamic>),
            ),
          );
      } else {
        _seedWelcome();
      }
      notifyListeners();
    } catch (_) {
      // Start with an empty list if storage is unavailable.
    }
  }

  void _seedWelcome() {
    final now = DateTime.now();
    _items.addAll([
      AppNotification(
        id: 'welcome-2',
        title: 'Live Zoom Session',
        body: 'Weekly Live Session is every Thursday, 7:00 PM to 8:00 PM.',
        time: now.subtract(const Duration(hours: 1)),
        kind: NotificationKind.session,
      ),
      AppNotification(
        id: 'welcome-1',
        title: 'Welcome to Aanandha Sanjeevanam',
        body: 'Meditate, heal and grow with us every day.',
        time: now.subtract(const Duration(hours: 2)),
      ),
    ]);
    _save();
  }

  /// Adds a notification at the top. Dropped when the member has switched
  /// the matching notification type off in Settings.
  void receive({
    required String title,
    required String body,
    NotificationKind kind = NotificationKind.general,
  }) {
    if (!appSettings.pushNotifications) return;
    if (kind == NotificationKind.session && !appSettings.sessionReminders) {
      return;
    }
    if (kind == NotificationKind.event && !appSettings.eventReminders) return;
    _items.insert(
      0,
      AppNotification(
        id: DateTime.now().microsecondsSinceEpoch.toString(),
        title: title,
        body: body,
        time: DateTime.now(),
        kind: kind,
      ),
    );
    _changed();
  }

  void markRead(String id) {
    final i = _items.indexWhere((n) => n.id == id);
    if (i == -1 || _items[i].read) return;
    _items[i] = _items[i].copyWith(read: true);
    _changed();
  }

  void markAllRead() {
    if (unreadCount == 0) return;
    for (var i = 0; i < _items.length; i++) {
      _items[i] = _items[i].copyWith(read: true);
    }
    _changed();
  }

  void remove(String id) {
    _items.removeWhere((n) => n.id == id);
    _changed();
  }

  void clearAll() {
    _items.clear();
    _changed();
  }

  void _changed() {
    _save();
    notifyListeners();
  }

  void _save() {
    _prefs?.setString(
      'notifications',
      jsonEncode(_items.map((n) => n.toJson()).toList()),
    );
  }
}

final appNotifications = NotificationStore();
