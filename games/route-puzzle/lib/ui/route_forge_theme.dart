import 'package:flutter/material.dart';

abstract final class ForgeColors {
  static const Color night = Color(0xFF081318);
  static const Color board = Color(0xFF10242B);
  static const Color panel = Color(0xFF142E35);
  static const Color cell = Color(0xFF183740);
  static const Color passage = Color(0xFF31515A);
  static const Color ivory = Color(0xFFF1E8CE);
  static const Color cyan = Color(0xFF4FE0D2);
  static const Color amber = Color(0xFFF4B94F);
  static const Color vermilion = Color(0xFFF16F5C);
  static const Color muted = Color(0xFF9CB6B8);
}

ThemeData buildForgeTheme() {
  const scheme = ColorScheme.dark(
    primary: ForgeColors.cyan,
    secondary: ForgeColors.amber,
    error: ForgeColors.vermilion,
    surface: ForgeColors.panel,
    onSurface: ForgeColors.ivory,
  );
  final base = ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    colorScheme: scheme,
    scaffoldBackgroundColor: ForgeColors.night,
  );
  return base.copyWith(
    textTheme: base.textTheme.copyWith(
      displaySmall: const TextStyle(
        color: ForgeColors.ivory,
        fontFamily: 'monospace',
        fontSize: 38,
        fontWeight: FontWeight.w700,
        height: 0.96,
        letterSpacing: -1.8,
      ),
      headlineMedium: const TextStyle(
        color: ForgeColors.ivory,
        fontFamily: 'monospace',
        fontSize: 24,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.6,
      ),
      titleMedium: const TextStyle(
        color: ForgeColors.ivory,
        fontWeight: FontWeight.w700,
      ),
      bodyLarge: const TextStyle(
        color: ForgeColors.ivory,
        fontSize: 16,
        height: 1.35,
      ),
      bodyMedium: const TextStyle(
        color: ForgeColors.muted,
        fontSize: 14,
        height: 1.35,
      ),
      labelLarge: const TextStyle(
        fontFamily: 'monospace',
        fontSize: 13,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.6,
      ),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(
        foregroundColor: ForgeColors.ivory,
        minimumSize: const Size.square(48),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: ForgeColors.cyan,
        foregroundColor: ForgeColors.night,
        minimumSize: const Size(48, 52),
        textStyle: const TextStyle(
          fontFamily: 'monospace',
          fontWeight: FontWeight.w700,
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: ForgeColors.ivory,
        minimumSize: const Size(48, 48),
        side: const BorderSide(color: ForgeColors.passage),
      ),
    ),
  );
}
