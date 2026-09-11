import 'package:flutter/material.dart';

abstract final class GardenTheme {
  static const Color forest = Color(0xff174a2a);
  static const Color forestDark = Color(0xff0c2f1b);
  static const Color leaf = Color(0xff3f8f3d);
  static const Color leafLight = Color(0xff8bcf43);
  static const Color grass = Color(0xff6faf3b);
  static const Color soil = Color(0xff704225);
  static const Color soilLight = Color(0xff9a6237);
  static const Color soilDark = Color(0xff442718);
  static const Color cream = Color(0xfffff5d8);
  static const Color parchment = Color(0xffffe9ad);
  static const Color wood = Color(0xff9a5a2a);
  static const Color woodDark = Color(0xff5b321c);
  static const Color ink = Color(0xff20351e);
  static const Color flowerPink = Color(0xffff6f91);
  static const Color flowerCoral = Color(0xffff7657);
  static const Color flowerPurple = Color(0xff9b70e5);
  static const Color flowerBlue = Color(0xff50a8df);
  static const Color flowerYellow = Color(0xffffc83d);
  static const Color ash = Color(0xff554d49);
  static const Color ashLight = Color(0xff8f8178);
  static const Color forecast = Color(0xffffd85a);
  static const Color danger = Color(0xffbe3c45);

  // Compatibility aliases retained for rule-adjacent presentation tests.
  static const Color midnight = forestDark;
  static const Color deepGlass = forest;
  static const Color glass = leaf;
  static const Color ivory = cream;
  static const Color mint = leafLight;
  static const Color mintDark = leaf;
  static const Color amber = flowerYellow;

  static ThemeData data() => ThemeData(
    brightness: Brightness.light,
    colorScheme: const ColorScheme.light(
      primary: forest,
      secondary: flowerYellow,
      surface: cream,
      error: danger,
      onPrimary: cream,
      onSecondary: ink,
      onSurface: ink,
    ),
    scaffoldBackgroundColor: grass,
    fontFamily: 'sans-serif',
    textTheme: const TextTheme(
      headlineLarge: TextStyle(
        color: forestDark,
        fontSize: 34,
        height: 1,
        fontWeight: FontWeight.w900,
        letterSpacing: -1.2,
      ),
      titleLarge: TextStyle(
        color: forestDark,
        fontSize: 20,
        fontWeight: FontWeight.w900,
      ),
      bodyMedium: TextStyle(color: ink, height: 1.35),
      labelLarge: TextStyle(fontWeight: FontWeight.w900, letterSpacing: .3),
    ),
    dialogTheme: const DialogThemeData(backgroundColor: Colors.transparent),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(
        foregroundColor: forestDark,
        backgroundColor: cream.withValues(alpha: .86),
        minimumSize: const Size.square(48),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: forest,
        foregroundColor: cream,
        minimumSize: const Size(48, 54),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      ),
    ),
  );

  static BoxDecoration paper({double radius = 22}) => BoxDecoration(
    color: cream.withValues(alpha: .96),
    borderRadius: BorderRadius.circular(radius),
    border: Border.all(color: woodDark.withValues(alpha: .62), width: 2),
    boxShadow: const <BoxShadow>[
      BoxShadow(color: Color(0x52072b16), blurRadius: 18, offset: Offset(0, 8)),
    ],
  );

  static BoxDecoration woodSign({double radius = 22}) => BoxDecoration(
    gradient: const LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: <Color>[parchment, Color(0xffffd77e)],
    ),
    borderRadius: BorderRadius.circular(radius),
    border: Border.all(color: woodDark.withValues(alpha: .76), width: 2.5),
    boxShadow: const <BoxShadow>[
      BoxShadow(color: Color(0x5c163b1d), blurRadius: 18, offset: Offset(0, 8)),
      BoxShadow(color: Color(0x55ffffff), blurRadius: 2, offset: Offset(0, -1)),
    ],
  );

  static BoxDecoration panel({double radius = 24}) => paper(radius: radius);
}
