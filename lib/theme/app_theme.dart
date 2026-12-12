import 'package:flutter/services.dart';
import 'package:flutter/material.dart';

/// The colour themes the member can pick from the side menu.
enum ThemeColor {
  green('Green', 126),
  blue('Blue', 212),
  purple('Purple', 272);

  const ThemeColor(this.label, this.hue);

  final String label;
  final double hue;
}

/// The app's colours. They follow the chosen [color] and [dark] mode, so they
/// are getters: a widget that uses them cannot be `const`.
///
/// `green`, `greenDark` and `greenLight` are FILLS (white text stays readable
/// on them). For text and icons use `accent`, `accentDark`, `accentLight`,
/// which turn light in dark mode. The names say green; the hue follows [color].
class AppColors {
  static ThemeColor color = ThemeColor.green;
  static bool dark = false;

  /// Turns a green of the original palette into the chosen colour. Other
  /// hues (red, orange, blue ...) stay as they are.
  static Color tint(Color c) {
    if (color == ThemeColor.green) return c;
    final hsl = HSLColor.fromColor(c);
    if (hsl.hue < 70 || hsl.hue > 180) return c;
    return hsl.withHue(color.hue).toColor();
  }

  /// A colour written by hand that fills something: tinted, and a light one
  /// turns dark in dark mode.
  static Color fill(Color c) {
    final t = tint(c);
    final hsl = HSLColor.fromColor(t);
    if (!dark || hsl.lightness < 0.75) return t;
    return hsl
        .withLightness(0.17)
        .withSaturation(hsl.saturation * 0.5)
        .toColor();
  }

  /// A colour written by hand for text or icons: a dark one turns light in
  /// dark mode.
  static Color onPage(Color c) {
    final t = tint(c);
    final hsl = HSLColor.fromColor(t);
    if (!dark || hsl.lightness > 0.45) return t;
    return hsl.withLightness(0.80).toColor();
  }

  static Color _pick(int light, int night) => tint(Color(dark ? night : light));

  // White + logo green palette. `green` is sampled from the logo, so buttons
  // and the logo match exactly. `cream` is the page background and `card` the
  // fill of the cards on it.
  static Color get green => _pick(0xFF05600F, 0xFF1F7A2C);
  static Color get greenDark => _pick(0xFF03420A, 0xFF14641F);
  static Color get greenLight => _pick(0xFF2E8B3A, 0xFF2E8B3A);

  static Color get accent => _pick(0xFF05600F, 0xFF82D68E);
  static Color get accentDark => _pick(0xFF03420A, 0xFFA9E5B1);
  static Color get accentLight => _pick(0xFF2E8B3A, 0xFF8FDB99);

  static Color get mint => _pick(0xFFE1EEE2, 0xFF223A28);

  /// Page background: a very light tint, so white cards stand out.
  static Color get cream => _pick(0xFFF1F7F2, 0xFF0E1510);

  /// The two soft tints that cards and tiles take in turn.
  static List<Color> get pastels => [mint, _pick(0xFFF6F8F3, 0xFF1C281F)];
  static Color pastel(int i) => pastels[i % pastels.length];

  static Color get ink => accentDark;

  /// Soft tint of the hero cards and highlights.
  /// (Kept as a LinearGradient type, but one flat colour: no gradient look.)
  static LinearGradient get heroGradient {
    final c = _pick(0xFFDDEFE0, 0xFF1F3525);
    return LinearGradient(colors: [c, c]);
  }

  /// Brand fill of the main buttons.
  static LinearGradient get buttonGradient =>
      LinearGradient(colors: [green, green]);

  /// The soft shadow under every card.
  static List<BoxShadow> get softShadow => [
    BoxShadow(
      color: (dark ? Colors.black : green).withValues(alpha: dark ? 0.35 : 0.08),
      blurRadius: 20,
      offset: const Offset(0, 8),
    ),
  ];

