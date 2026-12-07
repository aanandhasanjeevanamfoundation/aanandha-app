import 'api_service.dart';
import 'language_service.dart';

enum HolidayKind { hindu, muslim, christian, national, vratham }

/// A holiday, festival or observance (amavasai, ekadasi...) on one day.
class Holiday {
  const Holiday({
    required this.date,
    required this.ta,
    required this.en,
    required this.kind,
    required this.holiday,
  });

  factory Holiday.fromJson(Map<String, dynamic> j) {
    final d = DateTime.parse(j['date'] as String);
    return Holiday(
      date: DateTime(d.year, d.month, d.day),
      ta: j['ta'] as String,
      en: j['en'] as String,
      kind: HolidayKind.values.firstWhere(
        (k) => k.name == j['kind'],
        orElse: () => HolidayKind.national,
      ),
      holiday: j['holiday'] == true,
    );
  }

  final DateTime date;
  final String ta, en;
  final HolidayKind kind;

  /// Usually a government holiday in Tamil Nadu.
  final bool holiday;

  /// The name in Tamil, or English for the other languages.
  String get name => appLanguage.language == AppLanguage.tamil ? ta : en;
}

/// The holidays and festivals of a year, worked out by the server.
class Holidays {
  static final _cache = <int, List<Holiday>>{};

  static Future<List<Holiday>> forYear(int year) async {
    final kept = _cache[year];
    if (kept != null) return kept;
    final list = await ApiService.getList('/holidays?year=$year');
    return _cache[year] = [
      for (final j in list) Holiday.fromJson(j as Map<String, dynamic>),
    ];
  }
}
