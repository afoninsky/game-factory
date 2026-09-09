import 'dart:math' as math;
import 'dart:ui';

/// Shared geometry for the painted airport and its semantic touch targets.
class DispatchSceneLayout {
  DispatchSceneLayout(this.size, {this.largeText = false}) {
    final side = math.min(size.width - 48, size.height - 370 - headerExtra);
    yard = Rect.fromLTWH(
      (size.width - side) / 2,
      206 + headerExtra,
      side,
      side,
    );
  }
  final Size size;
  final bool largeText;
  double get headerExtra => largeText ? 140 : 0;
  double get loadingY => 183 + headerExtra;
  late final Rect yard;
  Rect get belt => yard.inflate(13);
  double get bayY => size.height - 111;
  Offset pocket(int index) => Offset(size.width / 2 + (index - 1) * 62, bayY);
  Offset gate(int index) =>
      Offset(size.width * (index + .5) / 3, 159 + headerExtra);
  Offset get junction => Offset(belt.right, bayY);
  Rect get manifest => Rect.fromLTWH(18, 51, size.width - 36, 68 + headerExtra);
}
