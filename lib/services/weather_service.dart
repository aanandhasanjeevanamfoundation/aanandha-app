import 'dart:convert';

import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;

/// The weather right now at one place.
class Weather {
  const Weather({
    required this.place,
    required this.celsius,
    required this.feelsLike,
    required this.code,
    required this.updated,
  });

  final String place;
  final double celsius, feelsLike;

  /// WMO weather code (0 clear, 1-3 cloudy, 45-48 fog, 51-67 rain...).
  final int code;
  final DateTime updated;

  String get summary {
    if (code == 0) return 'Clear sky';
    if (code <= 3) return 'Partly cloudy';
    if (code <= 48) return 'Foggy';
    if (code <= 57) return 'Drizzle';
    if (code <= 67) return 'Rain';
    if (code <= 77) return 'Snow';
    if (code <= 82) return 'Showers';
    return 'Thunderstorm';
  }
}

/// Current temperature from Open-Meteo (free, no key) for the place where the
/// member is. When the location is off or refused, it uses Chennai.
class WeatherService {
  static const fallbackPlace = 'Chennai';
  static const _fallbackLat = 13.0827, _fallbackLon = 80.2707;

  /// The phone's position, or null when location is off or not allowed.
  static Future<Position?> _position() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) return null;
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        return null;
      }
      // A city-level fix is enough for the weather and is quick.
      return await Geolocator.getLastKnownPosition() ??
          await Geolocator.getCurrentPosition(
            locationSettings: const LocationSettings(
              accuracy: LocationAccuracy.low,
              timeLimit: Duration(seconds: 8),
            ),
          );
    } catch (_) {
      return null;
    }
  }

  /// The town or city name of a spot, or null when it cannot be found.
  static Future<String?> _placeName(double lat, double lon) async {
    try {
      final res = await http
          .get(
            Uri.parse(
              'https://api.bigdatacloud.net/data/reverse-geocode-client'
              '?latitude=$lat&longitude=$lon&localityLanguage=en',
            ),
          )
          .timeout(const Duration(seconds: 6));
      if (res.statusCode != 200) return null;
      final data = jsonDecode(res.body) as Map<String, dynamic>;
      for (final key in ['city', 'locality', 'principalSubdivision']) {
        final name = data[key];
        if (name is String && name.trim().isNotEmpty) return name.trim();
      }
    } catch (_) {}
    return null;
  }

  /// Null when there is no internet or the answer cannot be read.
  static Future<Weather?> now() async {
    final pos = await _position();
    final lat = pos?.latitude ?? _fallbackLat;
    final lon = pos?.longitude ?? _fallbackLon;
    try {
      final res = await http
          .get(
            Uri.parse(
              'https://api.open-meteo.com/v1/forecast?latitude=$lat'
              '&longitude=$lon&current=temperature_2m,apparent_temperature,'
              'weather_code&timezone=auto',
            ),
          )
          .timeout(const Duration(seconds: 8));
      if (res.statusCode != 200) return null;
      final current =
          (jsonDecode(res.body) as Map<String, dynamic>)['current']
              as Map<String, dynamic>;
      final place = pos == null
          ? fallbackPlace
          : await _placeName(lat, lon) ?? 'Your location';
      return Weather(
        place: place,
        celsius: (current['temperature_2m'] as num).toDouble(),
        feelsLike: (current['apparent_temperature'] as num).toDouble(),
        code: (current['weather_code'] as num).toInt(),
        updated: DateTime.now(),
      );
    } catch (_) {
      return null;
    }
  }
}
