import 'dart:collection';
import 'dart:math' as math;

import '../game/laboratory.dart' show Cell, Direction;

export '../game/laboratory.dart' show Cell, Direction;

enum LocationFamily { branching, loop, spine }

enum ModuleKind { chamber, gallery }

enum SystemEndpoint { none, source, cap, fixture }

enum TileProfile { floor, wall, pipe, root }

/// Width and elevation are in gameplay-cell units, shared with the renderer.
class TilePort {
  const TilePort(this.profile, this.width, this.elevation);
  final TileProfile profile;
  final double width;
  final double elevation;
  bool compatibleWith(TilePort other) =>
      profile == other.profile &&
      width == other.width &&
      elevation == other.elevation;
  Map<String, Object> toJson() => {
    'profile': profile.name,
    'width': width,
    'elevation': elevation,
  };
  static TilePort forProfile(TileProfile profile) => switch (profile) {
    TileProfile.floor => const TilePort(TileProfile.floor, 1, 0),
    TileProfile.wall => const TilePort(TileProfile.wall, 1, 0),
    TileProfile.pipe => const TilePort(TileProfile.pipe, .18, .35),
    TileProfile.root => const TilePort(TileProfile.root, .10, .08),
  };
}

const _directions = Direction.cardinals;

int directionBit(Direction direction) => 1 << _directions.indexOf(direction);

Direction opposite(Direction direction) =>
    _directions[(_directions.indexOf(direction) + 2) % 4];

Direction directionBetween(Cell a, Cell b) {
  if (a.distance(b) != 1) {
    throw ArgumentError('Endpoints must share a cell edge: $a -> $b');
  }
  return _directions.firstWhere((d) => a.toward(d) == b);
}

/// A port is present exactly when that side continues into the next cell.
/// Closed/closed sides are legal neighbours; open/closed sides are forbidden.
class TileConnections {
  static const masks = [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15];

  static int maskFor(Cell cell, Set<Cell> cells) => _directions.fold(
    0,
    (mask, direction) => cells.contains(cell.toward(direction))
        ? mask | directionBit(direction)
        : mask,
  );

  static bool canJoin(int a, int b, Direction direction) =>
      (a & directionBit(direction) != 0) ==
      (b & directionBit(opposite(direction)) != 0);

  static bool canJoinTiles(GridTile a, GridTile b, Direction direction) =>
      a.port.compatibleWith(b.port) && canJoin(a.mask, b.mask, direction);

  static List<TileKitSeamPair> get allAllowedKitSeamPairs => [
    for (final profile in TileProfile.values)
      for (var variantA = 0; variantA < 2; variantA++)
        for (var variantB = 0; variantB < 2; variantB++)
          for (final seam in allAllowedSeamPairs)
            TileKitSeamPair(profile, variantA, variantB, seam),
  ];

  static List<TileSeamPair> get allAllowedSeamPairs => [
    for (final direction in _directions)
      for (final a in masks)
        for (final b in masks)
          if (canJoin(a, b, direction)) TileSeamPair(a, b, direction),
  ];
}

class TileKitSeamPair {
  const TileKitSeamPair(this.profile, this.variantA, this.variantB, this.seam);
  final TileProfile profile;
  final int variantA;
  final int variantB;
  final TileSeamPair seam;
}

class TileSeamPair {
  const TileSeamPair(this.a, this.b, this.direction);
  final int a;
  final int b;
  final Direction direction;
  bool get connected => a & directionBit(direction) != 0;
  Map<String, Object> toJson() => {
    'a': a,
    'b': b,
    'direction': direction.name,
    'connected': connected,
  };
}

class TopologyNode {
  const TopologyNode(this.id, this.macroCell, this.role);
  final String id;
  final Cell macroCell;
  final String role;
  Map<String, Object> toJson() => {
    'id': id,
    'macroCell': macroCell.toJson(),
    'role': role,
  };
}

class TopologyEdge {
  const TopologyEdge(this.a, this.b);
  final String a;
  final String b;
  String get id => [a, b].sortedId;
  Map<String, Object> toJson() => {'a': a, 'b': b};
}

