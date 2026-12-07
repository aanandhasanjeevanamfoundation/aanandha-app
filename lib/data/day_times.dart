import 'dart:math' as math;

/// A time from [start] to [end].
class TimeSpan {
  const TimeSpan(this.start, this.end);

  final DateTime start;
  final DateTime end;
}

/// The sun and the good and bad times of one day, worked out from the
/// sunrise and sunset at a place (Chennai unless another place is given).
class DayTimes {
  DayTimes._({
    required this.sunrise,
    required this.sunset,
    required this.brahma,
    required this.abhijit,
    required this.rahu,
    required this.yama,
    required this.kuligai,
  });

  final DateTime sunrise;
  final DateTime sunset;

  /// Best time to meditate: 96 to 48 minutes before sunrise.
  final TimeSpan brahma;

  /// The middle of the day (48 minutes around noon), a good time to begin.
  final TimeSpan abhijit;

  /// Times to avoid for new work (6 AM to 6 PM in eight parts).
  final TimeSpan rahu;
  final TimeSpan yama;
  final TimeSpan kuligai;

  // Which eighth of the day (1 = first, after sunrise) each is, by weekday
  // (Monday is first).
  static const _rahuPart = [2, 7, 5, 6, 4, 3, 8];
  static const _yamaPart = [4, 3, 2, 1, 7, 6, 5];
  static const _kuligaiPart = [6, 5, 4, 3, 2, 1, 7];

  static const _chennaiLat = 13.0827;
  static const _chennaiLon = 80.2707;
  static const _indiaHoursFromUtc = 5.5;

  factory DayTimes.of(
    DateTime day, {
    double lat = _chennaiLat,
    double lon = _chennaiLon,
  }) {
    final date = DateTime(day.year, day.month, day.day);
    final rise = _sun(date, lat, lon, rising: true);
    final set = _sun(date, lat, lon, rising: false);
    // Rahu Kalam, Yamagandam and Kuligai are printed for a day of 6 AM to
    // 6 PM, in eight parts of an hour and a half, as in the Tamil calendars.
    const part = Duration(minutes: 90);
    final six = date.add(const Duration(hours: 6));

    TimeSpan eighth(List<int> parts) {
      final start = six.add(part * (parts[date.weekday - 1] - 1));
      return TimeSpan(start, start.add(part));
    }

    final noon = rise.add(set.difference(rise) ~/ 2);
    return DayTimes._(
      sunrise: rise,
      sunset: set,
      brahma: TimeSpan(
        rise.subtract(const Duration(minutes: 96)),
        rise.subtract(const Duration(minutes: 48)),
      ),
      abhijit: TimeSpan(
        noon.subtract(const Duration(minutes: 24)),
        noon.add(const Duration(minutes: 24)),
      ),
      rahu: eighth(_rahuPart),
      yama: eighth(_yamaPart),
      kuligai: eighth(_kuligaiPart),
    );
  }

  /// Sunrise or sunset on [date] (the usual almanac method, 90.83 degree sun).
  static DateTime _sun(
    DateTime date,
    double lat,
    double lon, {
    required bool rising,
  }) {
    double rad(double d) => d * math.pi / 180;
    double deg(double r) => r * 180 / math.pi;

    final dayOfYear = date.difference(DateTime(date.year)).inDays + 1;
    final lonHour = lon / 15;
    final t = dayOfYear + ((rising ? 6 : 18) - lonHour) / 24;
    final meanAnomaly = 0.9856 * t - 3.289;
    final trueLon =
        (meanAnomaly +
            1.916 * math.sin(rad(meanAnomaly)) +
            0.020 * math.sin(rad(2 * meanAnomaly)) +
            282.634) %
        360;
    var ra = deg(math.atan(0.91764 * math.tan(rad(trueLon)))) % 360;
    ra += (trueLon ~/ 90) * 90 - (ra ~/ 90) * 90;
    ra /= 15;
    final sinDec = 0.39782 * math.sin(rad(trueLon));
    final cosDec = math.cos(math.asin(sinDec));
    final cosHour =
        (math.cos(rad(90.833)) - sinDec * math.sin(rad(lat))) /
        (cosDec * math.cos(rad(lat)));
    final hour =
        (rising
            ? 360 - deg(math.acos(cosHour.clamp(-1.0, 1.0)))
            : deg(math.acos(cosHour.clamp(-1.0, 1.0)))) /
        15;
    final local = hour + ra - 0.06571 * t - 6.622;
    final hoursLocal = (local - lonHour + _indiaHoursFromUtc) % 24;
    return date.add(Duration(seconds: (hoursLocal * 3600).round()));
  }
}
