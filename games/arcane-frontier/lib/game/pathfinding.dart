import 'dart:collection';

import 'laboratory.dart';

bool hazardous(LabState state, Cell cell) =>
    state.at(cell) == Terrain.water || state.at(cell) == Terrain.fire;

/// Equal-cost eight-way BFS. The result excludes the occupied start tile.
/// Search safe terrain first; a caller may explicitly request the risky graph.
List<Cell>? findPath(LabState state, Cell target, {bool allowHazards = false}) {
  final start = state.hero.cell;
  if (target == start) return const [];
  if (!walkable(state.at(target)) || state.occupant(target) != null) {
    return null;
  }
  final frontier = Queue<Cell>()..add(start);
  final parents = <Cell, Cell?>{start: null};
  while (frontier.isNotEmpty) {
    final from = frontier.removeFirst();
    for (final direction in Direction.values) {
      final next = from.toward(direction);
      if (parents.containsKey(next) ||
          !canStep(state, from, direction, movingId: 'hero') ||
          !allowHazards && hazardous(state, next)) {
        continue;
      }
      parents[next] = from;
      if (next == target) {
        final path = <Cell>[];
        for (Cell? cell = next; cell != start; cell = parents[cell]) {
          path.add(cell!);
        }
        return path.reversed.toList(growable: false);
      }
      frontier.add(next);
    }
  }
  return null;
}

Direction directionTo(Cell from, Cell neighbor) => Direction.values.firstWhere(
  (direction) => from.toward(direction) == neighbor,
);
