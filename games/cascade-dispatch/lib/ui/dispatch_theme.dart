import 'package:flutter/material.dart';

import '../game/dispatch_rules.dart';

abstract final class DispatchTheme {
  static const apron = Color(0xffffedcf);
  static const machinery = Color(0xff347887);
  static const holdingRail = Color(0xffe99533);
  static const paper = Color(0xfffff9e9);
  static const ink = Color(0xff243747);
  static const muted = Color(0xff5b6670);
  static const accent = Color(0xffc7443a);
  static const line = Color(0xffd8c6a7);
  static const gold = Color(0xffffce55);
  static const sky = Color(0xffc9edf0);
  static Color parcel(Destination destination) => switch (destination) {
    Destination.a => const Color(0xffff8f79),
    Destination.b => const Color(0xff5bd0c7),
    Destination.c => const Color(0xffc3a0ef),
  };
  static BoxDecoration panel({Color? color, double radius = 24}) =>
      BoxDecoration(
        color: color ?? paper,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: ink.withValues(alpha: .18), width: 2),
        boxShadow: const [
          BoxShadow(color: Color(0x24243747), offset: Offset(0, 5)),
        ],
      );
}
