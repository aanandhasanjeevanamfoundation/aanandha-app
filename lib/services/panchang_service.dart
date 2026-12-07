import 'api_service.dart';

/// One part of the day: a name, and the time it lasts until (null: past the
/// end of the day).
class PanchangPart {
  const PanchangPart(this.name, this.until, {this.paksha = ''});

  factory PanchangPart.fromJson(Map<String, dynamic> j) => PanchangPart(
    j['name'] as String,
    j['until'] == null ? null : DateTime.parse(j['until'] as String),
    paksha: j['paksha'] as String? ?? '',
  );

  final String name;
  final DateTime? until;
  final String paksha;
}

/// The day for one sign (rasi palan), from the Moon's place.
class RasiPalan {
  const RasiPalan(this.rasi, this.rasiEn, this.good, this.text, this.textEn);

  final String rasi, rasiEn, text, textEn;
  final bool good;
}

class RasiPlanets {
  const RasiPlanets(this.rasi, this.planets);

  final String rasi;
  final List<String> planets;
}

/// The Tamil panchangam of one day, worked out by the server.
class Panchang {
  Panchang._(Map<String, dynamic> j)
    : weekday = j['weekday'] as String,
      tamilMonth = (j['tamil'] as Map)['month'] as String,
      tamilDay = ((j['tamil'] as Map)['day'] as num).toInt(),
      tithi = _parts(j['tithi']),
      nakshatra = _parts(j['nakshatra']),
      yoga = _parts(j['yoga']),
      karana = _parts(j['karana']),
      chandrashtamam = _parts(j['chandrashtamam']),
      solarMonth = j['solarMonth'] as String,
      ayanam = j['ayanam'] as String,
      rutu = j['rutu'] as String,
      paruvam = j['paruvam'] as String,
      soolam = j['soolam'] as String,
      moonRasi = j['moonRasi'] as String,
      rasiPalan = [
        for (final p in j['rasiPalan'] as List)
          RasiPalan(
            (p as Map)['rasi'] as String,
            p['rasiEn'] as String,
            p['rating'] == 'good',
            p['text'] as String,
            p['textEn'] as String,
          ),
      ],
      kochaaram = [
        for (final k in j['kochaaram'] as List)
          RasiPlanets(
            (k as Map)['rasi'] as String,
            (k['planets'] as List).cast<String>(),
          ),
      ];

  final String weekday, tamilMonth, solarMonth, ayanam, rutu, paruvam, soolam;
  final String moonRasi;
  final int tamilDay;
  final List<PanchangPart> tithi, nakshatra, yoga, karana, chandrashtamam;

  final List<RasiPalan> rasiPalan;

  /// The 12 signs, Mesham first, with the planets in each.
  final List<RasiPlanets> kochaaram;

  static List<PanchangPart> _parts(Object? list) => [
    for (final p in list as List)
      PanchangPart.fromJson(p as Map<String, dynamic>),
  ];

  static final _cache = <String, Panchang>{};

  static String _key(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';

  /// A day that was asked for before, or null.
  static Panchang? kept(DateTime day) => _cache[_key(day)];

  /// The panchangam of [day]; a day already asked for is kept.
  static Future<Panchang> of(DateTime day) async {
    final key = _key(day);
    final kept = _cache[key];
    if (kept != null) return kept;
    final json = await ApiService.getJson('/panchang?date=$key');
    return _cache[key] = Panchang._(json);
  }
}
