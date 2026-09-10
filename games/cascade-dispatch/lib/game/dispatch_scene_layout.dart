import 'dart:ui';

/// Shared geometry for the airport, separate conveyor routes and touch targets.
class DispatchSceneLayout {
  DispatchSceneLayout(this.size, {this.largeText = false}) {
    final compactPortrait = !largeText && size.height < 740;
    final top = largeText ? 380.0 : (compactPortrait ? 190.0 : 220.0);
    final footer = largeText ? 430.0 : (compactPortrait ? 142.0 : 168.0);
    yard = Rect.fromLTWH(36, top, size.width - 72, size.height - top - footer);
  }
  final Size size;
  final bool largeText;
  double get headerExtra => largeText ? 140 : 0;
  late final Rect yard;
  Rect get belt => yard.inflate(10);
  double get bayY => belt.bottom;
  double get guidanceY => belt.bottom + 20;
  Offset pocket(int index) => Offset(size.width / 2 + (index - 1) * 54, bayY);
  Offset gate(int index) => Offset(size.width * (index + .5) / 3, belt.top);
  Offset get dispatchEntry => belt.topRight;
  Rect get manifest => Rect.fromLTWH(18, 51, size.width - 36, 78 + headerExtra);

  List<Offset> holdingLoading(int slot, int destination) => [
    pocket(slot),
    Offset(belt.right, belt.bottom),
    belt.topRight,
    gate(destination),
  ];
  List<Offset> directLoading(int destination) => [
    dispatchEntry,
    gate(destination),
  ];
}
