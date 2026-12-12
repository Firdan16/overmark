// Until Overmark 1.0 adopts material_ui (lib/src/flutter_material.dart).
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import 'still_colors.dart';

ThemeData buildStillTheme(Brightness brightness) {
  final bool dark = brightness == Brightness.dark;
  final ColorScheme scheme = ColorScheme(
    brightness: brightness,
    primary: StillColors.accent,
    onPrimary: Colors.white,
    secondary: dark ? const Color(0xFF9AA3B2) : const Color(0xFF5C6570),
    onSecondary: dark ? StillColors.ink : Colors.white,
    error: const Color(0xFFC23B3B),
    onError: Colors.white,
    surface: dark ? const Color(0xFF0C0D10) : StillColors.paper,
    onSurface: dark ? const Color(0xFFECECE8) : StillColors.ink,
  );

  // Platform system font (SF / Roboto / Segoe) — optical sizing, no custom face.
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: scheme.surface,
    textTheme: TextTheme(
      displayLarge: TextStyle(
        fontSize: 76,
        fontWeight: FontWeight.w600,
        letterSpacing: -3.2,
        height: 0.92,
        color: scheme.onSurface,
        fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
      ),
      titleLarge: TextStyle(
        fontSize: 22,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.55,
        height: 1.1,
        color: scheme.onSurface,
      ),
      titleMedium: TextStyle(
        fontSize: 15,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.2,
        color: scheme.onSurface,
      ),
      bodyMedium: TextStyle(
        fontSize: 15,
        height: 1.4,
        fontWeight: FontWeight.w400,
        letterSpacing: -0.1,
        color: scheme.onSurface.withAlpha(175),
      ),
      labelLarge: TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.15,
        color: scheme.onSurface,
      ),
      labelSmall: TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.35,
        color: scheme.onSurface.withAlpha(125),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      height: 68,
      backgroundColor: Colors.transparent,
      elevation: 0,
      indicatorColor: Colors.transparent,
      labelTextStyle: WidgetStateProperty.resolveWith(
        (Set<WidgetState> states) => TextStyle(
          fontSize: 11,
          letterSpacing: -0.1,
          fontWeight: states.contains(WidgetState.selected)
              ? FontWeight.w700
              : FontWeight.w500,
          color: states.contains(WidgetState.selected)
              ? scheme.onSurface
              : scheme.onSurface.withAlpha(120),
        ),
      ),
      iconTheme: WidgetStateProperty.resolveWith(
        (Set<WidgetState> states) => IconThemeData(
          size: 22,
          color: states.contains(WidgetState.selected)
              ? scheme.onSurface
              : scheme.onSurface.withAlpha(120),
        ),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: scheme.onSurface,
      contentTextStyle: TextStyle(
        color: scheme.surface,
        fontWeight: FontWeight.w500,
        letterSpacing: -0.1,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
  );
}