  /// Fill of cards, sheets, fields and anything else that is white by day.
  static Color get card => _pick(0xFFFFFFFF, 0xFF18231B);
  static Color get glass => card;
  static Color get gold => tint(const Color(0xFF6FBF7A)); // accent, was gold
  static Color get text => _pick(0xFF1E3A2F, 0xFFE8F1EA);
  static Color get muted => _pick(0xFF4F6358, 0xFFA8BBAE);
  static Color get border => _pick(0xFFDDE6DC, 0xFF2D3D32);
  static const teal = Color(0xFF1F7A7A);
  static const purple = Color(0xFF8A5BB0);

  /// Phone status bar icons for a page in the page colour.
  static SystemUiOverlayStyle get overlay =>
      dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark;

  // Session types. Each has a solid color (white text stays readable on it)
  // and a light tint for card backgrounds.
  static const live = Color(0xFFD64545);
  static Color get liveTint =>
      Color(dark ? 0xFF3A2222 : 0xFFFBEAEA);
  static Color get free => green;
  static Color get freeTint => mint;
  static Color get premium => greenLight;
  static Color get premiumTint => mint;
}

class AppFonts {
  /// Body text, matches the logo's sub text.
  static const body = 'Poppins';

  /// Headings, closest match to the logo's name.
  static const heading = 'Poppins';
}

ThemeData buildAppTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: AppColors.green,
    brightness: AppColors.dark ? Brightness.dark : Brightness.light,
    primary: AppColors.accent,
    onPrimary: AppColors.dark ? AppColors.cream : Colors.white,
    surface: AppColors.cream,
    onSurface: AppColors.text,
  );
  // Body text (Poppins) is set a little
  // heavier, larger and in the dark text color to stay easy to read.
  final body = TextStyle(
    fontFamily: AppFonts.body,
    fontWeight: FontWeight.w500,
    color: AppColors.text,
    height: 1.4,
  );
  return ThemeData(
    colorScheme: scheme,
    fontFamily: AppFonts.body,
    textTheme: TextTheme(
      bodyLarge: TextStyle(
        fontFamily: AppFonts.body,
        fontSize: 16,
        fontWeight: FontWeight.w500,
        color: AppColors.text,
        height: 1.4,
      ),
      bodyMedium: TextStyle(
        fontFamily: AppFonts.body,
        fontSize: 14,
        fontWeight: FontWeight.w500,
        color: AppColors.text,
        height: 1.4,
      ),
      bodySmall: TextStyle(
        fontFamily: AppFonts.body,
        fontSize: 12,
        fontWeight: FontWeight.w500,
        color: AppColors.muted,
        height: 1.4,
      ),
      titleMedium: body,
      titleSmall: body,
      labelLarge: body,
    ),
    // Icons are dark green everywhere unless a screen sets another color.
    iconTheme: IconThemeData(color: AppColors.accentDark),
    scaffoldBackgroundColor: AppColors.cream,
    cardColor: AppColors.card,
    appBarTheme: AppBarTheme(
      backgroundColor: AppColors.green,
      foregroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: true,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
      ),
      systemOverlayStyle: SystemUiOverlayStyle.light,
      titleTextStyle: TextStyle(
        fontFamily: AppFonts.heading,
        fontSize: 20,
        color: Colors.white,
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.greenDark,
        foregroundColor: Colors.white,
        minimumSize: Size.fromHeight(54),
        elevation: 0,
        textStyle: TextStyle(
          fontFamily: AppFonts.body,
          fontSize: 16,
          fontWeight: FontWeight.w700,
        ),
        shape: StadiumBorder(),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      contentPadding: EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      filled: true,
      fillColor: AppColors.card,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(26),
        borderSide: BorderSide(color: AppColors.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(26),
        borderSide: BorderSide(color: AppColors.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(26),
        borderSide: BorderSide(color: AppColors.greenLight, width: 1.6),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: AppColors.card,
      elevation: 10,
      shadowColor: AppColors.green.withValues(alpha: 0.2),
      surfaceTintColor: Colors.transparent,
      indicatorColor: AppColors.mint,
      iconTheme: WidgetStatePropertyAll(
        IconThemeData(size: 30, color: AppColors.accent),
      ),
      labelTextStyle: WidgetStatePropertyAll(
        TextStyle(
          fontFamily: AppFonts.body,
          fontSize: 13,
          fontWeight: FontWeight.w700,
          color: AppColors.text,
        ),
      ),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: AppColors.card,
      selectedColor: AppColors.greenDark,
      shape: StadiumBorder(),
      side: BorderSide(color: AppColors.border),
      labelStyle: TextStyle(color: AppColors.text),
      secondaryLabelStyle: TextStyle(color: Colors.white),
    ),
    cardTheme: CardThemeData(
      color: AppColors.card,
      elevation: 6,
      shadowColor: AppColors.green.withValues(alpha: 0.12),
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: AppColors.card,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: AppColors.card,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: AppColors.greenDark,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        shape: StadiumBorder(),
        foregroundColor: AppColors.accentDark,
        side: BorderSide(color: AppColors.accentDark),
      ),
    ),
    listTileTheme: ListTileThemeData(
      iconColor: AppColors.accent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      contentPadding: EdgeInsets.symmetric(horizontal: 16),
    ),
    switchTheme: SwitchThemeData(
      // A plain switch: white thumb, dark green track when ON, grey when OFF.
      thumbColor: WidgetStatePropertyAll(Colors.white),
      trackColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected)
            ? AppColors.greenDark
            : Color(0xFFB9C4BC),
      ),
      trackOutlineColor: WidgetStatePropertyAll(Colors.transparent),
    ),
    tabBarTheme: TabBarThemeData(
      labelColor: AppColors.accent,
      unselectedLabelColor: AppColors.muted,
      indicatorColor: AppColors.accent,
      dividerColor: AppColors.border,
      labelStyle: TextStyle(fontWeight: FontWeight.w700),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: AppColors.greenDark,
      foregroundColor: Colors.white,
      shape: StadiumBorder(),
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(
      color: AppColors.accent,
      linearTrackColor: AppColors.mint,
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: AppColors.accentDark,
        shape: StadiumBorder(),
      ),
    ),
    dividerColor: AppColors.border,
  );
}

