import 'dart:ui';

/// Shared geometry for the airport, separate conveyor routes and touch targets.
class DispatchSceneLayout {
  DispatchSceneLayout(this.size, {this.largeText = false}) {
    final top = 240 + headerExtra;
    final footer = largeText ? 460.0 : 216.0;
    yard = Rect.fromLTWH(36, top, size.width - 72, size.height - top - footer);
  }
  final Size size;
  final bool largeText;
  double get headerExtra => largeText ? 140 : 0;
  double get loadingY => belt.top;
  double get returnY => 140 + headerExtra;
  double get returnX => 10;
  late final Rect yard;
  Rect get belt => yard.inflate(10);
  double get bayY => yard.bottom + 62;
  double get holdingY => bayY - 20;
  double get guidanceY => bayY + 34;
  Offset pocket(int index) => Offset(size.width / 2 + (index - 1) * 62, bayY);
  Offset gate(int index) =>
      Offset(size.width * (index + .5) / 3, 190 + headerExtra);
  Offset returnGate(int index) => gate(index) + const Offset(-18, -12);
  Offset get junction => Offset(belt.right, holdingY);
  Offset get dispatchEntry => belt.topRight;
  Rect get manifest => Rect.fromLTWH(18, 51, size.width - 36, 68 + headerExtra);

  List<Offset> holdingReturn(int slot, int destination) => [
    pocket(slot),
    Offset(pocket(slot).dx, holdingY),
    Offset(returnX, holdingY),
    Offset(returnX, returnY),
    Offset(returnGate(destination).dx, returnY),
    returnGate(destination),
  ];
  List<Offset> directLoading(int destination) => [
    dispatchEntry,
    Offset(gate(destination).dx, loadingY),
    gate(destination),
  ];
}
