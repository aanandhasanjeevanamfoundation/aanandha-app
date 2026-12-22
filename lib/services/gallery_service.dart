import 'dart:typed_data';

import 'package:gal/gal.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'api_service.dart';
import 'error_log_service.dart';

/// Saves the pictures of the community chats into the phone's gallery by
/// themselves. A picture is saved once: its server path is remembered.
class GalleryService {
  static const _key = 'gallerysaved';
  static Set<String>? _saved;
  static final _busy = <String>{};

  static Future<Set<String>> _load() async {
    if (_saved != null) return _saved!;
    final p = await SharedPreferences.getInstance();
    return _saved = (p.getStringList(_key) ?? const <String>[]).toSet();
  }

  static Future<void> _remember(String path) async {
    final set = await _load();
    set.add(path);
    final p = await SharedPreferences.getInstance();
    // Keep the last 500 only.
    final keep = set.length > 500
        ? set.skip(set.length - 500).toList()
        : set.toList();
    await p.setStringList(_key, keep);
  }

  /// Marks a picture as already in the gallery (e.g. one the member picked
  /// from the gallery), so it is not saved a second time.
  static Future<void> markSaved(String path) => _remember(path);

  /// Downloads the picture at the server [path] and saves it to the gallery,
  /// unless it was saved before. Never throws.
  static Future<void> saveFromServer(String path) async {
    if ((await _load()).contains(path) || !_busy.add(path)) return;
    try {
      if (!await Gal.hasPermission(toAlbum: true) &&
          !await Gal.requestPermission(toAlbum: true))
        return;
      final res = await http
          .get(Uri.parse(ApiService.fileUrl(path)))
          .timeout(const Duration(seconds: 20));
      if (res.statusCode != 200 || res.bodyBytes.isEmpty) return;
      await Gal.putImageBytes(
        Uint8List.fromList(res.bodyBytes),
        album: 'Aanandha Sanjeevanam',
      );
      await _remember(path);
    } catch (e) {
      appErrorLog.add('Gallery', 'Could not save $path: $e');
    } finally {
      _busy.remove(path);
    }
  }

  /// Saves the picture at the server [path] when the member taps Save. It
  /// saves even if it was saved before, and says why when it fails.
  static Future<String?> saveNow(String path) async {
    try {
      if (!await Gal.hasPermission(toAlbum: true) &&
          !await Gal.requestPermission(toAlbum: true)) {
        return 'Allow photo access to save pictures';
      }
      final res = await http
          .get(Uri.parse(ApiService.fileUrl(path)))
          .timeout(const Duration(seconds: 30));
      if (res.statusCode != 200 || res.bodyBytes.isEmpty) {
        return 'The picture is no longer on the server';
      }
      await Gal.putImageBytes(
        Uint8List.fromList(res.bodyBytes),
        album: 'Aanandha Sanjeevanam',
      );
      await _remember(path);
      return null;
    } catch (e) {
      appErrorLog.add('Gallery', 'Could not save $path: $e');
      return 'Could not save the picture';
    }
  }

  /// Saves bytes the member just took with the camera.
  static Future<void> saveBytes(List<int> bytes, String path) async {
    try {
      if (!await Gal.hasPermission(toAlbum: true) &&
          !await Gal.requestPermission(toAlbum: true))
        return;
      await Gal.putImageBytes(
        Uint8List.fromList(bytes),
        album: 'Aanandha Sanjeevanam',
      );
      await _remember(path);
    } catch (e) {
      appErrorLog.add('Gallery', 'Could not save photo: $e');
    }
  }
}
