import 'package:flutter/material.dart';

import '../game/dispatch_rules.dart';

abstract final class DispatchTheme {
  static const paper = Color(0xfff8f3e8);
  static const ink = Color(0xff294b43);
  static const muted = Color(0xff56675c);
  static const accent = Color(0xffa84424);
  static const line = Color(0xffddd4bf);
  static const gold = Color(0xffefbe60);
  static Color parcel(Destination destination) => switch (destination) {
    Destination.a => const Color(0xffed9471),
    Destination.b => const Color(0xff8cb9a4),
    Destination.c => const Color(0xffb5a4cc),
  };
  static BoxDecoration panel({Color? color, double radius = 24}) =>
      BoxDecoration(
        color: color ?? const Color(0xfffffcf5),
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: line.withValues(alpha: .8)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x100e3826),
            offset: Offset(0, 4),
            blurRadius: 12,
          ),
        ],
      );
}
