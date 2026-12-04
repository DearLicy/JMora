import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

abstract final class JmColors {
  static const accent = Color(0xFFE05252);
  static const accentSoft = Color(0xFFFF8585);
  static const gold = Color(0xFFE2A63B);
  static const mint = Color(0xFF3EB98B);
  static const ink = Color(0xFF121214);
  static const muted = Color(0xFF77777E);
  static const night = Color(0xFF08080A);
  static const nightSurface = Color(0xFF131315);
  static const nightSurfaceLow = Color(0xFF0D0D0F);
  static const nightSurfaceHigh = Color(0xFF242428);
  static const paper = Color(0xFFF3F3F1);
  static const paperSurface = Color(0xFFFFFFFF);
  static const paperSurfaceLow = Color(0xFFF8F8F6);
  static const paperSurfaceHigh = Color(0xFFE8E8E5);
  static const line = Color(0xFFE5E5E1);

  static const surface = nightSurface;
  static const surfaceHigh = nightSurfaceHigh;
}

ThemeData buildJmTheme(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final onSurface = dark ? const Color(0xFFF6F6F3) : JmColors.ink;
  final muted = dark ? const Color(0xFFA0A0A7) : JmColors.muted;
  final outline = dark ? const Color(0xFF2B2B30) : JmColors.line;
  final background = dark ? JmColors.night : JmColors.paper;
  final surface = dark ? JmColors.nightSurface : JmColors.paperSurface;
  final surfaceLow = dark ? JmColors.nightSurfaceLow : JmColors.paperSurfaceLow;
  final surfaceContainer = dark
      ? const Color(0xFF1C1C20)
      : const Color(0xFFECECE9);
  final surfaceHigh = dark
      ? JmColors.nightSurfaceHigh
      : JmColors.paperSurfaceHigh;
  final surfaceHighest = dark
      ? const Color(0xFF303036)
      : const Color(0xFFE0E0DC);
  final scheme = ColorScheme.fromSeed(
    seedColor: JmColors.accent,
    brightness: brightness,
    primary: onSurface,
    secondary: JmColors.accent,
    tertiary: JmColors.gold,
    surface: surface,
  );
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
      surface: surface,
      onSurface: onSurface,
      primary: onSurface,
      onPrimary: background,
      secondary: JmColors.accent,
      onSecondary: Colors.white,
      outline: outline,
      outlineVariant: outline.withValues(alpha: 0.72),
      surfaceContainerLowest: background,
      surfaceContainerLow: surfaceLow,
      surfaceContainer: surfaceContainer,
      surfaceContainerHigh: surfaceHigh,
      surfaceContainerHighest: surfaceHighest,
    ),
    scaffoldBackgroundColor: background,
    canvasColor: background,
    textTheme: baseText.copyWith(
      displaySmall: baseText.displaySmall?.copyWith(
        fontWeight: FontWeight.w800,
        letterSpacing: -1.1,
      ),
      headlineLarge: baseText.headlineLarge?.copyWith(
        fontWeight: FontWeight.w800,
        letterSpacing: -0.9,
      ),
      headlineMedium: baseText.headlineMedium?.copyWith(
        fontWeight: FontWeight.w800,
        letterSpacing: -0.7,
      ),
      headlineSmall: baseText.headlineSmall?.copyWith(
        fontWeight: FontWeight.w800,
        letterSpacing: -0.6,
      ),
      titleLarge: baseText.titleLarge?.copyWith(
        fontWeight: FontWeight.w800,
        letterSpacing: -0.4,
      ),
      titleMedium: baseText.titleMedium?.copyWith(
        fontWeight: FontWeight.w700,
        letterSpacing: -0.15,
      ),
      bodyLarge: baseText.bodyLarge?.copyWith(height: 1.55),
      bodyMedium: baseText.bodyMedium?.copyWith(height: 1.55),
      labelLarge: baseText.labelLarge?.copyWith(fontWeight: FontWeight.w700),
      labelMedium: baseText.labelMedium?.copyWith(fontWeight: FontWeight.w600),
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
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: baseText.titleLarge?.copyWith(
        color: onSurface,
        fontWeight: FontWeight.w800,
      ),
      iconTheme: IconThemeData(color: onSurface),
    ),
    iconTheme: IconThemeData(color: onSurface),
    iconButtonTheme: IconButtonThemeData(
      style: ButtonStyle(
        overlayColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.pressed)) {
            return onSurface.withValues(alpha: 0.07);
          }
          return null;
        }),
        splashFactory: NoSplash.splashFactory,
      ),
    ),
    cardTheme: CardThemeData(
      elevation: 0,
      color: surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
    ),
    chipTheme: ChipThemeData(
      backgroundColor: surfaceContainer,
      selectedColor: onSurface,
      secondarySelectedColor: onSurface,
      disabledColor: surfaceContainer.withValues(alpha: 0.55),
      side: BorderSide.none,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      labelStyle: TextStyle(
        color: onSurface,
        fontSize: 12,
        fontWeight: FontWeight.w600,
      ),
      secondaryLabelStyle: TextStyle(
        color: background,
        fontSize: 12,
        fontWeight: FontWeight.w700,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: surfaceContainer,
      hintStyle: TextStyle(color: muted, fontSize: 13),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
      prefixIconColor: muted,
      suffixIconColor: muted,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(
          color: onSurface.withValues(alpha: 0.9),
          width: 1.2,
        ),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: onSurface,
        foregroundColor: background,
        minimumSize: const Size(0, 52),
        padding: const EdgeInsets.symmetric(horizontal: 20),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        textStyle: const TextStyle(
          fontFamily: 'GuomuLatin',
          fontFamilyFallback: ['GuomuCJK'],
          fontWeight: FontWeight.w700,
          fontSize: 14,
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: onSurface,
        minimumSize: const Size(0, 52),
        padding: const EdgeInsets.symmetric(horizontal: 20),
        side: BorderSide(color: outline),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        textStyle: const TextStyle(
          fontFamily: 'GuomuLatin',
          fontFamilyFallback: ['GuomuCJK'],
          fontWeight: FontWeight.w600,
        ),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: onSurface,
        textStyle: const TextStyle(
          fontFamily: 'GuomuLatin',
          fontFamilyFallback: ['GuomuCJK'],
          fontWeight: FontWeight.w600,
        ),
      ),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) return Colors.white;
        return dark ? const Color(0xFFB0B0B6) : const Color(0xFFF7F7F5);
      }),
      trackColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) return JmColors.accent;
        return surfaceHighest;
      }),
      trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
    ),
    sliderTheme: SliderThemeData(
      activeTrackColor: JmColors.accent,
      inactiveTrackColor: surfaceHighest,
      thumbColor: JmColors.accent,
      overlayColor: JmColors.accent.withValues(alpha: 0.12),
      trackHeight: 4,
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: JmColors.accent,
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: surface,
      modalBackgroundColor: surface,
      surfaceTintColor: Colors.transparent,
      modalBarrierColor: Colors.black.withValues(alpha: 0.48),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
      ),
      dragHandleColor: dark ? const Color(0xFF5B5B62) : const Color(0xFFCECEC8),
      dragHandleSize: const Size(40, 4),
      showDragHandle: false,
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: dark ? const Color(0xFFF2F2EE) : JmColors.ink,
      contentTextStyle: TextStyle(
        color: dark ? JmColors.ink : Colors.white,
        fontWeight: FontWeight.w500,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      insetPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
    ),
    dividerTheme: DividerThemeData(color: outline, thickness: 0.6, space: 0.6),
    scrollbarTheme: ScrollbarThemeData(
      thumbColor: WidgetStatePropertyAll(muted.withValues(alpha: 0.32)),
      radius: const Radius.circular(100),
      thickness: const WidgetStatePropertyAll(3),
    ),
  );
}

extension JmThemeContext on BuildContext {
  Color get jmSurface => Theme.of(this).colorScheme.surface;
  Color get jmSurfaceLow => Theme.of(this).colorScheme.surfaceContainerLow;
  Color get jmSurfaceMuted => Theme.of(this).colorScheme.surfaceContainer;
  Color get jmSurfaceHigh => Theme.of(this).colorScheme.surfaceContainerHigh;
  Color get jmOnSurface => Theme.of(this).colorScheme.onSurface;
  Color get jmMuted =>
      Theme.of(this).colorScheme.onSurface.withValues(alpha: 0.5);
  Color get jmSubtle =>
      Theme.of(this).colorScheme.onSurface.withValues(alpha: 0.32);
  Color get jmLine => Theme.of(this).colorScheme.outlineVariant;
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