extension on List<String> {
  String get sortedId => (toList()..sort()).join('--');
}

class TopologyGraph {
  const TopologyGraph(this.nodes, this.edges, this.backbone);
  final List<TopologyNode> nodes;
  final List<TopologyEdge> edges;
  final List<String> backbone;
  int get cycleRank => edges.length - nodes.length + 1;
  List<String> neighbours(String id) => [
    for (final edge in edges)
      if (edge.a == id) edge.b else if (edge.b == id) edge.a,
  ];
  int degree(String id) => neighbours(id).length;
  Map<String, Object> toJson() => {
    'nodes': nodes.map((v) => v.toJson()).toList(),
    'edges': edges.map((v) => v.toJson()).toList(),
    'backbone': backbone,
    'cycleRank': cycleRank,
  };
}

class ModuleSocket {
  const ModuleSocket(this.moduleId, this.direction, this.cells);
  final String moduleId;
  final Direction direction;
  final List<Cell> cells;
  String get profile => 'passage-3';
  int get width => 3;
  bool get isWellFormed {
    if (!_directions.contains(direction) ||
        cells.length != width ||
        cells.toSet().length != width) {
      return false;
    }
    final horizontal =
        direction == Direction.north || direction == Direction.south;
    final sameAxis = cells.every(
      (cell) => horizontal ? cell.y == cells.first.y : cell.x == cells.first.x,
    );
    final values = cells.map((cell) => horizontal ? cell.x : cell.y).toList()
      ..sort();
    return sameAxis && values.last - values.first == width - 1;
  }

  bool compatibleWith(ModuleSocket other) =>
      isWellFormed &&
      other.isWellFormed &&
      direction == opposite(other.direction) &&
      profile == other.profile &&
      width == other.width &&
      cells.every((cell) => other.cells.contains(cell.toward(direction)));
  Map<String, Object> toJson() => {
    'moduleId': moduleId,
    'direction': direction.name,
    'profile': profile,
    'width': width,
    'cells': _cellsJson(cells),
  };
}

class GridModule {
  const GridModule({
    required this.id,
    required this.origin,
    required this.kind,
    required this.socketMask,
    required this.floorCells,
    required this.sockets,
  });
  final String id;
  final Cell origin;
  final ModuleKind kind;
  final int socketMask;
  final Set<Cell> floorCells;
  final List<ModuleSocket> sockets;
  Cell get center => Cell(origin.x + 3, origin.y + 3);
  Map<String, Object> toJson() => {
    'id': id,
    'origin': origin.toJson(),
    'kind': kind.name,
    'socketMask': socketMask,
    'floorCells': _cellsJson(floorCells),
    'sockets': sockets.map((v) => v.toJson()).toList(),
  };
}

class GridTile {
  const GridTile(
    this.cell,
    this.mask,
    this.variant, {
    this.profile = TileProfile.floor,
  });
  final Cell cell;
  final int mask;
  final int variant;
  final TileProfile profile;
  TilePort get port => TilePort.forProfile(profile);
  Map<String, Object> toJson() => {
    'cell': cell.toJson(),
    'mask': mask,
    'variant': variant,
    'port': port.toJson(),
  };
}

class SystemTile extends GridTile {
  const SystemTile(
    super.cell,
    super.mask,
    super.variant, {
    required this.systemId,
    this.endpoint = SystemEndpoint.none,
    this.fixtureId,
    super.profile = TileProfile.pipe,
  });
  final String systemId;
  final SystemEndpoint endpoint;
  final String? fixtureId;
  @override
  Map<String, Object> toJson() => {
    ...super.toJson(),
    'systemId': systemId,
    'endpoint': endpoint.name,
    'fixtureId': ?fixtureId,
  };
}

class DoorSeam {
  const DoorSeam(
    this.id,
    this.a,
    this.b,
    this.direction,
    this.cellsA,
    this.cellsB,
  );
  final String id;
  final String a;
  final String b;
  final Direction direction;
  final List<Cell> cellsA;
  final List<Cell> cellsB;
  Map<String, Object> toJson() => {
    'id': id,
    'a': a,
    'b': b,
    'direction': direction.name,
    'cellsA': _cellsJson(cellsA),
    'cellsB': _cellsJson(cellsB),
  };
}

