part of 'laboratory.dart';

/// Awareness is tied to the hero's sight, independent of the camera.
bool playerCanPerceive(LabState state, Cell cell) =>
    visibleTo(state.hero, cell, state.tiles, state.features);

Iterable<Actor> perceivedCreatures(LabState state) =>
    state.creatures.where((actor) => playerCanPerceive(state, actor.cell));

int gridRange(Cell a, Cell b) => math.max((a.x - b.x).abs(), (a.y - b.y).abs());

bool visibleTo(
  Actor actor,
  Cell target,
  Map<Cell, Terrain> tiles,
  Map<Cell, Feature> features,
) {
  if (gridRange(actor.cell, target) > 5) return false;
  bool blocked(Cell c) =>
      !walkable(tiles[c] ?? Terrain.wall) || (features[c]?.solid ?? false);
  var x = actor.cell.x, y = actor.cell.y;
  final dx = (target.x - x).abs(), dy = (target.y - y).abs();
  final sx = x < target.x ? 1 : -1, sy = y < target.y ? 1 : -1;
  var error = dx - dy;
  while (x != target.x || y != target.y) {
    final previous = Cell(x, y), twice = error * 2;
    if (twice > -dy) {
      error -= dy;
      x += sx;
    }
    if (twice < dx) {
      error += dx;
      y += sy;
    }
    final direction = Direction.values.firstWhere(
      (d) => d.dx == x - previous.x && d.dy == y - previous.y,
    );
    if (!clearCorner(previous, direction, blocked) || blocked(Cell(x, y))) {
      return false;
    }
  }
  return true;
}

List<Cell> actorRay(
  Actor actor,
  Map<Cell, Terrain> tiles,
  Map<Cell, Feature> features,
) {
  final direction = actor.intent.direction ?? actor.heading;
  if (direction == null) return [];
  bool wall(Cell c) =>
      (tiles[c] ?? Terrain.wall) == Terrain.wall ||
      features[c]?.gate?.open == false;
  final ray = <Cell>[];
  var cell = actor.cell;
  for (var i = 0; i < 3; i++) {
    if (!clearCorner(cell, direction, wall)) break;
    cell = cell.toward(direction);
    if (wall(cell)) break;
    ray.add(cell);
  }
  return ray;
}

Direction? alignedDirection(Cell from, Cell to, {int range = 3}) {
  for (final d in Direction.values) {
    for (var n = 1; n <= range; n++) {
      if (Cell(from.x + d.dx * n, from.y + d.dy * n) == to) return d;
    }
  }
  return null;
}

Intent inhabitantIntent(
  Actor actor,
  Map<String, Actor> actors,
  Map<Cell, Terrain> tiles,
  Map<Cell, Feature> features,
) {
  final hero = actors['hero']!,
      territorial = actor.behavior == Behavior.territorial;
  if (actor.behavior == Behavior.charger ||
      actor.behavior == Behavior.sentinel) {
    if (actor.phase == 1) {
      return Intent(
        actor.behavior == Behavior.charger
            ? ActionKind.charge
            : ActionKind.sweep,
        direction: actor.heading,
      );
    }
    if (actor.phase == 2) return const Intent(ActionKind.recover);
  }
  final seen = visibleTo(actor, hero.cell, tiles, features);
  final inTerritory =
      !territorial || gridRange(actor.home ?? actor.cell, hero.cell) <= 4;
  if (tiles[actor.cell] == Terrain.fire || tiles[actor.cell] == Terrain.water) {
    for (final d in Direction.values) {
      final dest = actor.cell.toward(d);
      if (tiles[dest] != Terrain.fire &&
          tiles[dest] != Terrain.water &&
          (!territorial || gridRange(actor.home ?? actor.cell, dest) <= 4) &&
          stepIsOpen(
            tiles,
            actors.values,
            actor.cell,
            d,
            movingId: actor.id,
            features: features,
          )) {
        return Intent(ActionKind.move, direction: d);
      }
    }
  }
  if (seen && inTerritory) {
    if (territorial && actor.phase == 0) return const Intent.wait();
    if (actor.behavior == Behavior.charger ||
        actor.behavior == Behavior.sentinel) {
      final d = alignedDirection(actor.cell, hero.cell);
      if (d != null) return Intent(ActionKind.windup, direction: d);
    } else if (actor.cell.distance(hero.cell) == 1) {
      return Intent(ActionKind.strike, target: hero.cell);
    }
  }
  if (actor.behavior == Behavior.sentinel) return const Intent.wait();
  final target = seen && inTerritory
      ? hero.cell
      : actor.memoryAge <= 2 && inTerritory
      ? actor.memory
      : null;
  final goal = target ?? (territorial ? actor.home : null);
  if (goal == null || goal == actor.cell) return const Intent.wait();
  final frontier = Queue<Cell>()..add(actor.cell),
      first = <Cell, Direction?>{actor.cell: null};
  while (frontier.isNotEmpty) {
    final from = frontier.removeFirst();
    if (from != actor.cell &&
        (target != null ? from.distance(goal) == 1 : from == goal)) {
      return Intent(ActionKind.move, direction: first[from]);
    }
    for (final d in Direction.values) {
      final next = from.toward(d);
      if (first.containsKey(next) ||
          tiles[next] == Terrain.water ||
          tiles[next] == Terrain.fire ||
          (territorial && gridRange(actor.home ?? actor.cell, next) > 4) ||
          !stepIsOpen(
            tiles,
            actors.values,
            from,
            d,
            movingId: actor.id,
            features: features,
          )) {
        continue;
      }
      first[next] = first[from] ?? d;
      frontier.add(next);
    }
  }
  return const Intent.wait();
}

