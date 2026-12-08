import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'error_log_service.dart';

/// An error the backend (or the network) reported. [message] is safe to show
/// to the member, [code] is what the server sent (e.g. "otp_wrong").
class ApiException implements Exception {
  ApiException(this.message, {this.code = 'error'});

  final String message;
  final String code;

  @override
  String toString() => message;
}

/// Talks to the Node.js backend (see the as_backend folder).
class ApiService {
  /// The Android emulator reaches the PC through 10.0.2.2. For a real phone,
  /// pass the PC's WiFi address when running, so no code edit is needed per PC:
  ///   flutter run --dart-define=API_URL=http://192.168.1.5:3000/api
  static const _phoneOverride = String.fromEnvironment(
    'API_URL',
    // The live server. For local testing use --dart-define (see above),
    // do not edit this line, or the release app will not reach the backend.
    defaultValue: 'https://aanandha-sanjeevanam.onrender.com/api',
  );

  /// A server address the member typed in the app (saved on the phone). It
  /// wins over the built-in address, so a new network needs no new build.
  static String? _custom;

  static Future<void> loadServer() async {
    // Members always use the internet server, so the app works on any network.
    // A PC address saved while testing counts only in a debug build.
    if (!kDebugMode) return;
    try {
      final p = await SharedPreferences.getInstance();
      final s = p.getString('serverUrl');
      _custom = (s == null || s.isEmpty) ? null : s;
    } catch (_) {
      // Storage not available: keep the built-in address.
    }
  }

  /// Saves the server address. Pass null to go back to the built-in one.
  static Future<void> setServer(String? input) async {
    _custom = input == null ? null : normalizeServer(input);
    try {
      final p = await SharedPreferences.getInstance();
      if (_custom == null) {
        await p.remove('serverUrl');
      } else {
        await p.setString('serverUrl', _custom!);
      }
    } catch (_) {}
  }

  /// "192.168.1.5", "192.168.1.5:3000" or a full link -> "http://…:3000/api".
  static String normalizeServer(String input) {
    var s = input.trim().replaceAll(RegExp(r'/+$'), '');
    if (!s.contains('://')) s = 'http://$s';
    final uri = Uri.parse(s);
    final port = uri.hasPort ? uri.port : 3000;
    final path = uri.path.endsWith('/api') ? uri.path : '${uri.path}/api';
    return '${uri.scheme}://${uri.host}:$port$path';
  }

  /// Can the server at [url] (default: the one in use) be reached?
  static Future<bool> ping([String? url]) async {
    try {
      final base = url == null ? baseUrl : normalizeServer(url);
      final res = await http
          .get(Uri.parse('$base/health'))
          .timeout(const Duration(seconds: 5));
      return res.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  /// The app always talks to the live Render server. A saved local address
  /// (from the old server dialog) is ignored so no phone gets stuck on it.
  static String get baseUrl => _phoneOverride;

  // A server that was asleep takes close to a minute to answer the first call.
  static const _timeout = Duration(seconds: 60);

  /// Called when the server no longer accepts the login token that was sent.
  static void Function(String token)? onUnauthorized;

  static void _checkLogin(int status, Object? error, String? token) {
    if (status == 401 && error == 'unauthorized' && token != null) {
      onUnauthorized?.call(token);
    }
  }

  static Future<List<dynamic>> getList(String path, {String? token}) async {
    final res = await http
        .get(
          Uri.parse('$baseUrl$path'),
          headers: {'Authorization': ?(token == null ? null : 'Bearer $token')},
        )
        .timeout(_timeout);
    if (res.statusCode != 200) {
      var message = 'GET $path: ${res.statusCode}';
      var code = 'error';
      try {
        final body = jsonDecode(res.body) as Map<String, dynamic>;
        message = body['message'] as String? ?? message;
        code = body['error'] as String? ?? code;
      } catch (_) {}
      appErrorLog.add('Backend', 'GET $path: ${res.statusCode} $message');
      _checkLogin(res.statusCode, code, token);
      throw ApiException(message, code: code);
    }
    return jsonDecode(res.body) as List<dynamic>;
  }

  static Future<void> post(String path, Map<String, dynamic> body) async {
    final res = await http
        .post(
          Uri.parse('$baseUrl$path'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode(body),
        )
        .timeout(_timeout);
    if (res.statusCode >= 300) {
      appErrorLog.add('Backend', 'POST $path: ${res.statusCode}');
      throw Exception('POST $path: ${res.statusCode}');
    }
  }

  /// POST that returns the JSON reply and turns server errors into an
  /// [ApiException] carrying the server's message.
  static Future<Map<String, dynamic>> postJson(
    String path,
    Map<String, dynamic> body, {
    String? token,
    Duration? timeout,
  }) => _send('POST', path, token: token, body: body, timeout: timeout);

  static Future<Map<String, dynamic>> getJson(String path, {String? token}) =>
      _send('GET', path, token: token);

  static Future<Map<String, dynamic>> deleteJson(
    String path, {
    String? token,
  }) => _send('DELETE', path, token: token);

  /// Sends a picture (as base64) and returns its path on the server.
  static Future<String> uploadImage(
    List<int> bytes,
    String ext, {
    String? token,
  }) async {
    final r = await _send(
      'POST',
      '/upload',
      token: token,
      body: {'data': base64Encode(bytes), 'ext': ext},
      timeout: const Duration(seconds: 40),
    );
    return r['url'] as String;
  }

  /// The server address without /api, where uploaded pictures are served.
  static String get siteUrl => baseUrl.replaceFirst(RegExp(r'/api$'), '');

  /// Full web address of a server path such as /uploads/x.jpg.
  static String fileUrl(String path) =>
      path.startsWith('http') ? path : '$siteUrl$path';

  static Future<Map<String, dynamic>> _send(
    String method,
    String path, {
    String? token,
    Map<String, dynamic>? body,
    Duration? timeout,
  }) async {
    final uri = Uri.parse('$baseUrl$path');
    final headers = {
      'Content-Type': 'application/json',
      'Authorization': ?(token == null ? null : 'Bearer $token'),
    };
    try {
      final call = switch (method) {
        'GET' => http.get(uri, headers: headers),
        'DELETE' => http.delete(uri, headers: headers),
        _ => http.post(uri, headers: headers, body: jsonEncode(body)),
      };
      final res = await call.timeout(timeout ?? _timeout);
      Map<String, dynamic> data = {};
      try {
        data = jsonDecode(res.body) as Map<String, dynamic>;
      } catch (_) {}
      if (res.statusCode >= 300) {
        final message = data['message'] as String? ?? 'Server error';
        // Every failed call is written to the Error Log so it can be read.
        if (res.statusCode >= 400) {
          appErrorLog.add(
            'Backend',
            '$method $path: ${res.statusCode} $message',
          );
        }
        _checkLogin(res.statusCode, data['error'], token);
        throw ApiException(message, code: data['error'] as String? ?? 'error');
      }
      return data;
    } on ApiException {
      rethrow;
    } on TimeoutException catch (e) {
      appErrorLog.add('Backend', '$method $path: timed out ($e)');
      throw ApiException(
        'Server is not responding. Check your internet and try again.',
        code: 'network',
      );
    } catch (e) {
      appErrorLog.add('Backend', '$method $path: $e');
      throw ApiException(
        'Cannot reach the server. Check your internet and try again.',
        code: 'network',
      );
    }
  }
}
