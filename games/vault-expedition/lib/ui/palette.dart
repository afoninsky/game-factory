import 'package:flutter/material.dart';

abstract final class Ink {
  static const background = Color(0xFF0C141A);
  static const panel = Color(0xFF142229);
  static const raised = Color(0xFF1E3138);
  static const edge = Color(0xFF36505A);
  static const brass = Color(0xFFDFBC78);
  static const paper = Color(0xFFF1E9D7);
  static const muted = Color(0xFFA3B8B8);
  static const teal = Color(0xFF7EDCC5);
  static const coral = Color(0xFFFF9585);
  static const violet = Color(0xFFB9A4E8);

  static ThemeData get theme => ThemeData(
    brightness: Brightness.dark,
    scaffoldBackgroundColor: background,
    fontFamily: 'Lato',
    colorScheme: const ColorScheme.dark(
      primary: brass,
      secondary: teal,
      surface: panel,
      onPrimary: background,
      onSurface: paper,
      error: coral,
    ),
    textTheme: const TextTheme(
      bodyMedium: TextStyle(fontSize: 14, height: 1.4, color: paper),
      bodySmall: TextStyle(fontSize: 12, height: 1.35, color: muted),
      titleMedium: TextStyle(fontWeight: FontWeight.bold, fontSize: 17),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(48, 50),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        textStyle: const TextStyle(
          fontFamily: 'Lato',
          fontWeight: FontWeight.bold,
          fontSize: 15,
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: paper,
        minimumSize: const Size(48, 48),
        side: const BorderSide(color: edge),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(
        foregroundColor: brass,
        minimumSize: const Size(48, 48),
      ),
    ),
    dialogTheme: const DialogThemeData(backgroundColor: panel),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: panel,
      showDragHandle: true,
    ),
    dividerColor: edge,
  );
}

class Eyebrow extends StatelessWidget {
  const Eyebrow(this.text, {super.key, this.color = Ink.brass});
  final String text;
  final Color color;
  @override
  Widget build(BuildContext context) => Text(
    text.toUpperCase(),
    style: TextStyle(
      fontSize: 10,
      letterSpacing: 2.1,
      fontWeight: FontWeight.bold,
      color: color,
    ),
  );
}
