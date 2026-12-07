import 'package:url_launcher/url_launcher.dart';

class LinkService {
  /// Opens [url] in the browser or the matching app. Returns true on success.
  static Future<bool> open(String url) {
    return launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
  }
}
