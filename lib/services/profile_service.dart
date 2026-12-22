import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'api_service.dart';
import 'auth_service.dart';
import 'community_service.dart';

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
    unawaited(syncPhotoIfNeeded());
  }

  Future<void> removePhoto() async {
    await _deleteOldPhoto();
    photoPath = '';
    await _prefs?.remove('p_photo');
    notifyListeners();
    unawaited(syncPhotoIfNeeded());
  }

  bool _syncingPhoto = false;

  /// Makes the photo on the server the same as this phone's, so the other
  /// members of the communities see it too. Does nothing when the member is
  /// not signed in, offline, or the server already has this photo; it simply
  /// tries again the next time (the community page asks too).
  Future<void> syncPhotoIfNeeded() async {
    final token = appAuth.token;
    if (token == null || _syncingPhoto) return;
    final path = photoPath;
    if (_prefs?.getString('p_photo_synced') == path) return;
    _syncingPhoto = true;
    try {
      String? url;
      if (path.isNotEmpty) {
        final file = File(path);
        if (!file.existsSync()) return;
        url = await ApiService.uploadImage(
          await file.readAsBytes(),
          'jpg',
          token: token,
        );
      }
      await CommunityService.setProfilePhoto(url);
      await _prefs?.setString('p_photo_synced', path);
    } catch (_) {
      // Offline or an older server: the next call tries again.
    } finally {
      _syncingPhoto = false;
    }
    // The member picked another photo while this one was being sent.
    if (photoPath != path) unawaited(syncPhotoIfNeeded());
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