Map<String, Actor> advanceInhabitants(
  LabState before,
  Map<String, Actor> actors,
  Map<Cell, Terrain> tiles,
  Map<Cell, Feature> features,
  Set<String> pushed, {
  Set<String>? acted,
}) {
  final next = Map<String, Actor>.of(actors);
  for (final actor in actors.values.where(
    (a) => a.behavior.index >= Behavior.pursuer.index,
  )) {
    if (acted != null && !acted.contains(actor.id)) continue;
    final old = before.actors[actor.id]!;
    var phase = old.phase;
    Direction? heading = old.heading;
    if (old.behavior == Behavior.charger || old.behavior == Behavior.sentinel) {
      if (pushed.contains(old.id) ||
          old.intent.kind == ActionKind.charge ||
          old.intent.kind == ActionKind.sweep) {
        phase = 2;
      } else if (old.intent.kind == ActionKind.windup) {
        phase = 1;
        heading = old.intent.direction;
      } else if (old.intent.kind == ActionKind.recover) {
        phase = 0;
      }
    } else if (old.behavior == Behavior.territorial) {
      if (gridRange(old.home ?? old.cell, actors['hero']!.cell) > 4) {
        phase = 0;
      } else if (old.intent.kind == ActionKind.wait &&
          gridRange(old.home ?? old.cell, before.hero.cell) <= 4 &&
          visibleTo(old, before.hero.cell, before.tiles, before.features)) {
        phase = 1;
      }
    }
    final seen = visibleTo(actor, actors['hero']!.cell, tiles, features);
    final previouslySeen = visibleTo(
      old,
      before.hero.cell,
      before.tiles,
      before.features,
    );
    final age = seen
        ? 0
        : previouslySeen
        ? 1
        : math.min(2, old.memoryAge + 1);
    next[actor.id] = actor.copy(
      phase: phase,
      heading: heading,
      memory: seen
          ? actors['hero']!.cell
          : previouslySeen
          ? before.hero.cell
          : old.memory,
      memoryAge: age,
      forget: !seen && !previouslySeen && old.memoryAge >= 2,
    );
  }
  return next;
}

class ChargePath {
  const ChargePath(this.cells, this.destination, this.contact);
  final List<Cell> cells;
  final Cell destination;
  final Cell? contact;
}

bool physicalContact(
  Cell from,
  Cell target,
  Map<Cell, Terrain> tiles,
  Map<Cell, Feature> features, {
  Map<String, Actor> actors = const {},
}) {
  final direction = alignedDirection(from, target, range: 1);
  if (direction == null) return false;
  bool solid(Cell c) =>
      !walkable(tiles[c] ?? Terrain.wall) || (features[c]?.solid ?? false);
  return !solid(target) &&
      clearCorner(
        from,
        direction,
        (cell) =>
            solid(cell) ||
            actors.values.any(
              (actor) => actor.cell == cell && actor.cell != from,
            ),
      );
}

ChargePath chargePath(
  Actor actor,
  Map<Cell, Terrain> tiles,
  Map<String, Actor> actors,
  Map<Cell, Feature> features,
) {
  final cells = <Cell>[], direction = actor.intent.direction ?? actor.heading!;
  var cell = actor.cell;
  bool solid(Cell c) =>
      !walkable(tiles[c] ?? Terrain.wall) || (features[c]?.solid ?? false);
  for (var i = 0; i < 3; i++) {
    final next = cell.toward(direction);
    if (!clearCorner(
          cell,
          direction,
          (c) =>
              solid(c) ||
              actors.values.any((a) => a.id != actor.id && a.cell == c),
        ) ||
        solid(next)) {
      break;
    }
    if (actors.values.any((a) => a.id != actor.id && a.cell == next)) {
      return ChargePath(cells, cell, next);
    }
    cells.add(next);
    cell = next;
  }
  return ChargePath(cells, cell, null);
}
