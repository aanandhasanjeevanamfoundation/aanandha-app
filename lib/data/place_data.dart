import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../services/api_service.dart';

/// Places for the profile: the country list (from the server) and the Indian
/// states with the districts of Tamil Nadu.

const india = 'India';

class Country {
  const Country(this.code, this.name, this.flag);

  final String code;
  final String name;
  final String flag;

  static Country fromJson(Map<String, dynamic> j) => Country(
    (j['code'] ?? '') as String,
    (j['name'] ?? '') as String,
    (j['flag'] ?? '') as String,
  );

  Map<String, String> toJson() => {'code': code, 'name': name, 'flag': flag};
}

const _fallback = [Country('IN', india, '🇮🇳')];

/// Loads the countries once. The server (/api/countries) gives them, India
/// first. The last good list is kept on the phone, so it works offline too.
class CountryService {
  List<Country> _list = _fallback;
  bool _loaded = false;

  List<Country> get countries => _list;

  Future<List<Country>> load() async {
    if (_loaded) return _list;
    SharedPreferences? prefs;
    try {
      prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString('countries');
      if (saved != null) {
        _list = _parse(jsonDecode(saved) as List<dynamic>);
      }
    } catch (_) {
      // No saved list: the server answer or India alone is used.
    }
    try {
      final rows = await ApiService.getList('/countries');
      final fresh = _parse(rows);
      if (fresh.length > 1) {
        _list = fresh;
        _loaded = true;
        await prefs?.setString(
          'countries',
          jsonEncode(fresh.map((c) => c.toJson()).toList()),
        );
      }
    } catch (_) {
      // Offline: keep what we have.
    }
    return _list;
  }

  List<Country> _parse(List<dynamic> rows) => [
    for (final r in rows)
      if (r is Map<String, dynamic> && (r['name'] ?? '') != '')
        Country.fromJson(r),
  ];
}

final countryService = CountryService();

const indiaStates = [
  'Andaman and Nicobar Islands',
  'Andhra Pradesh',
  'Arunachal Pradesh',
  'Assam',
  'Bihar',
  'Chandigarh',
  'Chhattisgarh',
  'Dadra and Nagar Haveli and Daman and Diu',
  'Delhi',
  'Goa',
  'Gujarat',
  'Haryana',
  'Himachal Pradesh',
  'Jammu and Kashmir',
  'Jharkhand',
  'Karnataka',
  'Kerala',
  'Ladakh',
  'Lakshadweep',
  'Madhya Pradesh',
  'Maharashtra',
  'Manipur',
  'Meghalaya',
  'Mizoram',
  'Nagaland',
  'Odisha',
  'Puducherry',
  'Punjab',
  'Rajasthan',
  'Sikkim',
  'Tamil Nadu',
  'Telangana',
  'Tripura',
  'Uttar Pradesh',
  'Uttarakhand',
  'West Bengal',
];

const tamilNadu = 'Tamil Nadu';

const tamilNaduDistricts = [
  'Ariyalur',
  'Chengalpattu',
  'Chennai',
  'Coimbatore',
  'Cuddalore',
  'Dharmapuri',
  'Dindigul',
  'Erode',
  'Kallakurichi',
  'Kancheepuram',
  'Kanniyakumari',
  'Karur',
  'Krishnagiri',
  'Madurai',
  'Mayiladuthurai',
  'Nagapattinam',
  'Namakkal',
  'Nilgiris',
  'Perambalur',
  'Pudukkottai',
  'Ramanathapuram',
  'Ranipet',
  'Salem',
  'Sivaganga',
  'Tenkasi',
  'Thanjavur',
  'Theni',
  'Thoothukudi',
  'Tiruchirappalli',
  'Tirunelveli',
  'Tirupathur',
  'Tiruppur',
  'Tiruvallur',
  'Tiruvannamalai',
  'Tiruvarur',
  'Vellore',
  'Viluppuram',
  'Virudhunagar',
];
