import 'dart:collection';

import 'grid_location.dart';

enum ConservatoryPlantKind { floorPlanter, wallTrellis }

/// Trellis ends have their own profile; proximity to irrigation does not create
/// an undeclared branch in the accepted pipe or root network.
class ConservatoryPlantPort {
  const ConservatoryPlantPort(this.cell, this.direction);
  final Cell cell;
  final Direction direction;
  String get profile => 'conservatory-trellis';
  double get width => .10;
  double get edgeOffset => .5;
  Cell get mateCell => cell.toward(direction);
  bool compatibleWith(ConservatoryPlantPort other) =>
      other.cell == mateCell &&
      other.direction == opposite(direction) &&
      other.profile == profile &&
      other.width == width &&
      other.edgeOffset == edgeOffset;
}

class ConservatoryGlazingPort {
  const ConservatoryGlazingPort(
    this.cell,
    this.direction,
    this.profile,
    this.width,
    this.edgeOffset,
  );
  final Cell cell;
  final Direction direction;
  final String profile;
  final double width;

  /// Measured along global x on north/south edges and global y on east/west.
  final double edgeOffset;
  Cell get mateCell => cell.toward(direction);
  bool compatibleWith(ConservatoryGlazingPort other) =>
      other.cell == mateCell &&
      other.direction == opposite(direction) &&
      other.profile == profile &&
      other.width == width &&
      other.edgeOffset == edgeOffset;
}

class ConservatoryPlantTile {
  const ConservatoryPlantTile({
    required this.id,
    required this.cell,
    required this.kind,
    required this.variant,
    required this.supportCell,
    required this.mask,
    this.runId,
    this.parentCell,
    this.childCells = const [],
    this.obstacleId,
    this.sourceSystemId,
    this.sourceProximityCell,
  });
  final String id;
  final Cell cell;
  final ConservatoryPlantKind kind;
  final int variant;

  /// Existing obstacle footing for a floor planter; existing structural wall
  /// for a trellis. No new solid cell is introduced by either presentation.
  final Cell supportCell;
  final int mask;
  final String? runId;
  final Cell? parentCell;
  final List<Cell> childCells;
  final String? obstacleId;

  /// Context only: this run stands near an existing environmental system.
  /// Its physical source is its own wall-mounted planting bracket.
  final String? sourceSystemId;
  final Cell? sourceProximityCell;
  bool get anchor =>
      kind == ConservatoryPlantKind.wallTrellis && parentCell == null;
  bool get terminal =>
      kind == ConservatoryPlantKind.wallTrellis && childCells.isEmpty;
  double get bodyInset => .0625;
  int get footprintColumns => 1;
  int get footprintRows => 1;
  List<ConservatoryPlantPort> get ports => [
    for (final direction in Direction.cardinals)
      if (mask & directionBit(direction) != 0)
        ConservatoryPlantPort(cell, direction),
  ];
  List<ConservatoryGlazingPort> get glazingPorts => [
    for (final direction in Direction.cardinals)
      if (mask & directionBit(direction) != 0) ...[
        ConservatoryGlazingPort(
          cell,
          direction,
          'conservatory-glazing-rail',
          .05,
          .1875,
        ),
        ConservatoryGlazingPort(
          cell,
          direction,
          'conservatory-glazing-rail',
          .05,
          .8125,
        ),
        ConservatoryGlazingPort(
          cell,
          direction,
          'conservatory-glass',
          .625,
          .5,
        ),
      ],
  ];
  Map<String, Object> toJson() => {
    'id': id,
    'cell': cell.toJson(),
    'kind': kind.name,
    'variant': variant,
    'supportCell': supportCell.toJson(),
    'mask': mask,
    'runId': ?runId,
    'parentCell': ?parentCell?.toJson(),
    'childCells': childCells.map((cell) => cell.toJson()).toList(),
    'obstacleId': ?obstacleId,
    'sourceSystemId': ?sourceSystemId,
    'sourceProximityCell': ?sourceProximityCell?.toJson(),
    'anchor': anchor,
    'terminal': terminal,
    'bodyInset': bodyInset,
    'footprint': [footprintColumns, footprintRows],
    'glazingPorts': [
      for (final port in glazingPorts)
        {
          'direction': port.direction.name,
          'profile': port.profile,
          'width': port.width,
          'edgeOffset': port.edgeOffset,
        },
    ],
  };
}

