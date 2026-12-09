import 'package:material_ui/material_ui.dart';

import 'package:orbita/shell/orbita_colors.dart';

/// Night theme with chunky, rounded type.
ThemeData orbitaTheme({String? fontFamily}) {
  final ColorScheme scheme =
      ColorScheme.fromSeed(
        seedColor: OrbitaColors.sun,
        brightness: Brightness.dark,
      ).copyWith(
        primary: OrbitaColors.sun,
        onPrimary: OrbitaColors.ink,
        secondary: OrbitaColors.mint,
        surface: OrbitaColors.ink,
        onSurface: OrbitaColors.cream,
      );

  return ThemeData(
    colorScheme: scheme,
    fontFamily: fontFamily,
    scaffoldBackgroundColor: OrbitaColors.ink,
    splashColor: const Color(0x1FFFF8EC),
    textSelectionTheme: const TextSelectionThemeData(
      cursorColor: OrbitaColors.sun,
      selectionColor: Color(0x66FFC93C),
      selectionHandleColor: OrbitaColors.sun,
    ),
    sliderTheme: const SliderThemeData(
      activeTrackColor: OrbitaColors.sun,
      thumbColor: OrbitaColors.sun,
      inactiveTrackColor: OrbitaColors.surfaceHigh,
      trackHeight: 8,
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
        (Set<WidgetState> states) => states.contains(WidgetState.selected)
            ? OrbitaColors.ink
            : OrbitaColors.mist,
      ),
      trackColor: WidgetStateProperty.resolveWith(
        (Set<WidgetState> states) => states.contains(WidgetState.selected)
            ? OrbitaColors.sun
            : OrbitaColors.surfaceHigh,
      ),
    ),
    // Dialogs, toasts, text actions and tabs match the night cards instead of
    // the stock Material look.
    dialogTheme: DialogThemeData(
      backgroundColor: OrbitaColors.surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(26),
        side: const BorderSide(color: OrbitaColors.stroke, width: 1.5),
      ),
      titleTextStyle: TextStyle(
        fontFamily: fontFamily,
        color: OrbitaColors.cream,
        fontSize: 22,
        fontWeight: FontWeight.w900,
      ),
      contentTextStyle: TextStyle(
        fontFamily: fontFamily,
        color: OrbitaColors.mist,
        fontSize: 15,
        fontWeight: FontWeight.w600,
        height: 1.4,
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      elevation: 0,
      backgroundColor: OrbitaColors.surfaceHigh,
      insetPadding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: OrbitaColors.stroke, width: 1.5),
      ),
      contentTextStyle: TextStyle(
        fontFamily: fontFamily,
        color: OrbitaColors.cream,
        fontSize: 15,
        fontWeight: FontWeight.w800,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: OrbitaColors.sun,
        minimumSize: const Size(48, 48),
      ),
    ),
    tabBarTheme: TabBarThemeData(
      indicatorColor: OrbitaColors.sun,
      indicatorSize: TabBarIndicatorSize.label,
      labelColor: OrbitaColors.cream,
      unselectedLabelColor: OrbitaColors.mist,
      dividerColor: Colors.transparent,
      overlayColor: WidgetStateProperty.all(const Color(0x14FFF8EC)),
      labelStyle: TextStyle(
        fontFamily: fontFamily,
        fontSize: 15,
        fontWeight: FontWeight.w900,
      ),
      unselectedLabelStyle: TextStyle(
        fontFamily: fontFamily,
        fontSize: 15,
        fontWeight: FontWeight.w800,
      ),
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: OrbitaColors.sun,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: OrbitaColors.sun,
        foregroundColor: OrbitaColors.ink,
        minimumSize: const Size.fromHeight(56),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
      ),
    ),
  );
}
