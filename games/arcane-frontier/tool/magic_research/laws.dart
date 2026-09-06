// Small proof of typed material extension and causal knowledge identities.
// Does not implement campaign progression or persistent saves.
class MaterialDef {
  const MaterialDef({this.fuel = false, this.freezeTo, this.meltTo});
  final bool fuel;
  final String? freezeTo, meltTo;
}

class MaterialLaws {
  MaterialLaws(this.definitions);
  final Map<String, MaterialDef> definitions;
  String apply(String material, String effect) {
    final def = definitions[material];
    if (def == null) throw ArgumentError('Unknown material');
    if (effect == 'cool') return def.freezeTo ?? material;
    if (effect == 'heat') {
      if (def.fuel) return 'spent';
      return def.meltTo ?? material;
    }
    return material;
  }
}

class Knowledge {
  final Set<String> observations = {}, rewards = {};
  bool observe(
    String law,
    String precondition,
    String outcome, {
    required bool informative,
    required bool practice,
  }) {
    if (!informative || practice) return false;
    // Entity identity and implementation revision are deliberately absent.
    return observations.add('$law:$precondition:$outcome');
  }

  bool objective(String stableId, Set<String> required) {
    if (!observations.containsAll(required)) return false;
    return rewards.add(stableId);
  }
}

// A tiny exhaustive planning fixture: two-lane flooded archive. The dry lane
// costs more movement; a cold action converts a three-cell water crossing.
// The carried specimen must not receive water damage. No combat is modeled.
class ArchiveState {
  const ArchiveState(this.x, this.y, this.frozen, this.alive, this.focus);
  final int x, y, focus;
  final bool frozen, alive;
  String get key => '$x,$y,$frozen,$alive,$focus';
  List<(String, ArchiveState)> next(bool knowsCold) {
    final result = <(String, ArchiveState)>[];
    if (knowsCold && !frozen && focus >= 3 && x == 0 && y == 0) {
      result.add(('Cool Line', ArchiveState(x, y, true, alive, focus - 3)));
    }
    for (final (dx, dy) in [(1, 0), (0, 1), (-1, 0), (0, -1)]) {
      final nx = x + dx, ny = y + dy;
      if (nx < 0 || nx > 4 || ny < 0 || ny > 1) continue;
      final wet = ny == 0 && nx >= 1 && nx <= 3 && !frozen;
      result.add((
        'Move $nx,$ny',
        ArchiveState(nx, ny, frozen, alive && !wet, focus),
      ));
    }
    return result;
  }
}

List<String>? archiveSolution({
  required bool cold,
  required int focus,
  bool directOnly = false,
}) {
  final queue = <(ArchiveState, List<String>)>[
    (ArchiveState(0, 0, false, true, focus), []),
  ];
  final visited = <String>{};
  for (var index = 0; index < queue.length; index++) {
    final (state, path) = queue[index];
    if (!state.alive || !visited.add(state.key)) continue;
    if (state.x == 4 && state.y == 0) return path;
    for (final (action, next) in state.next(cold)) {
      if (!directOnly || next.y == 0) queue.add((next, [...path, action]));
    }
  }
  return null;
}
