import 'dart:async';
import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/translations.dart';
import '../data/translations_ui.dart';
import 'api_service.dart';

enum AppLanguage {
  english('en', 'English', 'English'),
  tamil('ta', 'தமிழ்', 'Tamil'),
  kannada('kn', 'ಕನ್ನಡ', 'Kannada'),
  malayalam('ml', 'മലയാളം', 'Malayalam'),
  hindi('hi', 'हिन्दी', 'Hindi');

  const AppLanguage(this.code, this.nativeName, this.englishName);

  final String code;

  /// The name written in its own language.
  final String nativeName;
  final String englishName;
}

/// The language the member chose in Settings, saved on the device.
///
/// The words listed in translations.dart are always available. Every other
/// text is translated by the server (Google Translation) the first time it is
/// shown, and then kept on the phone for that language.
class LanguageService extends ChangeNotifier {
  AppLanguage language = AppLanguage.english;

  /// English text -> text in the chosen language.
  final _learned = <String, String>{};
  final _waiting = <String>{};
  final _failed = <String>{};
  Timer? _timer;
  var _sending = false;

  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final code = prefs.getString('lang');
      language = AppLanguage.values.firstWhere(
        (l) => l.code == code,
        orElse: () => AppLanguage.english,
      );
      _readLearned(prefs);
    } catch (_) {
      // Stay with English if storage is unavailable.
    }
  }

  void _readLearned(SharedPreferences prefs) {
    _learned.clear();
    final saved = prefs.getString('tr_${language.code}');
    if (saved == null) return;
    try {
      (jsonDecode(saved) as Map<String, dynamic>).forEach(
        (k, v) => _learned[k] = v as String,
      );
    } catch (_) {}
  }

  Future<void> set(AppLanguage lang) async {
    language = lang;
    _waiting.clear();
    _failed.clear();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('lang', lang.code);
      _readLearned(prefs);
    } catch (_) {}
    notifyListeners();
    _rebuildEverything();
  }

  /// The text in the chosen language, or the English text while the
  /// translation is still on its way.
  String lookup(String english) {
    if (!_worthTranslating(english)) return english;
    final known = _learned[english];
    if (known != null) return known;
    if (!_failed.contains(english) && _waiting.add(english)) {
      _timer ??= Timer(const Duration(milliseconds: 300), _send);
    }
    return english;
  }

  // Numbers, times and text that is already in another script stay as they are.
  static bool _worthTranslating(String s) =>
      RegExp(r'[A-Za-z]{2}')
          .hasMatch(s.replaceAll(RegExp(r'\b(AM|PM)\b'), '')) &&
      s.length <= 3000;

  Future<void> _send() async {
    _timer = null;
    if (_sending) {
      _timer = Timer(const Duration(milliseconds: 300), _send);
      return;
    }
    _sending = true;
    final lang = language;
    try {
      while (_waiting.isNotEmpty && lang == language) {
        final batch = <String>[];
        var size = 0;
        for (final t in _waiting.toList()) {
          if (batch.length >= 80 || size + t.length > 15000) break;
          batch.add(t);
          size += t.length;
        }
        _waiting.removeAll(batch);
        try {
          final r = await ApiService.postJson('/translate', {
            'lang': lang.code,
            'texts': batch,
          });
          if (lang != language) return;
          final out = (r['translations'] as List).cast<String>();
          for (var i = 0; i < batch.length; i++) {
            _learned[batch[i]] = out[i];
          }
          await _save(lang);
          _rebuildEverything();
        } catch (_) {
          // The server cannot translate now: stay in English, ask again later.
          _failed.addAll(batch);
        }
      }
    } finally {
      _sending = false;
    }
  }

  Future<void> _save(AppLanguage lang) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('tr_${lang.code}', jsonEncode(_learned));
    } catch (_) {}
  }

  /// Texts are looked up while a screen builds, so every screen that is open
  /// has to build again to show a new language or a new translation.
  void _rebuildEverything() {
    void visit(Element e) {
      e.markNeedsBuild();
      e.visitChildren(visit);
    }

    WidgetsBinding.instance.rootElement?.visitChildren(visit);
  }
}

final appLanguage = LanguageService();

/// Like [tr] for a text with {} where a name or number goes.
String trWith(String english, [String a = '', String b = '', String c = '']) {
  var out = tr(english);
  for (final arg in [a, b, c]) {
    if (!out.contains('{}')) break;
    out = out.replaceFirst('{}', arg);
  }
  return out;
}

/// The text in the chosen language. Anything not translated stays English.
String tr(String english) {
  final lang = appLanguage.language;
  if (lang == AppLanguage.english) return english;
  return translations[lang.code]?[english] ??
      uiWord(lang.code, english) ??
      appLanguage.lookup(english);
}
