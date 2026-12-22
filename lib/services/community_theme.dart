import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// How the community chats look for this member: the page behind the bubbles
/// (a colour or the member's own photo), the colour of their own bubbles and
/// the text size. It is kept on the phone.
class CommunityTheme extends ChangeNotifier {
  /// Page colours to choose from: name and colour.
  static const wallpapers = <(String, Color)>[
    ('Soft green', Color(0xFFEAF1E6)),
    ('Sky', Color(0xFFE3F0FA)),
    ('Rose', Color(0xFFFBE9EF)),
    ('Sand', Color(0xFFF5EDDC)),
    ('Lavender', Color(0xFFEEE9F8)),
    ('Night', Color(0xFF1F2A24)),
  ];

  /// Colours of the member's own bubbles.
  static const bubbles = <(String, Color)>[
    ('Green', Color(0xFFD3EDC9)),
    ('Blue', Color(0xFFCDE5F7)),
    ('Pink', Color(0xFFF8D4E0)),
    ('Yellow', Color(0xFFF7E8B8)),
    ('Purple', Color(0xFFE0D5F5)),
    ('Orange', Color(0xFFFAD9BC)),
  ];

  /// Colours of the bubbles of the other members. "Default" keeps the card
  /// colour of the app (null).
  static const received = <(String, Color?)>[
    ('Default', null),
    ('White', Color(0xFFFFFFFF)),
    ('Mint', Color(0xFFDDF1EA)),
    ('Cream', Color(0xFFFFF6E0)),
    ('Grey', Color(0xFFE6E8EB)),
    ('Dark', Color(0xFF38443D)),
  ];

  /// Bubble shapes: name and corner radius.
  static const shapes = <(String, double)>[
    ('Round', 14),
    ('Pill', 22),
    ('Square', 5),
  ];

  static const textScales = <(String, double)>[
    ('Small', 0.9),
    ('Normal', 1.0),
    ('Large', 1.2),
  ];

  int wallpaper = 0;
  int bubble = 0;
  int textScale = 1;
  int receivedBubble = 0;
  int shape = 0;

  /// How much a photo page is darkened, from 0 (none) to 0.6.
  double dim = 0;

  /// Path of the member's own photo used as the page, or null.
  String? photoPath;

  bool _loaded = false;

  /// The look the admin chose for the community that is open (wallpaper,
  /// bubble, received, shape). While it is set, it is used instead of the
  /// member's own wallpaper, colours and shape. Text size stays personal.
  Map<String, int>? _shared;

  bool get hasShared => _shared != null;

  /// Sets or clears the admin's look. Safe to call while the tree is built or
  /// torn down: listeners are told right after.
  void setShared(Map<String, int>? look) {
    if (_sameLook(_shared, look)) return;
    _shared = look;
    scheduleMicrotask(notifyListeners);
  }

  static bool _sameLook(Map<String, int>? a, Map<String, int>? b) {
    if (a == null || b == null) return a == b;
    return a['wallpaper'] == b['wallpaper'] &&
        a['bubble'] == b['bubble'] &&
        a['received'] == b['received'] &&
        a['shape'] == b['shape'];
  }

  int _pick(String key, int own, int length) =>
      ((_shared?[key]) ?? own).clamp(0, length - 1);

  int get _wallpaperIndex => _pick('wallpaper', wallpaper, wallpapers.length);
  int get _bubbleIndex => _pick('bubble', bubble, bubbles.length);
  int get _receivedIndex => _pick('received', receivedBubble, received.length);
  int get _shapeIndex => _pick('shape', shape, shapes.length);

  /// The admin's look as numbers, taken from the member's own choices.
  Map<String, int> get ownLook => {
    'wallpaper': wallpaper,
    'bubble': bubble,
    'received': receivedBubble,
    'shape': shape,
  };

  Color get wallpaperColor => wallpapers[_wallpaperIndex].$2;
  Color get bubbleColor => bubbles[_bubbleIndex].$2;
  double get scale => textScales[textScale].$2;
  double get radius => shapes[_shapeIndex].$2;