class GridObstacle {
  const GridObstacle(this.id, this.cells);
  final String id;
  final Set<Cell> cells;
  Map<String, Object> toJson() => {'id': id, 'cells': _cellsJson(cells)};
}

class InstalledFixture {
  const InstalledFixture({
    required this.id,
    required this.cell,
    required this.approach,
    required this.mount,
    required this.direction,
    required this.systemId,
  });
  final String id;
  final Cell cell;
  final Cell approach;
  final Cell mount;

  /// Connection direction from the wall mount into the fixture.
  final Direction direction;
  final String systemId;
  TilePort get port => TilePort.forProfile(TileProfile.pipe);
  Map<String, Object> toJson() => {
    'id': id,
    'cell': cell.toJson(),
    'approach': approach.toJson(),
    'mount': mount.toJson(),
    'direction': direction.name,
    'systemId': systemId,
    'port': port.toJson(),
  };
}

class GridLocation {
  GridLocation._({
    required this.family,
    required this.seed,
    required this.graph,
    required this.modules,
    required this.floor,
    required this.wall,
    required this.wallInfill,
    required this.reserved,
    required this.walk,
    required this.obstacles,
    required this.fixtures,
    required this.doors,
    required this.pipes,
    required this.roots,
    required this.entry,
    required this.exit,
    required this.rejectedObstacles,
  });

  static const moduleSize = 7;
  final int columns = 23;
  final int rows = 30;
  final LocationFamily family;
  final int seed;
  final TopologyGraph graph;
  final List<GridModule> modules;
  final Set<Cell> floor;
  final Set<Cell> wall;
  final Set<Cell> wallInfill;
  final Set<Cell> reserved;
  final Set<Cell> walk;
  final List<GridObstacle> obstacles;
  final List<InstalledFixture> fixtures;
  final List<DoorSeam> doors;
  final List<SystemTile> pipes;
  final List<SystemTile> roots;
  final Cell entry;
  final Cell exit;
  final int rejectedObstacles;
  List<GridTile> get floorTiles => _tiles(floor, seed);
  List<GridTile> get wallTiles =>
      _tiles(wall, seed + 71, profile: TileProfile.wall);
  Set<Cell> get collision => {...wall, ...floor.difference(walk)};

