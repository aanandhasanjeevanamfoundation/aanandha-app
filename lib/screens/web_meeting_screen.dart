import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_android/webview_flutter_android.dart';

import '../services/language_service.dart';
import '../services/link_service.dart';
import '../services/profile_service.dart';
import '../services/zoom_service.dart';
import '../theme/app_theme.dart';
import '../widgets/ui.dart';

/// The class on its own page inside the app: Zoom's web meeting in a web view.
/// Used while the server has no Zoom SDK keys. Zoom does not officially support
/// this, so the member can always switch to the Zoom app from the top strip.
class WebMeetingScreen extends StatefulWidget {
  const WebMeetingScreen({super.key, required this.link});

  /// The ordinary meeting link, https://….zoom.us/j/<number>?pwd=…
  final String link;

  /// The web meeting page behind a meeting link, or null for any other link.
  static Uri? webUrl(String link) {
    final url = Uri.tryParse(link);
    if (url == null || !_isZoom(url)) return null;
    final m = RegExp(r'^/j/(\d{9,12})$').firstMatch(url.path);
    if (m == null) return null;
    final pwd = url.queryParameters['pwd'];
    return Uri.https('app.zoom.us', '/wc/${m[1]}/join', {
      'fromPWA': '1',
      'pwd': ?pwd,
    });
  }

  static bool _isZoom(Uri url) =>
      url.scheme == 'https' &&
      (url.host == 'zoom.us' || url.host.endsWith('.zoom.us'));

  @override
  State<WebMeetingScreen> createState() => _WebMeetingScreenState();
}

class _WebMeetingScreenState extends State<WebMeetingScreen> {
  // A computer browser's name: to a phone browser Zoom only offers its own app.
  static const _desktopAgent =
      'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 '
      '(KHTML, like Gecko) Chrome/130.0.0.0 Safari/537.36';

  // The narrowest width Zoom's page fits in without being cut off.
  static const _pageWidth = 440;

  late final WebViewController _web;
  var _loading = true;
  // Turned sideways: more room for the video and Zoom's buttons.
  var _wide = false;

  @override
  void initState() {
    super.initState();
    // Camera and microphone go only to Zoom: the page cannot leave zoom.us.
    _web = WebViewController(onPermissionRequest: (r) => r.grant())
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setUserAgent(_desktopAgent)
      ..setNavigationDelegate(
        NavigationDelegate(
          onNavigationRequest: (r) {
            final url = Uri.tryParse(r.url);
            // Stops "open in the Zoom app" links, so the class stays here.
            final stays =
                !r.isMainFrame ||
                (url != null && WebMeetingScreen._isZoom(url));
            return stays
                ? NavigationDecision.navigate
                : NavigationDecision.prevent;
          },
          onPageFinished: (url) {
            if (!mounted) return;
            setState(() => _loading = false);
            if (url.startsWith('https://')) _adjustPage();
          },
        ),
      );
    final platform = _web.platform;
    if (platform is AndroidWebViewController) {
      // The teacher's voice and video start without an extra tap.
      platform.setMediaPlaybackRequiresUserGesture(false);
    }
    _open();
  }

  /// assets/zoom_theme.css, with the app's own font in front of it.
  static Future<String> _theme() async {
    final css = StringBuffer();
    for (final (name, weight) in [('Regular', 400), ('SemiBold', 600)]) {
      final font = await rootBundle.load('assets/fonts/Poppins-$name.ttf');
      final bytes = font.buffer.asUint8List(
        font.offsetInBytes,
        font.lengthInBytes,
      );
      css.write(
        '@font-face{font-family:AsfPoppins;font-weight:$weight;'
        'src:url(data:font/ttf;base64,${base64Encode(bytes)})}',
      );
    }
    css.write(await rootBundle.loadString('assets/zoom_theme.css'));
    return css.toString();
  }

