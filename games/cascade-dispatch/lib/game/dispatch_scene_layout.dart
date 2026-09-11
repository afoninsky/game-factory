import 'dart:ui';

/// Shared geometry for the airport, separate conveyor routes and touch targets.
class DispatchSceneLayout {
  DispatchSceneLayout(this.size, {this.largeText = false}) {
    final compactPortrait = !largeText && size.height < 740;
    final top = largeText ? 410.0 : (compactPortrait ? 196.0 : 265.0);
    final compactFooter =
        142.0 + (size.height - 586).clamp(0.0, 154.0).toDouble() * .39;
    final footer = largeText
        ? 400.0
        : (compactPortrait ? compactFooter : 204.0);
    final side = size.width < 350 ? 18.0 : (compactPortrait ? 22.0 : 32.0);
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
  Rect get belt => yard.inflate(compactPortrait ? 12 : 8);
  double get bayY => belt.bottom;
  double get guidanceY => belt.bottom + (compactPortrait ? 18 : 35);
  double get hudTop => compactPortrait ? 0 : 18;
  Offset pocket(int index) => Offset(size.width / 2 + (index - 1) * 54, bayY);
  Offset gate(int index) => Offset(
    size.width * (index + .5) / 3,
    yard.top - (compactPortrait ? 18 : 20),
  );
  Rect gateBounds(int index) {
    final width = compactPortrait
        ? (size.width * .22).clamp(70.0, 88.0).toDouble()
        : (size.width * .19).clamp(72.0, 82.0).toDouble();
    return Rect.fromCenter(
      center: Offset(
        size.width * (index + .5) / 3,
        yard.top - (compactPortrait ? 32 : 54),
      ),
      width: width,
      height: compactPortrait ? 64 : 108,
    );
  }

  bool get compactPortrait => !largeText && size.height < 740;

  Rect get heroPlaneBounds => Rect.fromCenter(
    center: Offset(size.width / 2, compactPortrait ? 15 : 1),
    width: compactPortrait ? 104 : 190,
    height: compactPortrait ? 58 : 140,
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
