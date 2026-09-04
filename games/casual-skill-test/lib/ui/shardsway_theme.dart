import 'package:flutter/material.dart';

abstract final class ShardswayColors {
  static const Color ink = Color(0xFF090D1C);
  static const Color deepBlue = Color(0xFF101A35);
  static const Color panel = Color(0xE61A2342);
  static const Color ivory = Color(0xFFFFF4D8);
  static const Color mint = Color(0xFF79F2C7);
  static const Color coral = Color(0xFFFF766E);
  static const Color violet = Color(0xFFB989FF);
  static const Color lavender = Color(0xFFD9CAFF);
  static const Color quiet = Color(0xFF9AA9CE);
  static const Color danger = Color(0xFFFF5263);
}

ThemeData buildShardswayTheme() {
  const scheme = ColorScheme.dark(
    primary: ShardswayColors.mint,
    onPrimary: ShardswayColors.ink,
    secondary: ShardswayColors.coral,
    onSecondary: ShardswayColors.ink,
    error: ShardswayColors.danger,
    surface: ShardswayColors.deepBlue,
    onSurface: ShardswayColors.ivory,
  );
  final base = ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    colorScheme: scheme,
    scaffoldBackgroundColor: ShardswayColors.ink,
  );
  return base.copyWith(
    textTheme: base.textTheme.copyWith(
      displaySmall: const TextStyle(
        color: ShardswayColors.ivory,
        fontSize: 44,
        height: .98,
        letterSpacing: -2.1,
        fontWeight: FontWeight.w900,
      ),
      headlineMedium: const TextStyle(
        color: ShardswayColors.ivory,
        fontWeight: FontWeight.w900,
        letterSpacing: -.9,
      ),
      titleLarge: const TextStyle(
        color: ShardswayColors.ivory,
        fontWeight: FontWeight.w800,
      ),
      bodyLarge: const TextStyle(
        color: ShardswayColors.lavender,
        fontSize: 16,
        height: 1.35,
      ),
      bodyMedium: const TextStyle(
        color: ShardswayColors.quiet,
        fontSize: 14,
        height: 1.35,
      ),
      labelLarge: const TextStyle(fontWeight: FontWeight.w900),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(52, 54),
        backgroundColor: ShardswayColors.mint,
        foregroundColor: ShardswayColors.ink,
        textStyle: const TextStyle(
          fontSize: 16,
          letterSpacing: .4,
          fontWeight: FontWeight.w900,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(52, 52),
        foregroundColor: ShardswayColors.ivory,
        side: const BorderSide(color: Color(0x6679F2C7), width: 1.5),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      ),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(
        minimumSize: const Size(48, 48),
        foregroundColor: ShardswayColors.ivory,
      ),
    ),
  );
}
