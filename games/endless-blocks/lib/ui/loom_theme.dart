import 'package:flutter/material.dart';

abstract final class LoomColors {
  static const Color night = Color(0xFF071A1D);
  static const Color deepTeal = Color(0xFF0B2426);
  static const Color panel = Color(0xFF113235);
  static const Color grid = Color(0xFF315356);
  static const Color ivory = Color(0xFFF4E7C1);
  static const Color cyan = Color(0xFF63D7CF);
  static const Color amber = Color(0xFFF4B84A);
  static const Color coral = Color(0xFFE87968);
  static const Color muted = Color(0xFF9AB7B2);
}

ThemeData buildLoomTheme() {
  const scheme = ColorScheme.dark(
    primary: LoomColors.cyan,
    secondary: LoomColors.amber,
    error: LoomColors.coral,
    surface: LoomColors.panel,
    onSurface: LoomColors.ivory,
  );
  final base = ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    colorScheme: scheme,
    scaffoldBackgroundColor: LoomColors.night,
  );
  return base.copyWith(
    textTheme: base.textTheme.copyWith(
      displayLarge: const TextStyle(
        color: LoomColors.ivory,
        fontFamily: 'monospace',
        fontSize: 48,
        fontWeight: FontWeight.w700,
        height: 0.95,
        letterSpacing: -2,
      ),
      headlineMedium: const TextStyle(
        color: LoomColors.ivory,
        fontFamily: 'monospace',
        fontSize: 24,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.6,
      ),
      titleMedium: const TextStyle(
        color: LoomColors.ivory,
        fontWeight: FontWeight.w700,
      ),
      bodyLarge: const TextStyle(
        color: LoomColors.ivory,
        fontSize: 16,
        height: 1.35,
      ),
      bodyMedium: const TextStyle(
        color: LoomColors.muted,
        fontSize: 14,
        height: 1.35,
      ),
      labelLarge: const TextStyle(
        fontFamily: 'monospace',
        fontSize: 13,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.8,
      ),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(
        foregroundColor: LoomColors.ivory,
        minimumSize: const Size.square(48),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: LoomColors.cyan,
        foregroundColor: LoomColors.night,
        minimumSize: const Size(48, 52),
        textStyle: const TextStyle(
          fontFamily: 'monospace',
          fontWeight: FontWeight.w700,
          letterSpacing: 0.5,
        ),
      ),
    ),
  );
}
