import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

abstract final class JmColors {
  static const accent = Color(0xFFFF5B45);
  static const accentSoft = Color(0xFFFF8C78);
  static const gold = Color(0xFFFFC857);
  static const mint = Color(0xFF66D7B4);
  static const ink = Color(0xFF1C1C1E);
  static const muted = Color(0xFF8A8A8E);
  static const night = Color(0xFF090909);
  static const surface = Color(0xFF161616);
  static const surfaceHigh = Color(0xFF202020);
  static const paper = Color(0xFFF7F7F7);
  static const line = Color(0xFFE9E9EB);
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
  final onSurface = dark ? const Color(0xFFF5F5F5) : JmColors.ink;
  final muted = dark ? const Color(0xFFA1A1A6) : JmColors.muted;
  final outline = dark ? const Color(0xFF2C2C2E) : JmColors.line;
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
      outlineVariant: outline.withValues(alpha: 0.7),
      surfaceContainer: dark
          ? const Color(0xFF1D1D1F)
          : const Color(0xFFF5F5F6),
      surfaceContainerLow: dark
          ? const Color(0xFF181819)
          : const Color(0xFFFAFAFB),
      surfaceContainerHigh: dark
          ? const Color(0xFF28282A)
          : const Color(0xFFEFEFF1),
      surfaceContainerHighest: dark
          ? const Color(0xFF303033)
          : const Color(0xFFE8E8EB),
    ),
    scaffoldBackgroundColor: background,
    canvasColor: background,
    textTheme: baseText.copyWith(
      headlineMedium: baseText.headlineMedium?.copyWith(
        fontWeight: FontWeight.w800,
        letterSpacing: -0.7,
      ),
      titleLarge: baseText.titleLarge?.copyWith(
        fontWeight: FontWeight.w700,
        letterSpacing: -0.3,
      ),
      titleMedium: baseText.titleMedium?.copyWith(fontWeight: FontWeight.w700),
      bodyMedium: baseText.bodyMedium?.copyWith(height: 1.55),
      labelLarge: baseText.labelLarge?.copyWith(fontWeight: FontWeight.w700),
    ),
    splashFactory: NoSplash.splashFactory,
    focusColor: Colors.transparent,
    highlightColor: Colors.transparent,
    hoverColor: Colors.transparent,
    splashColor: Colors.transparent,
    dividerColor: outline,
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {
        TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
        TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
        TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
        TargetPlatform.windows: FadeForwardsPageTransitionsBuilder(),
        TargetPlatform.linux: FadeForwardsPageTransitionsBuilder(),
      },
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      centerTitle: false,
      titleTextStyle: baseText.titleLarge?.copyWith(
        color: onSurface,
        fontWeight: FontWeight.w700,
      ),
      iconTheme: IconThemeData(color: onSurface),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: ButtonStyle(
        overlayColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.pressed)) {
            return onSurface.withValues(alpha: 0.08);
          }
          return null;
        }),
        splashFactory: NoSplash.splashFactory,
      ),
    ),
    cardTheme: CardThemeData(
      elevation: 0,
      color: dark ? JmColors.surface : Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
    ),
    chipTheme: ChipThemeData(
      backgroundColor: dark ? const Color(0xFF202127) : const Color(0xFFF3F3F4),
      side: BorderSide.none,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      labelStyle: TextStyle(
        color: onSurface,
        fontSize: 12,
        fontWeight: FontWeight.w600,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: dark ? const Color(0xFF202020) : const Color(0xFFF2F2F3),
      hintStyle: TextStyle(color: muted, fontSize: 13),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(
          color: dark ? Colors.white : JmColors.ink,
          width: 1.2,
        ),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: JmColors.accent,
        foregroundColor: Colors.white,
        minimumSize: const Size(0, 48),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: onSurface,
        minimumSize: const Size(0, 50),
        side: BorderSide(color: outline),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        textStyle: const TextStyle(fontWeight: FontWeight.w600),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: dark ? Colors.white : JmColors.ink,
        textStyle: const TextStyle(fontWeight: FontWeight.w600),
      ),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: dark ? JmColors.surface : Colors.white,
      surfaceTintColor: Colors.transparent,
      modalBarrierColor: Colors.black.withValues(alpha: 0.42),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      dragHandleColor: dark ? const Color(0xFF5A5A5E) : const Color(0xFFD2D2D7),
      dragHandleSize: const Size(38, 4),
      showDragHandle: false,
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: dark ? const Color(0xFF1C1C1E) : Colors.white,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: dark ? const Color(0xFFF0EDE7) : JmColors.ink,
      contentTextStyle: TextStyle(color: dark ? JmColors.ink : Colors.white),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      insetPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: JmColors.accent,
    ),
    dividerTheme: DividerThemeData(
      color: outline.withValues(alpha: 0.8),
      thickness: 0.5,
      space: 0.5,
    ),
    scrollbarTheme: ScrollbarThemeData(
      thumbColor: WidgetStatePropertyAll(muted.withValues(alpha: 0.35)),
      radius: const Radius.circular(100),
      thickness: const WidgetStatePropertyAll(3),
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