  factory GridLocation.generate({
    required LocationFamily family,
    int seed = 41,
  }) {
    final graph = _generateGraph(family, seed);
    final nodes = {for (final node in graph.nodes) node.id: node};
    final modules = <GridModule>[];
    final floor = <Cell>{};
    final reserved = <Cell>{};
    for (final node in graph.nodes) {
      final origin = Cell(1 + node.macroCell.x * 7, 1 + node.macroCell.y * 7);
      final directions = graph
          .neighbours(node.id)
          .map((id) => directionBetween(node.macroCell, nodes[id]!.macroCell))
          .toList();
      final mask = directions.fold(0, (value, d) => value | directionBit(d));
      final kind = node.role == 'backbone' || node.role == 'corridor'
          ? ModuleKind.gallery
          : ModuleKind.chamber;
      final local = <Cell>{};
      final low = kind == ModuleKind.chamber ? 1 : 2;
      final high = kind == ModuleKind.chamber ? 5 : 4;
      for (var y = low; y <= high; y++) {
        for (var x = low; x <= high; x++) {
          local.add(Cell(origin.x + x, origin.y + y));
        }
      }
      final center = Cell(origin.x + 3, origin.y + 3);
      final centerline = <Cell>{center};
      final sockets = <ModuleSocket>[];
      for (final direction in directions) {
        for (var distance = 0; distance <= 3; distance++) {
          final cell = Cell(
            center.x + direction.dx * distance,
            center.y + direction.dy * distance,
          );
          centerline.add(cell);
          for (var width = -1; width <= 1; width++) {
            local.add(
              Cell(
                cell.x + direction.dy * width,
                cell.y + direction.dx * width,
              ),
            );
          }
        }
        final edge = Cell(
          center.x + direction.dx * 3,
          center.y + direction.dy * 3,
        );
        sockets.add(
          ModuleSocket(node.id, direction, [
            for (var width = -1; width <= 1; width++)
              Cell(
                edge.x + direction.dy * width,
                edge.y + direction.dx * width,
              ),
          ]),
        );
      }
      for (final centerCell in centerline) {
        reserved.add(centerCell);
        for (final direction in _directions) {
          final widened = centerCell.toward(direction);
          if (local.contains(widened)) reserved.add(widened);
        }
      }
      floor.addAll(local);
      modules.add(
        GridModule(
          id: node.id,
          origin: origin,
          kind: kind,
          socketMask: mask,
          floorCells: local,
          sockets: sockets,
        ),
      );
    }
    final wall = <Cell>{};
    for (final cell in floor) {
      for (var dy = -1; dy <= 1; dy++) {
        for (var dx = -1; dx <= 1; dx++) {
          final neighbour = Cell(cell.x + dx, cell.y + dy);
          if (!floor.contains(neighbour) &&
              neighbour.x >= 0 &&
              neighbour.x < 23 &&
              neighbour.y >= 0 &&
              neighbour.y < 30) {
            wall.add(neighbour);
          }
        }
      }
    }
    // An eight-neighbour shell can surround a single void cell at a change
    // from a wide chamber to a narrow gallery. Seal that accidental pocket as
    // structural mass; larger void components remain genuine courtyards.
    final wallInfill = <Cell>{};
    for (var y = 1; y < 29; y++) {
      for (var x = 1; x < 22; x++) {
        final cell = Cell(x, y);
        if (!floor.contains(cell) &&
            !wall.contains(cell) &&
            _directions.every(
              (direction) => wall.contains(cell.toward(direction)),
            )) {
          wallInfill.add(cell);
        }
      }
    }
    wall.addAll(wallInfill);
    final byId = {for (final module in modules) module.id: module};
    final doors = <DoorSeam>[];
    for (final edge in graph.edges) {
      final direction = directionBetween(
        nodes[edge.a]!.macroCell,
        nodes[edge.b]!.macroCell,
      );
      final a = byId[edge.a]!.sockets.singleWhere(
        (s) => s.direction == direction,
      );
      final b = byId[edge.b]!.sockets.singleWhere(
        (s) => s.direction == opposite(direction),
      );
      if (!a.compatibleWith(b)) {
        throw StateError('Unmatched module socket ${edge.id}');
      }
      doors.add(DoorSeam(edge.id, edge.a, edge.b, direction, a.cells, b.cells));
    }
    final entry = modules.first.center;
    final exit = modules
        .reduce(
          (a, b) =>
              _path(floor, entry, a.center).length >=
                  _path(floor, entry, b.center).length
              ? a
              : b,
        )
        .center;
    // Infill is structural backing, not a new installation socket. Keeping
    // mounting candidates on the original shell preserves gameplay occupancy.
    final fixtureResult = _installFixtures(
      floor,
      wall.difference(wallInfill),
      reserved,
      entry,
      seed,
    );
    final fixtures = fixtureResult.$1;
    final pipes = fixtureResult.$2;
    final roots = _rootSystem(
      wall,
      pipes.map((tile) => tile.cell).toSet(),
      seed,
    );
    final blockers = fixtures.map((fixture) => fixture.cell).toSet();
    final approaches = fixtures.map((fixture) => fixture.approach).toSet();
    final obstacles = <GridObstacle>[];
    var rejected = 0;
    final candidates = _sorted(floor)..shuffle(math.Random(seed));
    for (final candidate in candidates) {
      if (obstacles.length >= modules.length + 2) break;
      final footprint = {candidate};
      if (!_canPlace(
        floor,
        reserved,
        blockers,
        approaches,
        entry,
        exit,
        footprint,
      )) {
        rejected++;
        continue;
      }
      // Keep objects separated so the neutral study exposes their actual footprint.
      if (blockers.any((cell) => cell.distance(candidate) <= 2)) continue;
      obstacles.add(GridObstacle('obstacle-${obstacles.length}', footprint));
      blockers.addAll(footprint);
    }
    final result = GridLocation._(
      family: family,
      seed: seed,
      graph: graph,
      modules: modules,
      floor: floor,
      wall: wall,
      wallInfill: wallInfill,
      reserved: reserved,
      walk: floor.difference(blockers),
      obstacles: obstacles,
      fixtures: fixtures,
      doors: doors,
      pipes: pipes,
      roots: roots,
      entry: entry,
      exit: exit,
      rejectedObstacles: rejected,
    );
    final errors = result.diagnostics;
    if (errors.isNotEmpty) {
      throw StateError('Rejected location: ${errors.join('; ')}');
    }
    return result;
  }

