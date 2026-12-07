import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'link_service.dart';
import 'profile_service.dart';

/// Opens a Zoom class. On Android the meeting opens inside the app with the
/// Zoom Meeting SDK (see ZoomChannel.kt) when the server has its keys, else in
/// the Zoom app. Either way the member goes straight in, with their name.
class ZoomService {
  static const _channel = MethodChannel('asf/zoom');

  /// The address that makes the Zoom app join the meeting behind [link] as
  /// [name], or null when it is not a meeting link.
  static String? appLink(String link, String name) {
    final url = Uri.tryParse(link);
    if (url == null || url.scheme != 'https') return null;
    if (url.host != 'zoom.us' && !url.host.endsWith('.zoom.us')) return null;
    final m = RegExp(r'^/j/(\d{9,12})$').firstMatch(url.path);
    if (m == null) return null;
    final pwd = url.queryParameters['pwd'];
    return 'zoomus://zoom.us/join?confno=${m[1]}'
        '${pwd == null ? '' : '&pwd=${Uri.encodeComponent(pwd)}'}'
        '&uname=${Uri.encodeComponent(name)}';
  }

  /// Joins the meeting behind [link]. Returns null when it opened, else a
  /// message to show the member.
  static Future<String?> join(BuildContext context, String link) async {
    // The Zoom app joins without a name or Join page.
    final direct = appLink(link, appProfile.displayName);
    if (direct != null && !kIsWeb) {
      try {
        if (await LinkService.open(direct)) return null;
      } catch (_) {
        // The Zoom app is not installed.
      }
    }
    // No Zoom app, or not a meeting link: the ordinary link opens instead.
    try {
      if (await LinkService.open(link)) return null;
    } catch (_) {
      // No app can open the link.
    }
    return 'Could not open Zoom';
  }

  /// Stops the screen from switching off during a class.
  static Future<void> keepScreenOn(bool on) async {
    try {
      await _channel.invokeMethod<void>('keepScreenOn', {'on': on});
    } on PlatformException {
      // The class still works; only the screen may switch off.
    } on MissingPluginException {
      // An older app build.
    }
  }

  /// Asks the phone to let the app use the camera and microphone. True when
  /// both are allowed.
  static Future<bool> askCameraAndMic() async {
    try {
      return await _channel.invokeMethod<bool>('permissions') ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }
}
