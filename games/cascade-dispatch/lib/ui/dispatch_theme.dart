import 'package:flutter/material.dart';

import '../game/dispatch_rules.dart';

abstract final class DispatchTheme {
  static const apron = Color(0xffffe7bc);
  static const machinery = Color(0xff315f73);
  static const holdingRail = Color(0xffe99533);
  static const paper = Color(0xfffffaec);
  static const ink = Color(0xff243747);
  static const muted = Color(0xff5b6670);
  static const accent = Color(0xffc7443a);
  static const line = Color(0xffd8c6a7);
  static const gold = Color(0xffffc83d);
  static const sky = Color(0xffc8eef0);
  static Color parcel(Destination destination) => switch (destination) {
    Destination.a => const Color(0xffff806d),
    Destination.b => const Color(0xff42c8c7),
    Destination.c => const Color(0xffb98be8),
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