  Set<Cell> floodFill([Cell? start]) => _flood(walk, start ?? entry);
  List<Cell> path(Cell from, Cell to) => _path(walk, from, to);
  bool canPlaceObstacle(Set<Cell> footprint) => _canPlace(
    floor,
    reserved,
    floor.difference(walk),
    fixtures.map((fixture) => fixture.approach).toSet(),
    entry,
    exit,
    footprint,
  );

  List<String> get diagnostics {
    final errors = <String>[];
    final reached = floodFill();
    if (reached.length != walk.length) {
      errors.add('Final walk mask has disconnected cells');
    }
    if (!reached.contains(exit)) errors.add('Exit is unreachable');
    if (!walk.containsAll(reserved)) {
      errors.add('Reserved circulation was obstructed');
    }
    for (final fixture in fixtures) {
      if (!reached.contains(fixture.approach)) {
        errors.add('${fixture.id} approach is unreachable');
      }
      if (!wall.contains(fixture.mount) ||
          fixture.mount.toward(fixture.direction) != fixture.cell) {
        errors.add('${fixture.id} mount does not connect to wall');
      }
      if (fixture.cell.distance(fixture.approach) != 1) {
        errors.add('${fixture.id} approach is not adjacent');
      }
      if (!pipes.any(
        (tile) =>
            tile.cell == fixture.mount &&
            tile.fixtureId == fixture.id &&
            tile.systemId == fixture.systemId &&
            tile.port.compatibleWith(fixture.port) &&
            tile.mask & directionBit(fixture.direction) != 0,
      )) {
        errors.add('${fixture.id} has no connected pipe port');
      }
    }
    for (final system in [pipes, roots]) {
      final cells = system.map((tile) => tile.cell).toSet();
      if (system
              .where((tile) => tile.endpoint == SystemEndpoint.source)
              .length !=
          1) {
        errors.add('System must have exactly one source');
      }
      if (cells.length != system.length) {
        errors.add('Overlapping tiles within system');
      }
      if (cells.isEmpty || _flood(cells, cells.first).length != cells.length) {
        errors.add('Environmental system disconnected');
      }
      for (final tile in system) {
        final internal = TileConnections.maskFor(tile.cell, cells);
        final fixture = fixtures
            .where((f) => f.id == tile.fixtureId)
            .firstOrNull;
        final expected =
            internal | (fixture == null ? 0 : directionBit(fixture.direction));
        if (tile.mask != expected) {
          errors.add('System tile ${tile.cell} has an unmatched port');
        }
        if (_portCount(tile.mask) == 1 &&
            tile.endpoint == SystemEndpoint.none) {
          errors.add('Uncapped system endpoint ${tile.cell}');
        }
        if (tile.endpoint == SystemEndpoint.cap && _portCount(tile.mask) != 1) {
          errors.add('Cap is not a terminal at ${tile.cell}');
        }
        if ((tile.endpoint == SystemEndpoint.fixture) != (fixture != null)) {
          errors.add('Fixture endpoint is not reciprocal at ${tile.cell}');
        }
        if (fixture != null &&
            (fixture.systemId != tile.systemId ||
                fixture.mount != tile.cell ||
                !fixture.port.compatibleWith(tile.port))) {
          errors.add('Fixture endpoint profile mismatch at ${tile.cell}');
        }
        for (final direction in _directions) {
          final neighbour = system
              .where((other) => other.cell == tile.cell.toward(direction))
              .firstOrNull;
          if (neighbour != null &&
              !TileConnections.canJoinTiles(tile, neighbour, direction)) {
            errors.add('Incompatible typed system ports at ${tile.cell}');
          }
        }
      }
    }
    if (pipes
        .map((tile) => tile.cell)
        .toSet()
        .intersection(roots.map((tile) => tile.cell).toSet())
        .isNotEmpty) {
      errors.add('Undeclared pipe/root crossing');
    }
    final actualEdges = <String>{};
    final owners = {
      for (final module in modules)
        for (final cell in module.floorCells) cell: module.id,
    };
    for (final cell in floor) {
      for (final direction in _directions) {
        final other = owners[cell.toward(direction)];
        if (other != null && other != owners[cell]) {
          actualEdges.add([owners[cell]!, other].sortedId);
        }
      }
    }
    final plannedEdges = graph.edges.map((edge) => edge.id).toSet();
    if (actualEdges.length != plannedEdges.length ||
        !actualEdges.containsAll(plannedEdges)) {
      errors.add('Realized module adjacency differs from topology');
    }
    return errors;
  }