/// The three colours of one Health card: [color] on the card, [tint] behind it
/// and [light] on the dark green wheel.
class HealthPartColors {
  const HealthPartColors(this.color, this.tint, this.light);

  final Color color, tint, light;
}

/// Colours of the four Health parts, one hue for each feature so they are
/// easy to tell apart: Water is blue, Food is orange, Activity follows the
/// app's green and Meditation is purple. Every part uses the same lightness
/// steps, so the page stays calm and matches the rest of the app.
class HealthTheme {
  static Color get base => AppColors.accent;

  /// The hue of each part: 0 Water, 1 Food, 2 Activity, 3 Meditation.
  static List<double> get hues => <double>[205, 28, HSLColor.fromColor(base).hue, 268];

  static HealthPartColors part(int index) {
    final hue = hues[index];
    Color tone(double s, double l) => HSLColor.fromAHSL(1, hue, s, l).toColor();
    return HealthPartColors(
      tone(0.80, AppColors.dark ? 0.75 : 0.22),
      tone(0.45, AppColors.dark ? 0.18 : 0.92),
      tone(0.70, 0.72),
    );
  }
}

/// Calendar colours built from ONE base colour. Change [base] (or [hueStep])
/// and the whole calendar follows. [hueStep] = degrees the hue turns each
/// month; set it to 0 for a single-colour calendar in the base theme.
class CalendarTheme {
  CalendarTheme._(this.card, this.text, this.daily, this.special, this.heroEnd);

  static Color get base => AppColors.green;
  static const hueStep = 0.0;

  final Color card; // soft card / hero start
  final Color text; // deep text + gradient end
  final Color daily; // daily meditation day
  final Color special; // special meditation day
  final Color heroEnd; // hero gradient end

  static CalendarTheme forMonth(int month) {
    final hsl = HSLColor.fromColor(base);
    final hue = (hsl.hue + hueStep * (month - 1)) % 360;
    Color tone(double s, double l) => HSLColor.fromAHSL(1, hue, s, l).toColor();
    return CalendarTheme._(
      tone(0.45, AppColors.dark ? 0.20 : 0.92),
      tone(0.65, AppColors.dark ? 0.82 : 0.18),
      tone(0.55, 0.78),
      tone(0.75, 0.30),
      tone(0.55, 0.80),
    );
  }
}
