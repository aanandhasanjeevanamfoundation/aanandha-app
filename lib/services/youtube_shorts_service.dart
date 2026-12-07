import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../config/youtube_shorts.dart';
import 'api_service.dart';
import 'error_log_service.dart';

class YoutubeShort {
  const YoutubeShort({
    required this.id,
    required this.title,
    required this.thumbnail,
  });

  final String id;
  final String title;
  final String thumbnail;
}

/// Gets the video id from a youtube.com/shorts/, watch?v= or youtu.be link.
String? youtubeIdFromLink(String link) {
  final uri = Uri.tryParse(link.trim());
  if (uri == null) return null;
  if (uri.host.contains('youtu.be') && uri.pathSegments.isNotEmpty) {
    return uri.pathSegments.first;
  }
  final segs = uri.pathSegments;
  final i = segs.indexOf('shorts');
  if (i >= 0 && i + 1 < segs.length) return segs[i + 1];
  return uri.queryParameters['v'];
}

/// Loads the title and picture of each Short in [youtubeShortLinks].
class YoutubeShorts extends ChangeNotifier {
  List<YoutubeShort> items = const [];
  bool _loading = false;

  /// First asks the backend for the channel's latest Shorts (the YouTube key
  /// lives there). If that is not set up, the links in the config are used.
  Future<void> load() async {
    if (_loading) return;
    _loading = true;
    try {
      final list = await ApiService.getList('/shorts');
      final fromServer = [
        for (final j in list)
          YoutubeShort(
            id: (j as Map<String, dynamic>)['id'] as String,
            title: j['title'] as String? ?? 'YouTube Short',
            thumbnail: j['thumbnail'] as String? ?? '',
          ),
      ];
      if (fromServer.isNotEmpty) {
        items = fromServer;
        _loading = false;
        notifyListeners();
        return;
      }
    } catch (e) {
      // Not set up or offline: fall back to the links below.
      debugPrint('Shorts from backend: $e');
    }
    // The server cannot be reached: read the channel's own public feed.
    if (youtubeShortLinks.isEmpty) {
      final fromFeed = await _fromChannelFeed();
      if (fromFeed.isNotEmpty) items = fromFeed;
      _loading = false;
      if (fromFeed.isNotEmpty) notifyListeners();
      return;
    }
    final found = <YoutubeShort>[];
    for (final link in youtubeShortLinks) {
      final id = youtubeIdFromLink(link);
      if (id == null) {
        appErrorLog.add('YouTube', 'Not a YouTube link: $link');
        continue;
      }
      var title = 'YouTube Short';
      try {
        final res = await http
            .get(
              Uri.parse(
                'https://www.youtube.com/oembed?format=json&url='
                '${Uri.encodeComponent('https://www.youtube.com/shorts/$id')}',
              ),
            )
            .timeout(const Duration(seconds: 8));
        if (res.statusCode == 200) {
          title =
              (jsonDecode(res.body) as Map<String, dynamic>)['title']
                  as String? ??
              title;
        }
      } catch (e) {
        appErrorLog.add('YouTube', 'Could not load title for $id: $e');
      }
      found.add(
        YoutubeShort(
          id: id,
          title: title,
          thumbnail: 'https://img.youtube.com/vi/$id/hqdefault.jpg',
        ),
      );
    }
    items = found;
    _loading = false;
    notifyListeners();
  }
}

/// Reads the channel's public YouTube feed (no key and no server needed) and
/// keeps only the Shorts.
Future<List<YoutubeShort>> _fromChannelFeed() async {
  try {
    final res = await http
        .get(
          Uri.parse(
            'https://www.youtube.com/feeds/videos.xml?channel_id='
            '$youtubeChannelId',
          ),
        )
        .timeout(const Duration(seconds: 10));
    if (res.statusCode != 200) return const [];
    final found = <YoutubeShort>[];
    for (final m in RegExp(r'<entry>([\s\S]*?)</entry>').allMatches(res.body)) {
      final entry = m.group(1)!;
      final id = RegExp(r'<yt:videoId>([^<]+)</yt:videoId>')
          .firstMatch(entry)
          ?.group(1);
      final title = RegExp(r'<title>([^<]*)</title>')
          .firstMatch(entry)
          ?.group(1);
      if (id == null) continue;
      found.add(
        YoutubeShort(
          id: id,
          title: _unescape(title ?? 'YouTube Short'),
          thumbnail: 'https://i.ytimg.com/vi/$id/hqdefault.jpg',
        ),
      );
    }
    // The feed also has long videos. A Short answers 200 on its /shorts/ page,
    // a long video is sent somewhere else.
    final checks = await Future.wait(found.take(15).map(_isShort));
    final shorts = <YoutubeShort>[
      for (var i = 0; i < checks.length; i++)
        if (checks[i]) found[i],
    ];
    return shorts.take(12).toList();
  } catch (e) {
    appErrorLog.add('YouTube', 'Could not read the channel feed: $e');
    return const [];
  }
}

Future<bool> _isShort(YoutubeShort v) async {
  final client = http.Client();
  try {
    final req = http.Request(
      'HEAD',
      Uri.parse('https://www.youtube.com/shorts/${v.id}'),
    )..followRedirects = false;
    final res = await client.send(req).timeout(const Duration(seconds: 8));
    return res.statusCode == 200;
  } catch (_) {
    return false;
  } finally {
    client.close();
  }
}

String _unescape(String s) => s
    .replaceAll('&amp;', '&')
    .replaceAll('&quot;', '"')
    .replaceAll('&#39;', "'")
    .replaceAll('&apos;', "'")
    .replaceAll('&lt;', '<')
    .replaceAll('&gt;', '>');

final youtubeShorts = YoutubeShorts();