  Map<String, Object> toJson() => {
    'family': family.name,
    'seed': seed,
    'columns': columns,
    'rows': rows,
    'graph': graph.toJson(),
    'modules': modules.map((v) => v.toJson()).toList(),
    'floor': _cellsJson(floor),
    'wall': _cellsJson(wall),
    'wallInfill': _cellsJson(wallInfill),
    'reserved': _cellsJson(reserved),
    'walk': _cellsJson(walk),
    'collision': _cellsJson(collision),
    'floorTiles': floorTiles.map((v) => v.toJson()).toList(),
    'wallTiles': wallTiles.map((v) => v.toJson()).toList(),
    'doors': doors.map((v) => v.toJson()).toList(),
    'obstacles': obstacles.map((v) => v.toJson()).toList(),
    'fixtures': fixtures.map((v) => v.toJson()).toList(),
    'pipes': pipes.map((v) => v.toJson()).toList(),
    'roots': roots.map((v) => v.toJson()).toList(),
    'entry': entry.toJson(),
    'exit': exit.toJson(),
    'reachedWalkCells': floodFill().length,
    'rejectedObstacles': rejectedObstacles,
    'diagnostics': diagnostics,
  };
}

TopologyGraph _generateGraph(LocationFamily family, int seed) {
  final positions = <Cell>[];
  final links = <(int, int)>[];
  final roles = <String>[];
  final backbone = <String>[];
  void add(int x, int y, String role) {
    positions.add(Cell(x, y));
    roles.add(role);
  }

  switch (family) {
    case LocationFamily.branching:
      for (var y = 0; y < 4; y++) {
        add(1, y, y == 1 || y == 2 ? 'junction' : 'chamber');
      }
      add(0, 1, 'chamber');
      add(2, 1, 'chamber');
      add(0, 2, 'junction');
      add(2, 2, 'chamber');
      add(0, 3, 'alcove');
      add(2, 0, 'alcove');
      links.addAll([
        (0, 1),
        (1, 2),
        (2, 3),
        (1, 4),
        (1, 5),
        (2, 6),
        (2, 7),
        (6, 8),
        (5, 9),
      ]);
    case LocationFamily.loop:
      for (final position in [
        const Cell(0, 0),
        const Cell(1, 0),
        const Cell(2, 0),
        const Cell(2, 1),
        const Cell(2, 2),
        const Cell(1, 2),
        const Cell(0, 2),
        const Cell(0, 1),
      ]) {
        add(
          position.x,
          position.y,
          positions.length.isEven ? 'chamber' : 'corridor',
        );
      }
      for (var i = 0; i < 8; i++) {
        links.add((i, (i + 1) % 8));
      }
      add(1, 3, 'alcove');
      links.add((5, 8));
    case LocationFamily.spine:
      for (var y = 0; y < 4; y++) {
        add(1, y, 'backbone');
        backbone.add('module-$y');
      }
      add(0, 1, 'alcove');
      add(2, 2, 'alcove');
      add(0, 3, 'alcove');
      links.addAll([(0, 1), (1, 2), (2, 3), (1, 4), (2, 5), (3, 6)]);
  }
  return TopologyGraph(
    [
      for (var i = 0; i < positions.length; i++)
        TopologyNode(
          'module-$i',
          Cell(
            seed & 1 == 0 ? positions[i].x : 2 - positions[i].x,
            seed & 2 == 0 ? positions[i].y : 3 - positions[i].y,
          ),
          roles[i],
        ),
    ],
    [
      for (final link in links)
        TopologyEdge('module-${link.$1}', 'module-${link.$2}'),
    ],
    backbone,
  );
}