  /// Colour of the other members' bubbles, or [fallback] for "Default".
  Color receivedColor(Color fallback) =>
      received[_receivedIndex].$2 ?? fallback;

  /// Text on the other members' bubbles: light on the dark bubble, otherwise
  /// null (the normal text colour).
  Color? get receivedText =>
      received[_receivedIndex].$2 == const Color(0xFF38443D)
      ? Colors.white
      : null;

  /// Darkens the photo page (null when nothing to apply).
  ColorFilter? get dimFilter => dim <= 0
      ? null
      : ColorFilter.mode(Colors.black.withValues(alpha: dim), BlendMode.darken);

  /// A dark page needs light text.
  bool get darkPage =>
      photoFile == null && _wallpaperIndex == wallpapers.length - 1;

  File? get photoFile {
    // The admin's look is a colour page, so it replaces a personal photo.
    if (_shared != null) return null;
    final p = photoPath;
    if (p == null) return null;
    final f = File(p);
    return f.existsSync() ? f : null;
  }

  Future<void> load() async {
    if (_loaded) return;
    _loaded = true;
    final p = await SharedPreferences.getInstance();
    wallpaper = (p.getInt('ct_wallpaper') ?? 0).clamp(0, wallpapers.length - 1);
    bubble = (p.getInt('ct_bubble') ?? 0).clamp(0, bubbles.length - 1);
    textScale = (p.getInt('ct_text') ?? 1).clamp(0, textScales.length - 1);
    receivedBubble =
        (p.getInt('ct_received') ?? 0).clamp(0, received.length - 1);
    shape = (p.getInt('ct_shape') ?? 0).clamp(0, shapes.length - 1);
    dim = (p.getDouble('ct_dim') ?? 0).clamp(0.0, 0.6);
    photoPath = p.getString('ct_photo');
    notifyListeners();
  }

  Future<void> _save() async {
    final p = await SharedPreferences.getInstance();
    await p.setInt('ct_wallpaper', wallpaper);
    await p.setInt('ct_bubble', bubble);
    await p.setInt('ct_text', textScale);
    await p.setInt('ct_received', receivedBubble);
    await p.setInt('ct_shape', shape);
    await p.setDouble('ct_dim', dim);
    if (photoPath == null) {
      await p.remove('ct_photo');
    } else {
      await p.setString('ct_photo', photoPath!);
    }
  }

  void setWallpaper(int i) {
    wallpaper = i;
    photoPath = null; // A colour replaces the photo.
    notifyListeners();
    _save();
  }

  void setBubble(int i) {
    bubble = i;
    notifyListeners();
    _save();
  }

  void setReceived(int i) {
    receivedBubble = i;
    notifyListeners();
    _save();
  }

  void setShape(int i) {
    shape = i;
    notifyListeners();
    _save();
  }

  void setDim(double v) {
    dim = v.clamp(0.0, 0.6);
    notifyListeners();
    _save();
  }

  void setTextScale(int i) {
    textScale = i;
    notifyListeners();
    _save();
  }

  /// Keeps a copy of the picked photo inside the app and uses it as the page.
  Future<void> setPhoto(File picked) async {
    final dir = await getApplicationDocumentsDirectory();
    final name = 'chat_wallpaper_${DateTime.now().millisecondsSinceEpoch}.jpg';
    final copy = await picked.copy('${dir.path}/$name');
    final old = photoPath;
    photoPath = copy.path;
    notifyListeners();
    await _save();
    if (old != null) {
      try {
        await File(old).delete();
      } catch (_) {}
    }
  }

  Future<void> reset() async {
    final old = photoPath;
    wallpaper = 0;
    bubble = 0;
    textScale = 1;
    receivedBubble = 0;
    shape = 0;
    dim = 0;
    photoPath = null;
    notifyListeners();
    await _save();
    if (old != null) {
      try {
        await File(old).delete();
      } catch (_) {}
    }
  }
}

final communityTheme = CommunityTheme();
