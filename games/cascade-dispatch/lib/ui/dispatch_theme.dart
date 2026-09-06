import 'package:flutter/material.dart';

import '../game/dispatch_rules.dart';

abstract final class DispatchTheme {
  static const paper = Color(0xfff6f1e7);
  static const ink = Color(0xff253d3b);
  static const muted = Color(0xff60716a);
  static const line = Color(0xffd9d9ca);
  static const accent = Color(0xffde633d);
  static Color parcel(Destination d) => switch (d) {
    Destination.a => const Color(0xffffb38a),
    Destination.b => const Color(0xff91cbc1),
    Destination.c => const Color(0xffc6b9e6),
  };
  static String symbol(Destination d) => switch (d) {
    Destination.a => '●',
    Destination.b => '◆',
    Destination.c => '✦',
  };
}