(List<InstalledFixture>, List<SystemTile>) _installFixtures(
  Set<Cell> floor,
  Set<Cell> wall,
  Set<Cell> reserved,
  Cell entry,
  int seed,
) {
  final component = _largestComponent(wall);
  final candidates = _sorted(component)..shuffle(math.Random(seed + 7));
  final fixtures = <InstalledFixture>[];
  final blocked = <Cell>{};
  for (final mount in candidates) {
    for (final direction in _directions) {
      final cell = mount.toward(direction);
      if (!floor.contains(cell) ||
          reserved.contains(cell) ||
          blocked.contains(cell)) {
        continue;
      }
      if (fixtures.any((fixture) => fixture.cell.distance(cell) < 8)) continue;
      final approaches = _directions
          .map(cell.toward)
          .where((c) => floor.contains(c) && !blocked.contains(c) && c != mount)
          .toList();
      if (approaches.isEmpty) continue;
      approaches.sort(
        (a, b) => (reserved.contains(b) ? 1 : 0).compareTo(
          reserved.contains(a) ? 1 : 0,
        ),
      );
      final remaining = floor.difference({...blocked, cell});
      if (_flood(remaining, entry).length != remaining.length ||
          fixtures.any((fixture) => fixture.approach == cell)) {
        continue;
      }
      fixtures.add(
        InstalledFixture(
          id: 'fixture-${fixtures.length}',
          cell: cell,
          approach: approaches.first,
          mount: mount,
          direction: direction,
          systemId: 'pipe-main',
        ),
      );
      blocked.add(cell);
      break;
    }
    if (fixtures.length == 2) break;
  }
  if (fixtures.length != 2) {
    throw StateError('Unable to attach two fixtures safely');
  }
  final mounts = fixtures.map((fixture) => fixture.mount).toSet();
  final source = _sorted(component)
      .where((cell) => !mounts.contains(cell))
      .reduce(
        (a, b) =>
            a.distance(fixtures.first.mount) >= b.distance(fixtures.first.mount)
            ? a
            : b,
      );
  final cells = <Cell>{source};
  for (final fixture in fixtures) {
    cells.addAll(_path(component, source, fixture.mount));
  }
  final tiles = <SystemTile>[];
  for (final cell in _sorted(cells)) {
    final fixture = fixtures
        .where((fixture) => fixture.mount == cell)
        .firstOrNull;
    final mask =
        TileConnections.maskFor(cell, cells) |
        (fixture == null ? 0 : directionBit(fixture.direction));
    tiles.add(
      SystemTile(
        cell,
        mask,
        _variant(cell, seed),
        systemId: 'pipe-main',
        endpoint: fixture != null
            ? SystemEndpoint.fixture
            : cell == source
            ? SystemEndpoint.source
            : _portCount(mask) == 1
            ? SystemEndpoint.cap
            : SystemEndpoint.none,
        fixtureId: fixture?.id,
      ),
    );
  }
  return (fixtures, tiles);
}

