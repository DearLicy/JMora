import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

abstract final class JmColors {
  static const accent = Color(0xFFFF5B45);
  static const accentSoft = Color(0xFFFF8C78);
  static const gold = Color(0xFFFFC857);
  static const mint = Color(0xFF66D7B4);
  static const ink = Color(0xFF171719);
  static const muted = Color(0xFF8D8D93);
  static const night = Color(0xFF09090B);
  static const surface = Color(0xFF141417);
  static const surfaceHigh = Color(0xFF202024);
  static const paper = Color(0xFFF7F7F8);
  static const line = Color(0xFFE7E7EA);
}

ThemeData buildJmTheme(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final scheme = ColorScheme.fromSeed(
    seedColor: JmColors.accent,
    brightness: brightness,
    primary: JmColors.accent,
    secondary: dark ? const Color(0xFFF2F2F2) : JmColors.ink,
    surface: dark ? JmColors.surface : Colors.white,
  );
  final background = dark ? JmColors.night : JmColors.paper;
  final onSurface = dark ? const Color(0xFFF7F7F8) : JmColors.ink;
  final muted = dark ? const Color(0xFFA6A6AC) : JmColors.muted;
  final outline = dark ? const Color(0xFF2C2C31) : JmColors.line;
  final baseText = ThemeData(brightness: brightness).textTheme.apply(
    fontFamily: 'GuomuLatin',
    fontFamilyFallback: const ['GuomuCJK'],
    bodyColor: onSurface,
    displayColor: onSurface,
  );

  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    fontFamily: 'GuomuLatin',
    fontFamilyFallback: const ['GuomuCJK'],
    colorScheme: scheme.copyWith(
      surface: dark ? JmColors.surface : Colors.white,
      onSurface: onSurface,
      outline: outline,
      outlineVariant: outline.withValues(alpha: 0.72),
      surfaceContainer: dark ? JmColors.surfaceHigh : const Color(0xFFF3F3F5),
      surfaceContainerLow: dark
          ? const Color(0xFF111114)
          : const Color(0xFFFAFAFB),
      surfaceContainerHigh: dark
          ? const Color(0xFF27272C)
          : const Color(0xFFEDEDF0),
      surfaceContainerHighest: dark
          ? const Color(0xFF303036)
          : const Color(0xFFE5E5E9),
    ),
    scaffoldBackgroundColor: background,
    canvasColor: background,
    textTheme: baseText.copyWith(
      headlineLarge: baseText.headlineLarge?.copyWith(
        fontSize: 34,
        fontWeight: FontWeight.w800,
        letterSpacing: -1.0,
      ),
      headlineMedium: baseText.headlineMedium?.copyWith(
        fontSize: 28,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.6,
      ),
      titleLarge: baseText.titleLarge?.copyWith(
        fontSize: 21,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.3,
      ),
      titleMedium: baseText.titleMedium?.copyWith(
        fontSize: 16,
        fontWeight: FontWeight.w700,
      ),
      bodyMedium: baseText.bodyMedium?.copyWith(fontSize: 14, height: 1.45),
      labelLarge: baseText.labelLarge?.copyWith(
        fontSize: 14,
        fontWeight: FontWeight.w700,
      ),
    ),
    splashFactory: NoSplash.splashFactory,
    highlightColor: Colors.transparent,
    hoverColor: Colors.transparent,
    dividerColor: outline,
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {
        TargetPlatform.android: CupertinoPageTransitionsBuilder(),
        TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
        TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
        TargetPlatform.windows: FadeUpwardsPageTransitionsBuilder(),
        TargetPlatform.linux: FadeUpwardsPageTransitionsBuilder(),
      },
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      centerTitle: false,
      titleTextStyle: baseText.titleLarge?.copyWith(
        color: onSurface,
        fontWeight: FontWeight.w800,
      ),
      iconTheme: IconThemeData(color: onSurface),
    ),
    cardTheme: CardThemeData(
      elevation: 0,
      color: dark ? JmColors.surface : Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      margin: EdgeInsets.zero,
    ),
    chipTheme: ChipThemeData(
      backgroundColor: dark ? JmColors.surfaceHigh : const Color(0xFFF0F0F2),
      side: BorderSide.none,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
      labelStyle: TextStyle(color: muted, fontWeight: FontWeight.w600),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: dark ? JmColors.surfaceHigh : Colors.white,
      hintStyle: TextStyle(color: muted.withValues(alpha: 0.86)),
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 15),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: const BorderSide(color: JmColors.accent, width: 1.3),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: JmColors.accent,
        foregroundColor: Colors.white,
        minimumSize: const Size(0, 50),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        textStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: onSurface,
        minimumSize: const Size(0, 46),
        side: BorderSide(color: outline),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
        textStyle: const TextStyle(fontWeight: FontWeight.w700),
      ),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: dark ? JmColors.surface : Colors.white,
      surfaceTintColor: Colors.transparent,
      modalBarrierColor: Colors.black.withValues(alpha: 0.62),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
      ),
      showDragHandle: true,
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: dark ? const Color(0xFF2C2C31) : JmColors.ink,
      contentTextStyle: const TextStyle(color: Colors.white),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
  );
}

class JmScrollBehavior extends MaterialScrollBehavior {
  const JmScrollBehavior();

  @override
  ScrollPhysics getScrollPhysics(BuildContext context) {
    return const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics());
  }
}

class JmThemeController extends ChangeNotifier {
  JmThemeController(this._prefs) : _mode = _decode(_prefs);

  final SharedPreferences _prefs;
  ThemeMode _mode;

  ThemeMode get mode => _mode;
  bool get isDark {
    if (_mode == ThemeMode.dark) return true;
    if (_mode == ThemeMode.light) return false;
    return WidgetsBinding.instance.platformDispatcher.platformBrightness ==
        Brightness.dark;
  }

  Future<void> toggle() async {
    await setMode(isDark ? ThemeMode.light : ThemeMode.dark);
  }

  Future<void> setMode(ThemeMode mode) async {
    _mode = mode;
    await _prefs.setString('jm_theme_mode', _encode(mode));
    await _prefs.setBool('jm_dark', mode == ThemeMode.dark);
    notifyListeners();
  }

  static ThemeMode _decode(SharedPreferences prefs) {
    final stored = prefs.getString('jm_theme_mode');
    if (stored == 'system') return ThemeMode.system;
    if (stored == 'light') return ThemeMode.light;
    if (stored == 'dark') return ThemeMode.dark;
    return (prefs.getBool('jm_dark') ?? true)
        ? ThemeMode.dark
        : ThemeMode.light;
  }

  static String _encode(ThemeMode mode) => switch (mode) {
    ThemeMode.system => 'system',
    ThemeMode.light => 'light',
    ThemeMode.dark => 'dark',
  };
}
