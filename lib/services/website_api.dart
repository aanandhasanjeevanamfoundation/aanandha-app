import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import 'error_log_service.dart';

/// The website's PHP API (aanandhasanjeevanam.com). Members who sign up in the
/// app are also sent here with source 'app', so they show in the website
/// dashboard under Members > App Registrations. The app's own backend still
/// handles OTP and the login token; this is a copy for the website.
class WebsiteApi {
  static const baseUrl = 'https://aanandhasanjeevanam.com/api';
  static const _timeout = Duration(seconds: 20);

  static Future<Map<String, dynamic>> _post(
    String file,
    Map<String, dynamic> body,
  ) async {
    final res = await http
        .post(
          Uri.parse('$baseUrl/$file'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode(body),
        )
        .timeout(_timeout);
    Object? data;
    try {
      data = jsonDecode(res.body);
    } catch (_) {}
    if (res.statusCode >= 300) {
      throw Exception('$file: ${res.statusCode}');
    }
    return data is Map<String, dynamic> ? data : <String, dynamic>{};
  }

  /// Register screen: sends the new member to register.php.
  static Future<Map<String, dynamic>> register({
    required String name,
    required String email,
    required String whatsapp,
    required String password,
  }) => _post('register.php', {
    'name': name,
    'email': email,
    'whatsapp': whatsapp,
    'password': password,
    'source': 'app',
  });

  /// Login screen: checks email + password with login.php.
  static Future<Map<String, dynamic>> login(String email, String password) =>
      _post('login.php', {'email': email, 'password': password});

  /// Profile screen: reads the member's website profile with profile.php.
  static Future<Map<String, dynamic>> profile(String email) async {
    final res = await http
        .get(
          Uri.parse(
            '$baseUrl/profile.php?email=${Uri.encodeQueryComponent(email)}',
          ),
        )
        .timeout(_timeout);
    if (res.statusCode >= 300) throw Exception('profile.php: ${res.statusCode}');
    final data = jsonDecode(res.body);
    return data is Map<String, dynamic> ? data : <String, dynamic>{};
  }

  /// Runs [call] without ever failing the app: the website copy is a bonus,
  /// so an offline phone or a website error is only written to the error log.
  static void quietly(String what, Future<Object?> Function() call) {
    unawaited(
      call().catchError((Object e) {
        appErrorLog.add('Website', '$what failed: $e');
        return null;
      }),
    );
  }
}
