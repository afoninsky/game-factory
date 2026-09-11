import 'package:flutter/material.dart';

abstract final class KitchenColors {
  static const Color ink = Color(0xFF392B32);
  static const Color cream = Color(0xFFFFF5DC);
  static const Color paper = Color(0xFFFFFDF4);
  static const Color enamel = Color(0xFFFFF7DE);
  static const Color tomato = Color(0xFFF05B46);
  static const Color tomatoDark = Color(0xFFA62E32);
  static const Color mint = Color(0xFF67C6B2);
  static const Color mintDark = Color(0xFF176E6A);
  static const Color tealBlue = Color(0xFF267D88);
  static const Color mustard = Color(0xFFF5BE3F);
  static const Color mustardDark = Color(0xFFB77720);
  static const Color beltRed = Color(0xFFD94032);
  static const Color beltRedDark = Color(0xFF8E241F);
  static const Color beltGold = Color(0xFFF0AD1C);
  static const Color beltGoldDark = Color(0xFFA76310);
  static const Color wood = Color(0xFFA85E3D);
  static const Color woodDark = Color(0xFF613A32);
  static const Color walnut = Color(0xFF482E2B);
  static const Color belt = Color(0xFF9EB6B5);
  static const Color beltLight = Color(0xFFD6E2DD);
  static const Color beltDark = Color(0xFF3E5B63);
  static const Color chrome = Color(0xFFE9F0EA);
  static const Color metalTeal = Color(0xFF17656B);
  static const Color metalTealLight = Color(0xFF4D9292);
  static const Color metalTealDark = Color(0xFF17454A);
  static const Color metalWear = Color(0xFF9EC0B7);
  static const Color tile = Color(0xFFF0D6A8);
  static const Color tileLight = Color(0xFFF8E8C6);
  static const Color grout = Color(0x55FFFFFF);
  static const Color muted = Color(0xFF765E61);
}

ThemeData buildOneFlipAheadTheme() {
  const scheme = ColorScheme.light(
    primary: KitchenColors.tomatoDark,
    onPrimary: Colors.white,
    secondary: KitchenColors.mintDark,
    onSecondary: Colors.white,
    error: KitchenColors.tomatoDark,
    surface: KitchenColors.paper,
    onSurface: KitchenColors.ink,
  );
  final base = ThemeData(
    useMaterial3: true,
    brightness: Brightness.light,
    colorScheme: scheme,
    scaffoldBackgroundColor: KitchenColors.cream,
  );
  return base.copyWith(
    textTheme: base.textTheme.copyWith(
      headlineMedium: const TextStyle(
        color: KitchenColors.ink,
        fontWeight: FontWeight.w800,
        fontSize: 25,
        letterSpacing: -.35,
      ),
      titleMedium: const TextStyle(
        color: KitchenColors.ink,
        fontWeight: FontWeight.w800,
      ),
      bodyLarge: const TextStyle(
        color: KitchenColors.ink,
        fontSize: 16,
        height: 1.3,
      ),
      bodyMedium: const TextStyle(
        color: KitchenColors.muted,
        fontSize: 14,
        height: 1.3,
      ),
      labelLarge: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(56, 60),
        backgroundColor: KitchenColors.tomatoDark,
        foregroundColor: Colors.white,
        textStyle: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(56, 60),
        textStyle: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
        foregroundColor: KitchenColors.woodDark,
        side: const BorderSide(color: KitchenColors.wood, width: 2),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      ),
    ),
  );
}