/// A reusable one-cell decorative plan over an authoritative generated grid.
/// The accepted branching seed remains available through [golden], while new
/// families use the same placement and endpoint rules through [generate].
class ConservatoryLayers {
  ConservatoryLayers._(this.location, this.planting, this.protectedCells);

  final GridLocation location;
  final List<ConservatoryPlantTile> planting;
  final Set<Cell> protectedCells;
  List<SystemTile> get irrigation => location.pipes;
  List<SystemTile> get roots => location.roots;
  List<InstalledFixture> get workstations => location.fixtures;
  Iterable<ConservatoryPlantTile> get wallPlanting =>
      planting.where((tile) => tile.kind == ConservatoryPlantKind.wallTrellis);
  Iterable<ConservatoryPlantTile> get floorPlanting =>
      planting.where((tile) => tile.kind == ConservatoryPlantKind.floorPlanter);

  factory ConservatoryLayers.golden() =>
      ConservatoryLayers.generate(family: LocationFamily.branching, seed: 41);

  factory ConservatoryLayers.generate({
    required LocationFamily family,
    int seed = 41,
  }) {
    final location = GridLocation.generate(family: family, seed: seed);
    final protected = <Cell>{
      ...location.reserved,
      for (final fixture in location.fixtures) fixture.approach,
      for (final fixture in location.fixtures) fixture.cell,
      for (final tile in [...location.pipes, ...location.roots]) tile.cell,
    };
    for (final door in location.doors) {
      final across =
          door.direction == Direction.east || door.direction == Direction.west
          ? Direction.south
          : Direction.east;
      for (final bank in [door.cellsA, door.cellsB]) {
        protected.addAll(bank);
        for (final cell in bank) {
          final low = cell.toward(opposite(across));
          final high = cell.toward(across);
          if (location.wall.contains(low)) protected.add(low);
          if (location.wall.contains(high)) protected.add(high);
        }
      }
    }
    final planting = <ConservatoryPlantTile>[];
    for (final obstacle in location.obstacles) {
      for (final cell in _ordered(obstacle.cells)) {
        planting.add(
          ConservatoryPlantTile(
            id: 'planter-${obstacle.id}',
            cell: cell,
            kind: ConservatoryPlantKind.floorPlanter,
            variant: _variant(cell),
            supportCell: cell,
            mask: 0,
            obstacleId: obstacle.id,
          ),
        );
      }
    }
    final available = location.wall.difference(protected);
    final systems = [...location.pipes, ...location.roots];
    var runIndex = 0;
    while (available.isNotEmpty) {
      final component = _component(available, _ordered(available).first);
      available.removeAll(component);
      // An isolated decorative wall square would read as an unrelated cutout.
      // Only connected runs with their own mounted source are included.
      if (component.length < 2) continue;
      final ordered = _ordered(component)
        ..sort((a, b) {
          final distance = _nearestDistance(
            a,
            systems,
          ).compareTo(_nearestDistance(b, systems));
          if (distance != 0) return distance;
          return a.y == b.y ? a.x.compareTo(b.x) : a.y.compareTo(b.y);
        });
      final anchor = ordered.first;
      final nearby = systems.toList()
        ..sort((a, b) {
          final distance = a.cell
              .distance(anchor)
              .compareTo(b.cell.distance(anchor));
          if (distance != 0) return distance;
          return a.cell.y == b.cell.y
              ? a.cell.x.compareTo(b.cell.x)
              : a.cell.y.compareTo(b.cell.y);
        });
      final parents = <Cell, Cell?>{anchor: null};
      final pending = Queue<Cell>()..add(anchor);
      while (pending.isNotEmpty) {
        final current = pending.removeFirst();
        for (final direction in Direction.cardinals) {
          final next = current.toward(direction);
          if (!component.contains(next) || parents.containsKey(next)) continue;
          parents[next] = current;
          pending.add(next);
        }
      }
      final runId = 'trellis-${runIndex++}';
      for (final cell in _ordered(component)) {
        final parent = parents[cell];
        final children = _ordered(
          parents.keys.where((candidate) => parents[candidate] == cell),
        );
        var mask = 0;
        for (final neighbour in [?parent, ...children]) {
          mask |= directionBit(directionBetween(cell, neighbour));
        }
        planting.add(
          ConservatoryPlantTile(
            id: '$runId-${cell.x}-${cell.y}',
            cell: cell,
            kind: ConservatoryPlantKind.wallTrellis,
            variant: _variant(cell),
            supportCell: cell,
            mask: mask,
            runId: runId,
            parentCell: parent,
            childCells: children,
            sourceSystemId: nearby.first.systemId,
            sourceProximityCell: nearby.first.cell,
          ),
        );
      }
    }
    final result = ConservatoryLayers._(location, planting, protected);
    if (result.diagnostics.isNotEmpty) {
      throw StateError(
        'Rejected conservatory layers: ${result.diagnostics.join('; ')}',
      );
    }
    return result;
  }

