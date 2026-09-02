import 'package:flutter/material.dart';

abstract final class PulseColors {
  static const Color ink = Color(0xFF07111F);
  static const Color deep = Color(0xFF0C1B2D);
  static const Color panel = Color(0xFF11263B);
  static const Color rail = Color(0xFF29445A);
  static const Color mist = Color(0xFF9DB2C2);
  static const Color paper = Color(0xFFF4F0E6);
  static const Color electric = Color(0xFF55E6D7);
  static const Color amber = Color(0xFFFFC857);
  static const Color coral = Color(0xFFFF6B6B);
  static const Color violet = Color(0xFF9D8CFF);
}

ThemeData buildOneFlipAheadTheme() {
  const scheme = ColorScheme.dark(
    primary: PulseColors.electric,
    secondary: PulseColors.amber,
    error: PulseColors.coral,
    surface: PulseColors.panel,
    onSurface: PulseColors.paper,
  );
  final base = ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    colorScheme: scheme,
    scaffoldBackgroundColor: PulseColors.ink,
  );
  return base.copyWith(
    textTheme: base.textTheme.copyWith(
      headlineMedium: const TextStyle(
        color: PulseColors.paper,
        fontFamily: 'monospace',
        fontWeight: FontWeight.w800,
        fontSize: 24,
        letterSpacing: -1,
      ),
      titleMedium: const TextStyle(
        color: PulseColors.paper,
        fontWeight: FontWeight.w700,
      ),
      bodyLarge: const TextStyle(
        color: PulseColors.paper,
        fontSize: 16,
        height: 1.32,
      ),
      bodyMedium: const TextStyle(
        color: PulseColors.mist,
        fontSize: 14,
        height: 1.32,
      ),
      labelLarge: const TextStyle(
        fontFamily: 'monospace',
        fontWeight: FontWeight.w800,
        letterSpacing: .4,
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(52, 52),
        backgroundColor: PulseColors.electric,
        foregroundColor: PulseColors.ink,
        textStyle: const TextStyle(
          fontFamily: 'monospace',
          fontWeight: FontWeight.w800,
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(52, 48),
        foregroundColor: PulseColors.paper,
        side: const BorderSide(color: PulseColors.rail),
      ),
    ),
  );
}
