import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:http/http.dart' as http;

import 'api_service.dart';
import 'error_log_service.dart';
import 'profile_service.dart';
import 'social_auth_service.dart';

/// One event of the member's Google Calendar.
class CalendarEntry {
  const CalendarEntry({
    required this.title,
    required this.start,
    required this.allDay,
    this.id = '',
  });

  final String id;

  final String title;
  final DateTime start;
  final bool allDay;
}

/// Reads the events of the member's own Google Calendar, after the member
/// allows it on Google's permission screen. Nothing goes to our server.
class GoogleCalendarService {
  GoogleCalendarService._();

  static const _scope = 'https://www.googleapis.com/auth/calendar.events';
  static const _events =
      'https://www.googleapis.com/calendar/v3/calendars/primary/events';
  static const _wait = Duration(seconds: 20);

  /// The Google access token. With [ask] false no screen is shown, and the
  /// answer is null when the member has not connected yet.
  static Future<String?> _token({required bool ask}) async {
    try {
      await SocialAuth.ensureGoogle();
      final client = GoogleSignIn.instance.authorizationClient;
      final access = ask
          ? await client.authorizeScopes([_scope])
          : await client.authorizationForScopes([_scope]);
      return access?.accessToken;
    } on GoogleSignInException catch (e, st) {
      appErrorLog.add('Google Calendar', '${e.code.name} ${e.description}', st);
      debugPrint('Google Calendar access: ${e.code.name} ${e.description}');
      // Android reports a closed permission screen as "[16]", not as canceled.
      throw ApiException(
        e.code == GoogleSignInExceptionCode.canceled ||
                (e.description?.contains('[16]') ?? false)
            ? 'Google Calendar access was not given'
            // The code says what Google refused.
            : 'Could not connect Google Calendar (${e.code.name})',
      );
    }
  }

  static Map<String, String> _headers(String token) => {
    'Authorization': 'Bearer $token',
  };

  /// The events of [month]. Null when not connected. Only the email the member
  /// registered with may be connected.
  static Future<List<CalendarEntry>?> month(
    DateTime month, {
    bool ask = false,
  }) async {
    final token = await _token(ask: ask);
    if (token == null) return null;
    final uri = Uri.parse(_events).replace(
      queryParameters: {
        'timeMin': DateTime(month.year, month.month).toUtc().toIso8601String(),
        'timeMax': DateTime(
          month.year,
          month.month + 1,
        ).toUtc().toIso8601String(),
        'singleEvents': 'true',
        'orderBy': 'startTime',
        'maxResults': '250',
      },
    );
    Map? json;
    var why = '';
    try {
      final res = await http.get(uri, headers: _headers(token)).timeout(_wait);
      if (res.statusCode == 200) {
        json = jsonDecode(utf8.decode(res.bodyBytes)) as Map;
      } else {
        why = '${res.statusCode} ${res.body}';
        debugPrint('Google Calendar list: ${res.statusCode} ${res.body}');
        await _forget(res.statusCode, token);
      }
    } catch (e) {
      why = '$e';
      debugPrint('Google Calendar list: $e');
    }
    if (json == null) {
      appErrorLog.add('Google Calendar', why, StackTrace.current);
      throw ApiException(
        why.contains('has not been used') || why.contains('accessNotConfigured')
            ? 'Google Calendar API is not enabled yet'
            : 'Could not load your Google Calendar',
      );
    }

    // The title of a primary Google Calendar is its account's email.
    final mine = appProfile.email.trim().toLowerCase();
    final connected = (json['summary'] as String? ?? '').toLowerCase();
    if (mine.isNotEmpty && connected != mine) {
      try {
        await GoogleSignIn.instance.disconnect();
        await GoogleSignIn.instance.authorizationClient.clearAuthorizationToken(
          accessToken: token,
        );
      } catch (_) {}
      throw ApiException('Choose the same email you registered with: $mine');
    }
    return parseEvents(json);
  }

  /// An old token: forget it, the next try gets a new one.
  static Future<void> _forget(int status, String token) async {
    if (status != 401) return;
    await GoogleSignIn.instance.authorizationClient.clearAuthorizationToken(
      accessToken: token,
    );
  }

  /// Google's event list as [CalendarEntry]s.
  static List<CalendarEntry> parseEvents(Map json) => [
    for (final e in (json['items'] as List? ?? const []).cast<Map>())
      if ((e['start']?['dateTime'] ?? e['start']?['date']) case final String s)
        CalendarEntry(
          id: e['id'] as String? ?? '',
          title: e['summary'] as String? ?? '(No title)',
          start: DateTime.parse(s).toLocal(),
          allDay: e['start']['dateTime'] == null,
        ),
  ];
}
