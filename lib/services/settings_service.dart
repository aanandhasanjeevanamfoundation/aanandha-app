import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum TextSize {
  small('Small', 0.9),
  normal('Normal', 1.0),
  large('Large', 1.2);

  const TextSize(this.label, this.scale);

  final String label;
  final double scale;
}

/// App preferences, saved on the device.
class AppSettings extends ChangeNotifier {
  bool pushNotifications = true;
  bool sessionReminders = true;
  bool eventReminders = true;
  bool emailUpdates = false;
  TextSize textSize = TextSize.normal;

  SharedPreferences? _prefs;

  Future<void> load() async {
    try {
      final prefs = _prefs = await SharedPreferences.getInstance();
      pushNotifications = prefs.getBool('push') ?? pushNotifications;
      sessionReminders = prefs.getBool('sessionReminders') ?? sessionReminders;
      eventReminders = prefs.getBool('eventReminders') ?? eventReminders;
      emailUpdates = prefs.getBool('emailUpdates') ?? emailUpdates;
      rating = prefs.getInt('rating');
      final size = prefs.getString('textSize');
      textSize = TextSize.values.firstWhere(
        (s) => s.name == size,
        orElse: () => TextSize.normal,
      );
      notifyListeners();
    } catch (_) {
      // Fall back to defaults if storage is unavailable.
    }
  }

  int? rating;

  Future<void> setRating(int stars) async {
    rating = stars;
    await _prefs?.setInt('rating', stars);
    notifyListeners();
  }

  /// Puts every preference back to its default.
  Future<void> reset() async {
    await _prefs?.clear();
    pushNotifications = true;
    sessionReminders = true;
    eventReminders = true;
    emailUpdates = false;
    textSize = TextSize.normal;
    rating = null;
    notifyListeners();
  }

  void setPush(bool v) => _setBool('push', v, () => pushNotifications = v);

  void setSessionReminders(bool v) =>
      _setBool('sessionReminders', v, () => sessionReminders = v);

  void setEventReminders(bool v) =>
      _setBool('eventReminders', v, () => eventReminders = v);

  void setEmailUpdates(bool v) =>
      _setBool('emailUpdates', v, () => emailUpdates = v);

  void setTextSize(TextSize size) {
    textSize = size;
    _prefs?.setString('textSize', size.name);
    notifyListeners();
  }

  void _setBool(String key, bool value, VoidCallback apply) {
    apply();
    _prefs?.setBool(key, value);
    notifyListeners();
  }
}

final appSettings = AppSettings();
