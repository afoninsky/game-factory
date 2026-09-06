import 'dart:math' as math;

enum AtlasAction {
  north,
  east,
  south,
  west,
  aimNorth,
  aimEast,
  aimSouth,
  aimWest,
  cast,
  confirm,
  cancel,
  inspect,
  wait,
  previousSpell,
  nextSpell,
  palette,
  journal,
  menu,
}

class PadSnapshot {
  const PadSnapshot(this.id, this.buttons, this.axes);
  final String id;
  final List<double> buttons, axes;
  factory PadSnapshot.fromJson(Map<String, dynamic> json) => PadSnapshot(
    json['id'] as String,
    (json['buttons'] as List).map((v) => (v as num).toDouble()).toList(),
    (json['axes'] as List).map((v) => (v as num).toDouble()).toList(),
  );
  double button(int n) => n < buttons.length ? buttons[n] : 0;
  double axis(int n) => n < axes.length ? axes[n] : 0;
  bool get neutral =>
      buttons.every((b) => b < .4) && axes.every((a) => a.abs() < .15);
}

/// One press per neutral-to-direction gesture. No action queue or hold repeat.
class PadMapper {
  String? _id;
  bool _armed = false;
  final Set<int> _held = {};
  int? _left, _right;
  static const buttons = {
    0: AtlasAction.confirm,
    1: AtlasAction.cancel,
    2: AtlasAction.inspect,
    3: AtlasAction.wait,
    4: AtlasAction.previousSpell,
    5: AtlasAction.nextSpell,
    6: AtlasAction.palette,
    7: AtlasAction.cast,
    8: AtlasAction.journal,
    9: AtlasAction.menu,
    12: AtlasAction.north,
    13: AtlasAction.south,
    14: AtlasAction.west,
    15: AtlasAction.east,
  };

  void requireNeutral() {
    _armed = false;
    _held.clear();
    _left = _right = null;
  }

  List<AtlasAction> sample(PadSnapshot? pad) {
    if (pad == null || pad.id != _id) {
      _id = pad?.id;
      requireNeutral();
    }
    if (pad == null) return [];
    if (!_armed) {
      _armed = pad.neutral;
      return [];
    }
    final events = <AtlasAction>[];
    for (final entry in buttons.entries) {
      final value = pad.button(entry.key);
      if (value <= .4) _held.remove(entry.key);
      if (value >= .6 && _held.add(entry.key)) events.add(entry.value);
    }
    final left = _direction(pad.axis(0), pad.axis(1), _left);
    final right = _direction(pad.axis(2), pad.axis(3), _right);
    if (left != null && _left == null) {
      final action = AtlasAction.values[left];
      if (!events.contains(action)) events.add(action);
    }
    if (right != null && right != _right) {
      events.add(AtlasAction.values[4 + right]);
    }
    _left = left;
    _right = right;
    return events;
  }

  int? _direction(double x, double y, int? previous) {
    final magnitude = math.sqrt(x * x + y * y);
    if (magnitude < (previous == null ? .22 : .15)) return null;
    // Direction order matches north/east/south/west semantic actions.
    final angle =
        (math.atan2(y, x) + math.pi / 2 + math.pi * 2) % (math.pi * 2);
    if (previous != null) {
      final distance =
          ((angle - previous * math.pi / 2 + math.pi * 3) % (math.pi * 2) -
                  math.pi)
              .abs();
      if (distance <= math.pi / 4 + math.pi / 18) return previous;
    }
    return ((angle + math.pi / 4) / (math.pi / 2)).floor() % 4;
  }
}
