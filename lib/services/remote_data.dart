import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/live_schedule.dart';
import '../data/mock_data.dart';
import '../data/special_days.dart';
import 'api_service.dart';
import 'error_log_service.dart';

/// Loads programs and community posts from the backend into the shared
/// lists. If the server cannot be reached the built-in sample data stays.
class RemoteData extends ChangeNotifier {
  bool online = false;

  var _refreshing = false;
  var _again = false;
  var _restored = false;

  static const _programsKey = 'savedPrograms';
  static const _sessionsKey = 'savedSessions';

  Future<void> refresh() async {
    await _restore();
    // A refresh already on its way is enough.
    if (_refreshing) {
      _again = true; // run once more when this one is done
      return;
    }
    _refreshing = true;
    try {
      // All the lists are asked for together, not one after the other.
      final [p, c, g] = await Future.wait([
        ApiService.getList('/programs'),
        ApiService.getList('/community'),
        ApiService.getList('/community/groups'),
      ]);
      _showPrograms(p);
      await _keep(_programsKey, p);
      if (g.isNotEmpty) {
        communityGroups
          ..clear()
          ..addAll([
            for (final j in g)
              CommunityGroup.fromJson(j as Map<String, dynamic>),
          ]);
      }
      communityPosts
        ..clear()
        ..addAll([
          for (final j in c) CommunityPost.fromJson(j as Map<String, dynamic>),
        ]);
      online = true;
      await Future.wait([_loadSessions(), _loadSpecialDays(), _loadEvents()]);
    } catch (e) {
      online = false;
      appErrorLog.add('Backend', 'Server not reachable: $e');
    } finally {
      _refreshing = false;
    }
    notifyListeners();
    if (_again) {
      _again = false;
      await refresh();
    }
  }

  /// The live Zoom sessions the foundation scheduled. A failure here keeps
  /// the last list and never stops the rest of the data from loading.
  Future<void> _loadSessions() async {
    try {
      final list = await ApiService.getList('/sessions');
      _showSessions(list);
      await _keep(_sessionsKey, list);
    } catch (e) {
      appErrorLog.add('Backend', 'Could not load sessions: $e');
    }
  }

  void _showPrograms(List<dynamic> list) {
    programs
      ..clear()
      ..addAll([
        for (var i = 0; i < list.length; i++)
          ProgramItem.fromJson(list[i] as Map<String, dynamic>, i),
      ]);
  }

  /// Shows the sessions that have not finished yet.
  void _showSessions(List<dynamic> list) {
    final now = DateTime.now();
    serverSlots
      ..clear()
      ..addAll(
        [for (final j in list) LiveSlot.fromJson(j as Map<String, dynamic>)]
            .where((s) => s.at!.add(Duration(minutes: s.minutes)).isAfter(now)),
      );
  }

  /// Saves what the server sent on the phone.
  Future<void> _keep(String key, List<dynamic> list) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(key, jsonEncode(list));
    } catch (_) {
      // Storage not available: the lists are still shown now.
    }
  }

  /// Once per start: the programs and sessions the server sent last time, so
  /// what the dashboard added stays on screen when the server is out of reach.
  Future<void> _restore() async {
    if (_restored) return;
    _restored = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedPrograms = prefs.getString(_programsKey);
      if (savedPrograms != null) {
        _showPrograms(jsonDecode(savedPrograms) as List<dynamic>);
      }
      final savedSessions = prefs.getString(_sessionsKey);
      if (savedSessions != null) {
        _showSessions(jsonDecode(savedSessions) as List<dynamic>);
      }
      notifyListeners();
    } catch (_) {
      // A damaged copy is ignored; the server replaces it.
    }
  }

  /// The special days the foundation added for the calendar. A failure here
  /// keeps the last list and never stops the rest of the data from loading.
  Future<void> _loadSpecialDays() async {
    try {
      final list = await ApiService.getList('/special-days');
      serverSpecialDays
        ..clear()
        ..addAll([
          for (final j in list) SpecialDay.fromJson(j as Map<String, dynamic>),
        ]);
    } catch (e) {
      appErrorLog.add('Backend', 'Could not load special days: $e');
    }
  }

  /// The calendar events the admin added. When the server answers, its list
  /// replaces the sample events, so events the admin edited or deleted change
  /// in the app too. A failure keeps the last list.
  Future<void> _loadEvents() async {
    try {
      final list = await ApiService.getList('/events');
      events
        ..clear()
        ..addAll([
          for (final j in list) EventItem.fromJson(j as Map<String, dynamic>),
        ]);
    } catch (e) {
      appErrorLog.add('Backend', 'Could not load events: $e');
    }
  }

  /// Sends a new community post, then reloads the feed.
  Future<bool> sharePost(String name, String text, int groupId) async {
    try {
      await ApiService.post('/community', {
        'name': name,
        'text': text,
        'groupId': groupId,
      });
      await refresh();
      return true;
    } catch (e) {
      appErrorLog.add('Backend', 'Could not share post: $e');
      return false;
    }
  }
}

final appData = RemoteData();