  List<String> get diagnostics {
    final errors = <String>[];
    final byCell = {for (final tile in planting) tile.cell: tile};
    if (byCell.length != planting.length) {
      errors.add('Overlapping decorative tiles');
    }
    for (final tile in planting) {
      if (tile.cell.x < 0 ||
          tile.cell.x >= location.columns ||
          tile.cell.y < 0 ||
          tile.cell.y >= location.rows) {
        errors.add('${tile.id} lies outside the grid');
      }
      if (protectedCells.contains(tile.cell) ||
          location.walk.contains(tile.cell)) {
        errors.add('${tile.id} obscures a protected cell');
      }
      if (tile.kind == ConservatoryPlantKind.floorPlanter) {
        if (!location.obstacles.any(
          (obstacle) =>
              obstacle.id == tile.obstacleId &&
              obstacle.cells.contains(tile.cell),
        )) {
          errors.add('${tile.id} has no existing obstacle footing');
        }
      } else {
        if (tile.supportCell != tile.cell ||
            !location.wall.contains(tile.supportCell)) {
          errors.add('${tile.id} has no structural wall support');
        }
        if (tile.parentCell != null &&
            byCell[tile.parentCell]?.childCells.contains(tile.cell) != true) {
          errors.add('${tile.id} has a nonreciprocal parent');
        }
        for (final port in tile.ports) {
          final mate = byCell[port.mateCell];
          if (mate == null ||
              mate.runId != tile.runId ||
              !mate.ports.any(port.compatibleWith)) {
            errors.add('${tile.id} has an unmatched trellis port');
          }
        }
        for (final port in tile.glazingPorts) {
          final mate = byCell[port.mateCell];
          if (mate == null ||
              mate.runId != tile.runId ||
              !mate.glazingPorts.any(port.compatibleWith)) {
            errors.add('${tile.id} has an unmatched glazing port');
          }
        }
        final seen = <Cell>{};
        var ancestor = tile;
        while (ancestor.parentCell != null && seen.add(ancestor.cell)) {
          final parent = byCell[ancestor.parentCell];
          if (parent == null) break;
          ancestor = parent;
        }
        if (!ancestor.anchor) {
          errors.add('${tile.id} is not connected to a planting anchor');
        }
      }
    }
    return errors;
  }

  Map<String, Object> toJson() => {
    'slice': 'buried-conservatory-${location.family.name}-${location.seed}',
    'family': location.family.name,
    'seed': location.seed,
    'planting': planting.map((tile) => tile.toJson()).toList(),
    'protectedCells': _ordered(protectedCells)
        .map((cell) => cell.toJson())
        .toList(),
    'diagnostics': diagnostics,
  };
}

int _nearestDistance(Cell cell, List<SystemTile> systems) => systems
    .map((tile) => tile.cell.distance(cell))
    .reduce((a, b) => a < b ? a : b);
int _variant(Cell cell) => ((cell.x * 31 + cell.y * 17) ^ (cell.x >> 1)) % 3;
List<Cell> _ordered(Iterable<Cell> cells) =>
    cells.toList()
      ..sort((a, b) => a.y == b.y ? a.x.compareTo(b.x) : a.y.compareTo(b.y));
Set<Cell> _component(Set<Cell> cells, Cell start) {
  final seen = <Cell>{start};
  final pending = Queue<Cell>()..add(start);
  while (pending.isNotEmpty) {
    final current = pending.removeFirst();
    for (final direction in Direction.cardinals) {
      final next = current.toward(direction);
      if (cells.contains(next) && seen.add(next)) pending.add(next);
    }
  }
  return seen;
}
