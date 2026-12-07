import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Titles of the articles the member has bookmarked.
class SavedArticles extends ChangeNotifier {
  final Set<String> _titles = {};
  SharedPreferences? _prefs;

  Set<String> get titles => Set.unmodifiable(_titles);

  bool isSaved(String title) => _titles.contains(title);

  Future<void> load() async {
    try {
      final prefs = _prefs = await SharedPreferences.getInstance();
      _titles
        ..clear()
        ..addAll(prefs.getStringList('saved_articles') ?? const []);
      notifyListeners();
    } catch (_) {
      // Start empty if storage is unavailable.
    }
  }

  /// Saves the article, or removes it when it is already saved.
  /// Returns true when it is saved afterwards.
  bool toggle(String title) {
    final saved = _titles.add(title);
    if (!saved) _titles.remove(title);
    _prefs?.setStringList('saved_articles', _titles.toList());
    notifyListeners();
    return saved;
  }

  void clear() {
    _titles.clear();
    _prefs?.remove('saved_articles');
    notifyListeners();
  }
}

final savedArticles = SavedArticles();