List<SystemTile> _rootSystem(Set<Cell> wall, Set<Cell> pipes, int seed) {
  final component = _largestComponent(wall.difference(pipes));
  if (component.length < 2) {
    throw StateError('No separate wall route for root system');
  }
  final start = _sorted(component).last;
  final distances = _distances(component, start);
  final end = distances.keys.reduce(
    (a, b) => distances[a]! >= distances[b]! ? a : b,
  );
  final route = _path(component, start, end);
  final cells = route.take(math.min(route.length, 24)).toSet();
  return [
    for (final cell in _sorted(cells))
      SystemTile(
        cell,
        TileConnections.maskFor(cell, cells),
        _variant(cell, seed),
        systemId: 'root-main',
        profile: TileProfile.root,
        endpoint: cell == start
            ? SystemEndpoint.source
            : _portCount(TileConnections.maskFor(cell, cells)) <= 1
            ? SystemEndpoint.cap
            : SystemEndpoint.none,
      ),
  ];
}

bool _canPlace(
  Set<Cell> floor,
  Set<Cell> reserved,
  Set<Cell> blockers,
  Set<Cell> approaches,
  Cell entry,
  Cell exit,
  Set<Cell> footprint,
) {
  if (footprint.isEmpty ||
      !floor.containsAll(footprint) ||
      footprint.any(
        (cell) =>
            reserved.contains(cell) ||
            blockers.contains(cell) ||
            approaches.contains(cell) ||
            cell == entry ||
            cell == exit,
      )) {
    return false;
  }
  final remaining = floor.difference({...blockers, ...footprint});
  final reached = _flood(remaining, entry);
  return reached.length == remaining.length &&
      reached.contains(exit) &&
      reached.containsAll(approaches);
}

Set<Cell> _largestComponent(Set<Cell> cells) {
  var largest = <Cell>{};
  final pending = cells.toSet();
  while (pending.isNotEmpty) {
    final component = _flood(pending, pending.first);
    if (component.length > largest.length) largest = component;
    pending.removeAll(component);
  }
  return largest;
}

Set<Cell> _flood(Set<Cell> cells, Cell start) =>
    _distances(cells, start).keys.toSet();

Map<Cell, int> _distances(Set<Cell> cells, Cell start) {
  if (!cells.contains(start)) return {};
  final distances = <Cell, int>{start: 0};
  final pending = Queue<Cell>()..add(start);
  while (pending.isNotEmpty) {
    final current = pending.removeFirst();
    for (final direction in _directions) {
      final next = current.toward(direction);
      if (cells.contains(next) && !distances.containsKey(next)) {
        distances[next] = distances[current]! + 1;
        pending.add(next);
      }
    }
  }
  return distances;
}

List<Cell> _path(Set<Cell> cells, Cell start, Cell end) {
  final distances = _distances(cells, start);
  if (!distances.containsKey(end)) return [];
  final reverse = <Cell>[end];
  while (reverse.last != start) {
    final current = reverse.last;
    reverse.add(
      _directions
          .map(current.toward)
          .firstWhere((next) => distances[next] == distances[current]! - 1),
    );
  }
  return reverse.reversed.toList();
}

int _portCount(int mask) =>
    _directions.where((d) => mask & directionBit(d) != 0).length;
int _variant(Cell cell, int seed) {
  final hash = (cell.x * 73856093) ^ (cell.y * 19349663) ^ (seed * 83492791);
  return (hash ^ (hash >> 13)) & 1;
}

List<GridTile> _tiles(
  Set<Cell> cells,
  int seed, {
  TileProfile profile = TileProfile.floor,
}) => [
  for (final cell in _sorted(cells))
    GridTile(
      cell,
      TileConnections.maskFor(cell, cells),
      _variant(cell, seed),
      profile: profile,
    ),
];
List<Cell> _sorted(Iterable<Cell> cells) =>
    cells.toList()
      ..sort((a, b) => a.y == b.y ? a.x.compareTo(b.x) : a.y.compareTo(b.y));
List<List<int>> _cellsJson(Iterable<Cell> cells) =>
    _sorted(cells).map((cell) => cell.toJson()).toList();
