import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'api_service.dart';

class ErrorEntry {
  ErrorEntry({
    required this.time,
    required this.source,
    required this.message,
    this.stack = '',
  });

  final DateTime time;

  /// Where the error came from, e.g. "Screen", "Backend", "App".
  final String source;
  final String message;
  final String stack;

  Map<String, dynamic> toJson() => {
    'time': time.toIso8601String(),
    'source': source,
    'message': message,
    'stack': stack,
  };

  factory ErrorEntry.fromJson(Map<String, dynamic> j) => ErrorEntry(
    time: DateTime.tryParse(j['time'] as String? ?? '') ?? DateTime.now(),
    source: j['source'] as String? ?? 'App',
    message: j['message'] as String? ?? '',
    stack: j['stack'] as String? ?? '',
  );

  String get text =>
      '[${time.toIso8601String()}] $source\n$message'
      '${stack.isEmpty ? '' : '\n$stack'}';
}

/// Keeps the latest errors, newest first, and saves them on the device so
/// they can be read on the Error Log page even after the app restarts.
class ErrorLog extends ChangeNotifier {
  static const _max = 100;
  static const _key = 'errorLog';

  final List<ErrorEntry> entries = [];
  SharedPreferences? _prefs;

  Future<void> load() async {
    try {
      final prefs = _prefs = await SharedPreferences.getInstance();
      final saved = prefs.getStringList(_key) ?? const [];
      entries.addAll([
        for (final s in saved)
          ErrorEntry.fromJson(jsonDecode(s) as Map<String, dynamic>),
      ]);
    } catch (_) {
      // A broken saved log must never stop the app from starting.
    }
  }

  void add(String source, Object error, [StackTrace? stack]) {
    entries.insert(
      0,
      ErrorEntry(
        time: DateTime.now(),
        source: source,
        message: error.toString(),
        stack: stack == null ? '' : _shorten(stack.toString()),
      ),
    );
    if (entries.length > _max) entries.removeRange(_max, entries.length);
    debugPrint('[$source] $error');
    _sendToServer(entries.first);
    _save();
    notifyListeners();
  }

  /// Sends the error to the backend, which writes it to server.log. This uses
  /// plain http (not ApiService) so a failure here can never log another error.
  void _sendToServer(ErrorEntry e) {
    http
        .post(
          Uri.parse('${ApiService.baseUrl}/client-log'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'source': e.source,
            'message': e.message,
            'stack': e.stack,
          }),
        )
        .timeout(const Duration(seconds: 4))
        .then((_) {}, onError: (_) {});
  }

  void clear() {
    entries.clear();
    _save();
    notifyListeners();
  }

  String get allText => entries.map((e) => e.text).join('\n\n');

  /// First lines of the stack are enough to find where it happened.
  String _shorten(String stack) => stack.split('\n').take(8).join('\n');

  void _save() {
    _prefs?.setStringList(_key, [
      for (final e in entries) jsonEncode(e.toJson()),
    ]);
  }
}

final appErrorLog = ErrorLog();
