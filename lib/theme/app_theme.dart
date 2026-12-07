import 'package:flutter/services.dart';
import 'package:flutter/material.dart';

class AppColors {
  // White + logo green palette. `green` is sampled from the logo, so buttons
  // and the logo match exactly. `cream` is the page background (white) and
  // `card` a soft tint so cards stand out on white.
  static const green = Color(0xFF05600F);
  static const greenDark = Color(0xFF03420A);
  static const greenLight = Color(0xFF2E8B3A);
  static const mint = Color(0xFFE1EEE2);

  /// Page background: a very light green tint, so white cards stand out.
  static const cream = Color(0xFFF1F7F2);

  /// The two soft tints of the green theme that cards and tiles take in turn.
  static const pastels = [Color(0xFFE1EEE2), Color(0xFFF6F8F3)];
  static Color pastel(int i) => pastels[i % pastels.length];

  static const ink = Color(0xFF03420A);

  /// Soft green gradient of the hero cards and highlights.
  /// (Kept as a LinearGradient type, but one flat colour: no gradient look.)
  static const heroGradient = LinearGradient(
    colors: [Color(0xFFDDEFE0), Color(0xFFDDEFE0)],
  );

  /// Brand gradient of the main buttons.
  static const buttonGradient = LinearGradient(
    colors: [Color(0xFF05600F), Color(0xFF05600F)],
  );

  /// The soft shadow under every white card.
  static List<BoxShadow> softShadow = [
    BoxShadow(
      color: const Color(0xFF05600F).withValues(alpha: 0.08),
      blurRadius: 20,
      offset: const Offset(0, 8),
    ),
  ];

  /// White card fill (cards sit on the tinted page).
  static const glass = Color(0xFFFFFFFF);
  static const card = Color(0xFFFFFFFF);
  static const gold = Color(0xFF6FBF7A); // theme accent green (was gold)
  static const text = Color(0xFF1E3A2F);
  static const muted = Color(0xFF4F6358);
  static const border = Color(0xFFDDE6DC);
  static const teal = Color(0xFF1F7A7A);
  static const purple = Color(0xFF8A5BB0);

  // Session types. Each has a solid color (white text stays readable on it)
  // and a light tint for card backgrounds.
  static const live = Color(0xFFD64545);
  static const liveTint = Color(0xFFFBEAEA);
  static const free = green;
  static const freeTint = Color(0xFFE1EEE2);
  static const premium = Color(0xFF2E8B3A);
  static const premiumTint = Color(0xFFE1EEE2);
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
    primary: AppColors.green,
    surface: AppColors.cream,
    onSurface: AppColors.text,
  );
  // Body text (Poppins) is set a little
  // heavier, larger and in the dark text color to stay easy to read.
  const body = TextStyle(
    fontFamily: AppFonts.body,
    fontWeight: FontWeight.w500,
    color: AppColors.text,
    height: 1.4,
  );
  return ThemeData(
    colorScheme: scheme,
    fontFamily: AppFonts.body,
    textTheme: const TextTheme(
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
    iconTheme: const IconThemeData(color: AppColors.greenDark),
    scaffoldBackgroundColor: AppColors.cream,
    cardColor: AppColors.card,
    appBarTheme: const AppBarTheme(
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
        minimumSize: const Size.fromHeight(54),
        elevation: 0,
        textStyle: const TextStyle(
          fontFamily: AppFonts.body,
          fontSize: 16,
          fontWeight: FontWeight.w700,
        ),
        shape: const StadiumBorder(),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(26),
        borderSide: const BorderSide(color: AppColors.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(26),
        borderSide: const BorderSide(color: AppColors.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(26),
        borderSide: const BorderSide(color: AppColors.greenLight, width: 1.6),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: Colors.white,
      elevation: 10,
      shadowColor: AppColors.green.withValues(alpha: 0.2),
      surfaceTintColor: Colors.transparent,
      indicatorColor: AppColors.mint,
      iconTheme: WidgetStatePropertyAll(
        IconThemeData(size: 30, color: AppColors.green),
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
      backgroundColor: Colors.white,
      selectedColor: AppColors.greenDark,
      shape: const StadiumBorder(),
      side: const BorderSide(color: AppColors.border),
      labelStyle: const TextStyle(color: AppColors.text),
      secondaryLabelStyle: const TextStyle(color: Colors.white),
    ),
    cardTheme: CardThemeData(
      color: Colors.white,
      elevation: 6,
      shadowColor: AppColors.green.withValues(alpha: 0.12),
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: Colors.white,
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
        shape: const StadiumBorder(),
        foregroundColor: AppColors.greenDark,
        side: const BorderSide(color: AppColors.greenDark),
      ),
    ),
    listTileTheme: ListTileThemeData(
      iconColor: AppColors.green,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16),
    ),
    switchTheme: SwitchThemeData(
      // A plain switch: white thumb, dark green track when ON, grey when OFF.
      thumbColor: const WidgetStatePropertyAll(Colors.white),
      trackColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected)
            ? AppColors.greenDark
            : const Color(0xFFB9C4BC),
      ),
      trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
    ),
    tabBarTheme: const TabBarThemeData(
      labelColor: AppColors.green,
      unselectedLabelColor: AppColors.muted,
      indicatorColor: AppColors.green,
      dividerColor: AppColors.border,
      labelStyle: TextStyle(fontWeight: FontWeight.w700),
    ),
    floatingActionButtonTheme: const FloatingActionButtonThemeData(
      backgroundColor: AppColors.greenDark,
      foregroundColor: Colors.white,
      shape: StadiumBorder(),
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: AppColors.green,
      linearTrackColor: AppColors.mint,
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: AppColors.greenDark,
        shape: const StadiumBorder(),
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
  static const base = AppColors.green;

  /// The hue of each part: 0 Water, 1 Food, 2 Activity, 3 Meditation.
  static final hues = <double>[205, 28, HSLColor.fromColor(base).hue, 268];

  static HealthPartColors part(int index) {
    final hue = hues[index];
    Color tone(double s, double l) => HSLColor.fromAHSL(1, hue, s, l).toColor();
    return HealthPartColors(
      tone(0.80, 0.22),
      tone(0.60, 0.92),
      tone(0.70, 0.72),
    );
  }
}

/// Calendar colours built from ONE base colour. Change [base] (or [hueStep])
/// and the whole calendar follows. [hueStep] = degrees the hue turns each
/// month; set it to 0 for a single-colour calendar in the base theme.
class CalendarTheme {
  CalendarTheme._(this.card, this.text, this.daily, this.special, this.heroEnd);

  static const base = AppColors.green;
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
      tone(0.60, 0.92),
      tone(0.75, 0.18),
      tone(0.55, 0.78),
      tone(0.75, 0.30),
      tone(0.55, 0.80),
    );
  }
}
