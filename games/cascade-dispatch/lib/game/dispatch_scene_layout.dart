import 'dart:ui';

/// Shared geometry for the airport, separate conveyor routes and touch targets.
class DispatchSceneLayout {
  DispatchSceneLayout(this.size, {this.largeText = false}) {
    final compactPortrait = !largeText && size.height < 740;
    final top = largeText ? 410.0 : (compactPortrait ? 196.0 : 270.0);
    final compactFooter =
        142.0 + (size.height - 586).clamp(0.0, 154.0).toDouble() * .39;
    final footer = largeText
        ? 400.0
        : (compactPortrait ? compactFooter : 145.0);
    final side = size.width < 350 ? 18.0 : 22.0;
    yard = Rect.fromLTWH(
      side,
      top,
      size.width - side * 2,
      size.height - top - footer,
    );
  }
  final Size size;
  final bool largeText;
  late final Rect yard;
  Rect get belt => yard.inflate(12);
  double get bayY => belt.bottom;
  double get guidanceY => belt.bottom + 18;
  Offset pocket(int index) => Offset(size.width / 2 + (index - 1) * 54, bayY);
  Offset gate(int index) =>
      Offset(size.width * (index + .5) / 3, yard.top - 18);
  Rect gateBounds(int index) {
    final width = (size.width * .22).clamp(70.0, 88.0).toDouble();
    return Rect.fromCenter(
      center: Offset(
        size.width * (index + .5) / 3,
        yard.top - (compactPortrait ? 32 : 38),
      ),
      width: width,
      height: compactPortrait ? 64 : 84,
    );
  }

  bool get compactPortrait => !largeText && size.height < 740;

  Rect get heroPlaneBounds => Rect.fromCenter(
    center: Offset(size.width / 2, compactPortrait ? 15 : 22),
    width: 104,
    height: compactPortrait ? 58 : 82,
  );
  Offset get dispatchEntry => belt.topRight;
  Rect get manifest => Rect.fromLTWH(
    18,
    compactPortrait ? 50 : 72,
    size.width - 36,
    largeText ? 210 : (compactPortrait ? 80 : 84),
  );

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
