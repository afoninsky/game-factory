import 'package:flutter/material.dart';

import '../game/dispatch_rules.dart';

abstract final class DispatchTheme {
  static const apron = Color(0xfff3e9d8);
  static const machinery = Color(0xff45667c);
  static const holdingRail = Color(0xffb77b30);
  static const paper = Color(0xfffff7ec);
  static const ink = Color(0xff203b50);
  static const muted = Color(0xff526574);
  static const accent = Color(0xffb83f34);
  static const line = Color(0xffcfdae0);
  static const gold = Color(0xffffc857);
  static Color parcel(Destination destination) => switch (destination) {
    Destination.a => const Color(0xffff927c),
    Destination.b => const Color(0xff63cfcc),
    Destination.c => const Color(0xffc1a1f1),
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