  /// Fits Zoom's page to the phone's width, dresses it in the app's colours
  /// (assets/zoom_theme.css) and types the member's name. The member presses
  /// Join: Zoom's CAPTCHA refuses a join that the app presses by itself.
  Future<void> _adjustPage() async {
    final name = jsonEncode(appProfile.displayName);
    try {
      final theme = jsonEncode(await _theme());
      await _web.runJavaScript('''
(function () {
  var view = document.querySelector('meta[name=viewport]');
  if (!view) {
    view = document.createElement('meta');
    view.name = 'viewport';
    document.head.appendChild(view);
  }
  function fit() {
    view.content = screen.width > screen.height
        ? 'width=device-width' : 'width=$_pageWidth';
  }
  fit();
  window.addEventListener('orientationchange', function () {
    setTimeout(fit, 300);
  });
  var named = false;
  clearInterval(window.asfTimer);
  // Kept running: Zoom builds its page late, inside a frame of the same site,
  // and may build it again.
  window.asfTimer = setInterval(function () {
    var frame = document.getElementById('webclient');
    var page = (frame && frame.contentDocument) || document;
    if (!page.head) return;
    if (!page.getElementById('asf-theme')) {
      var style = page.createElement('style');
      style.id = 'asf-theme';
      style.textContent = $theme;
      page.head.appendChild(style);
    }
    var box = page.getElementById('input-for-name');
    if (named || !box) return;
    named = true;
    if (box.value) return;
    // Set it the way typing does, so the page notices and enables Join.
    Object.getOwnPropertyDescriptor(
        page.defaultView.HTMLInputElement.prototype, 'value')
        .set.call(box, $name);
    box.dispatchEvent(new Event('input', { bubbles: true }));
  }, 400);
})();
''');
    } catch (_) {
      // The page still works, in Zoom's own colours.
    }
  }

  Future<void> _open() async {
    ZoomService.keepScreenOn(true);
    final allowed = await ZoomService.askCameraAndMic();
    if (!mounted) return;
    if (!allowed) {
      showSnack(context, 'Allow camera and microphone to talk in the class');
    }
    await _web.loadRequest(WebMeetingScreen.webUrl(widget.link)!);
  }

  @override
  void dispose() {
    // Leaves the meeting, so the camera and microphone stop.
    _web.loadRequest(Uri.parse('about:blank'));
    ZoomService.keepScreenOn(false);
    // Back to the upright screen the rest of the app is made for.
    SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
    super.dispose();
  }

  void _rotate() {
    setState(() => _wide = !_wide);
    SystemChrome.setPreferredOrientations(
      _wide
          ? [DeviceOrientation.landscapeLeft, DeviceOrientation.landscapeRight]
          : [DeviceOrientation.portraitUp],
    );
  }

  Future<void> _openZoomApp() async {
    var opened = false;
    try {
      opened = await LinkService.open(widget.link);
    } catch (_) {
      // No app can open the link.
    }
    if (!mounted) return;
    if (opened) {
      Navigator.of(context).pop();
    } else {
      showSnack(context, 'Could not open Zoom');
    }
  }

  @override
  Widget build(BuildContext context) {
    // The app's own light top strip; the buttons never cover Zoom's.
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppColors.overlay.copyWith(
        statusBarColor: AppColors.cream,
      ),
      child: Scaffold(
        backgroundColor: AppColors.cream,
        body: SafeArea(
          child: Column(
            children: [
              _buttons(),
              Expanded(
                child: Stack(
                  children: [
                    WebViewWidget(controller: _web),
                    if (_loading)
                      ColoredBox(
                        color: AppColors.cream,
                        child: Center(
                          child: CircularProgressIndicator(
                            color: AppColors.accent,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buttons() {
    return SizedBox(
      height: 48,
      child: Row(
        children: [
          IconButton(
            onPressed: () => Navigator.of(context).pop(),
            tooltip: tr('Leave the class'),
            padding: EdgeInsets.zero,
            color: AppColors.greenDark,
            icon: const Icon(Icons.arrow_back),
          ),
          Expanded(
            child: Text(
              'Live Class',
              style: TextStyle(
                fontFamily: AppFonts.heading,
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: AppColors.accentDark,
              ),
            ),
          ),
          IconButton(
            onPressed: _rotate,
            tooltip: tr('Turn the screen'),
            padding: EdgeInsets.zero,
            color: AppColors.greenDark,
            icon: const Icon(Icons.screen_rotation),
          ),
          IconButton(
            onPressed: _openZoomApp,
            tooltip: tr('Open in Zoom app'),
            padding: EdgeInsets.zero,
            color: AppColors.greenDark,
            icon: const Icon(Icons.open_in_new),
          ),
        ],
      ),
    );
  }
}
