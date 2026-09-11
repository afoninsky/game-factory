import 'package:flutter/material.dart';

abstract final class GardenTheme {
  static const Color midnight = Color(0xff0b1d2a);
  static const Color deepGlass = Color(0xff123344);
  static const Color glass = Color(0xff1a4855);
  static const Color ivory = Color(0xfffff3d6);
  static const Color mint = Color(0xff77e0b5);
  static const Color mintDark = Color(0xff1f725f);
  static const Color amber = Color(0xffffbd59);
  static const Color ash = Color(0xff657682);
  static const Color forecast = Color(0xffffe2a3);
  static const Color danger = Color(0xffff7f66);

  static ThemeData data() => ThemeData(
    brightness: Brightness.dark,
    colorScheme: const ColorScheme.dark(
      primary: mint,
      secondary: amber,
      surface: deepGlass,
      error: danger,
      onPrimary: midnight,
      onSecondary: midnight,
      onSurface: ivory,
    ),
    scaffoldBackgroundColor: midnight,
    fontFamily: 'sans-serif',
    textTheme: const TextTheme(
      headlineLarge: TextStyle(
        color: ivory,
        fontSize: 34,
        height: 1,
        fontWeight: FontWeight.w800,
        letterSpacing: -1.2,
      ),
      titleLarge: TextStyle(
        color: ivory,
        fontSize: 20,
        fontWeight: FontWeight.w700,
      ),
      bodyMedium: TextStyle(color: ivory, height: 1.35),
      labelLarge: TextStyle(fontWeight: FontWeight.w800, letterSpacing: .3),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(
        foregroundColor: ivory,
        minimumSize: const Size.square(48),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(48, 52),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
    ),
  );

  static BoxDecoration panel({double radius = 24}) => BoxDecoration(
    color: deepGlass.withValues(alpha: .96),
    borderRadius: BorderRadius.circular(radius),
    border: Border.all(color: ivory.withValues(alpha: .24), width: 1.5),
    boxShadow: const <BoxShadow>[
      BoxShadow(
        color: Color(0x55000000),
        blurRadius: 22,
        offset: Offset(0, 10),
      ),
    ],
  );
}
