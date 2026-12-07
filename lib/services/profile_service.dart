import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The signed-in member's profile, saved on the device.
class UserProfile extends ChangeNotifier {
  String firstName = '';
  String lastName = '';
  String email = '';
  String phone = '';
  String gender = '';
  String country = 'India';
  String state = '';
  String district = '';
  DateTime? dob;
  String photoPath = '';

  SharedPreferences? _prefs;

  String get fullName => '$firstName $lastName'.trim();

  String get displayName => fullName.isEmpty ? 'Member' : fullName;

  Future<void> load() async {
    try {
      final p = _prefs = await SharedPreferences.getInstance();
      firstName = p.getString('p_first') ?? '';
      lastName = p.getString('p_last') ?? '';
      email = p.getString('p_email') ?? '';
      phone = p.getString('p_phone') ?? '';
      gender = p.getString('p_gender') ?? '';
      country = p.getString('p_country') ?? 'India';
      state = p.getString('p_state') ?? '';
      // Old versions saved this as 'p_city'.
      district = p.getString('p_district') ?? p.getString('p_city') ?? '';
      final dobMillis = p.getInt('p_dob');
      dob = dobMillis == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(dobMillis);
      photoPath = p.getString('p_photo') ?? '';
      if (photoPath.isNotEmpty && !File(photoPath).existsSync()) {
        photoPath = '';
      }
      notifyListeners();
    } catch (_) {
      // Fall back to an empty profile if storage is unavailable.
    }
  }

  /// Updates the fields that are passed in and saves them.
  Future<void> update({
    String? firstName,
    String? lastName,
    String? email,
    String? phone,
    String? gender,
    String? country,
    String? state,
    String? district,
    DateTime? dob,
    bool clearDob = false,
  }) async {
    this.firstName = firstName ?? this.firstName;
    this.lastName = lastName ?? this.lastName;
    this.email = email ?? this.email;
    this.phone = phone ?? this.phone;
    this.gender = gender ?? this.gender;
    this.country = country ?? this.country;
    this.state = state ?? this.state;
    this.district = district ?? this.district;
    this.dob = clearDob ? null : (dob ?? this.dob);
    final p = _prefs;
    if (p != null) {
      await p.setString('p_first', this.firstName);
      await p.setString('p_last', this.lastName);
      await p.setString('p_email', this.email);
      await p.setString('p_phone', this.phone);
      await p.setString('p_gender', this.gender);
      await p.setString('p_country', this.country);
      await p.setString('p_state', this.state);
      await p.setString('p_district', this.district);
      await p.remove('p_city');
      final d = this.dob;
      if (d == null) {
        await p.remove('p_dob');
      } else {
        await p.setInt('p_dob', d.millisecondsSinceEpoch);
      }
    }
    notifyListeners();
  }

  /// Copies the picked image into app storage and uses it as the photo.
  Future<void> setPhoto(String sourcePath) async {
    final dir = await getApplicationDocumentsDirectory();
    final name = 'profile_${DateTime.now().millisecondsSinceEpoch}.jpg';
    final saved = await File(sourcePath).copy('${dir.path}/$name');
    await _deleteOldPhoto();
    photoPath = saved.path;
    await _prefs?.setString('p_photo', photoPath);
    notifyListeners();
  }

  Future<void> removePhoto() async {
    await _deleteOldPhoto();
    photoPath = '';
    await _prefs?.remove('p_photo');
    notifyListeners();
  }

  bool get hasPassword => (_prefs?.getString('p_pw') ?? '').isNotEmpty;

  /// Stores a salted hash of [password] on this device.
  Future<void> setPassword(String password) async {
    final salt = DateTime.now().microsecondsSinceEpoch.toString();
    await _prefs?.setString('p_pw', '$salt:${_hash(salt, password)}');
  }

  bool verifyPassword(String password) {
    final stored = _prefs?.getString('p_pw') ?? '';
    final parts = stored.split(':');
    if (parts.length != 2) return false;
    return _hash(parts[0], password) == parts[1];
  }

  String _hash(String salt, String password) =>
      sha256.convert(utf8.encode('$salt$password')).toString();

  /// Removes everything saved about the member on this device.
  Future<void> clear() async {
    await _deleteOldPhoto();
    for (final key in _prefs?.getKeys().toList() ?? <String>[]) {
      if (key.startsWith('p_')) await _prefs?.remove(key);
    }
    firstName = lastName = email = phone = gender = state = district =
        photoPath = '';
    country = 'India';
    dob = null;
    notifyListeners();
  }

  Future<void> _deleteOldPhoto() async {
    if (photoPath.isEmpty) return;
    try {
      await File(photoPath).delete();
    } catch (_) {
      // Already gone.
    }
  }
}

final appProfile = UserProfile();
