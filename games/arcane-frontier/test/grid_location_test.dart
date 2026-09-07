import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';

import 'package:arcane_frontier/location_framework/grid_location.dart';

void main() {
  group('topology first module realization', () {
    for (final family in LocationFamily.values) {
      test(
        '${family.name}: fifty seeds preserve topology, circulation and mounts',
        () {
          for (var seed = 0; seed < 50; seed++) {
            final location = GridLocation.generate(family: family, seed: seed);
            final context = '${family.name} seed $seed';
            expect(location.diagnostics, isEmpty, reason: context);
            expect(location.columns, 23);
            expect(location.rows, 30);
            expect(location.modules.length, location.graph.nodes.length);
            expect(location.doors.length, location.graph.edges.length);
            expect(
              location.graph.cycleRank,
              family == LocationFamily.loop ? 1 : 0,
            );
            if (family == LocationFamily.branching) {
              expect(
                location.graph.nodes.any(
                  (node) => location.graph.degree(node.id) >= 3,
                ),
                isTrue,
              );
            }
            if (family == LocationFamily.spine) {
              expect(location.graph.backbone, hasLength(4));
              expect(
                location.graph.nodes.where((node) => node.role == 'alcove'),
                hasLength(3),
              );
              for (var i = 1; i < location.graph.backbone.length; i++) {
                expect(
                  location.graph.neighbours(location.graph.backbone[i - 1]),
                  contains(location.graph.backbone[i]),
                );
              }
            }
            final reached = location.floodFill();
            expect(reached, unorderedEquals(location.walk), reason: context);
            expect(
              location.walk.containsAll(location.reserved),
              isTrue,
              reason: context,
            );
            expect(
              location.path(location.entry, location.exit).first,
              location.entry,
            );
            expect(
              location.path(location.entry, location.exit).last,
              location.exit,
            );
            expect(location.floor.intersection(location.wall), isEmpty);
            _expectNoAccidentalWallPockets(location);
            expect(location.collision.intersection(location.walk), isEmpty);
            expect(location.fixtures, hasLength(2), reason: context);
            for (final fixture in location.fixtures) {
              expect(reached, contains(fixture.approach), reason: context);
              expect(location.walk, isNot(contains(fixture.cell)));
              expect(fixture.mount.toward(fixture.direction), fixture.cell);
              expect(fixture.cell.distance(fixture.approach), 1);
              final pipe = location.pipes.singleWhere(
                (tile) => tile.fixtureId == fixture.id,
              );
              expect(pipe.cell, fixture.mount);
              expect(pipe.endpoint, SystemEndpoint.fixture);
              expect(pipe.mask & directionBit(fixture.direction), isNot(0));
            }
            for (final obstacle in location.obstacles) {
              expect(obstacle.cells.intersection(location.reserved), isEmpty);
              expect(obstacle.cells.intersection(reached), isEmpty);
              expect(
                obstacle.cells.any(
                  (cell) => location.fixtures.any(
                    (fixture) => fixture.approach == cell,
                  ),
                ),
                isFalse,
              );
            }
            expect(location.obstacles, isNotEmpty, reason: context);
            expect(location.rejectedObstacles, greaterThan(0));
            _expectExactGraphAdjacency(location);
            _expectSocketSeams(location);
            _expectMasks(location.floorTiles, location.floor);
            _expectMasks(location.wallTiles, location.wall);
            for (final system in [location.pipes, location.roots]) {
              _expectSystemPorts(location, system);
            }
          }
        },
      );
    }
  });

  test(
    'generation is deterministic including graph, obstacles and tile variants',
    () {
      for (final family in LocationFamily.values) {
        final a = GridLocation.generate(family: family, seed: 41);
        final b = GridLocation.generate(family: family, seed: 41);
        expect(jsonEncode(a.toJson()), jsonEncode(b.toJson()));
        final mirrored = GridLocation.generate(family: family, seed: 42);
        expect(jsonEncode(a.toJson()), isNot(jsonEncode(mirrored.toJson())));
        expect(
          a.graph.edges.map((edge) => edge.id),
          orderedEquals(mirrored.graph.edges.map((edge) => edge.id)),
        );
      }
    },
  );

  test('loop shoulder infill closes the two rejected holes and retains the courtyard', () {
    final location = GridLocation.generate(
      family: LocationFamily.loop,
      seed: 41,
    );
    expect(
      location.wallInfill,
      unorderedEquals([const Cell(8, 21), const Cell(14, 21)]),
    );
    expect(location.wall, containsAll(location.wallInfill));
    expect(location.floor.intersection(location.wallInfill), isEmpty);
    expect(location.walk.intersection(location.wallInfill), isEmpty);
    expect(location.collision, containsAll(location.wallInfill));
    final courtyard = _voidComponent(location, const Cell(11, 11));
    expect(
      courtyard,
      hasLength(77),
      reason: 'The intended central courtyard is preserved exactly',
    );
    expect(
      courtyard.any(
        (cell) => cell.x == 0 || cell.x == 22 || cell.y == 0 || cell.y == 29,
      ),
      isFalse,
    );
    expect(
      location.floor,
      unorderedEquals(
        location.modules.expand((module) => module.floorCells).toSet(),
      ),
    );
  });

  test('obstacles reject route, approaches, existing blockers and outside cells without mutation', () {
    final location = GridLocation.generate(family: LocationFamily.branching);
    final before = jsonEncode(location.toJson());
    expect(location.canPlaceObstacle({location.entry}), isFalse);
    expect(location.canPlaceObstacle({location.exit}), isFalse);
    expect(location.canPlaceObstacle(location.reserved), isFalse);
    expect(
      location.canPlaceObstacle({location.fixtures.first.approach}),
      isFalse,
    );
    expect(location.canPlaceObstacle({location.fixtures.first.cell}), isFalse);
    expect(location.canPlaceObstacle(location.obstacles.first.cells), isFalse);
    expect(location.canPlaceObstacle({const Cell(-1, -1)}), isFalse);
    expect(location.canPlaceObstacle({}), isFalse);
    expect(jsonEncode(location.toJson()), before);
  });

  test('obstacle placement rejects an isolated walkable pocket even outside reserved circulation', () {
    var demonstrated = false;
    for (var seed = 0; seed < 20 && !demonstrated; seed++) {
      final location = GridLocation.generate(
        family: LocationFamily.branching,
        seed: seed,
      );
      final approaches = location.fixtures
          .map((fixture) => fixture.approach)
          .toSet();
      for (final pocket in location.walk.difference(location.reserved)) {
        if (approaches.contains(pocket)) continue;
        final ring = Direction.cardinals
            .map(pocket.toward)
            .where(location.walk.contains)
            .toSet();
        if (ring.isEmpty ||
            ring.any(
              (cell) =>
                  location.reserved.contains(cell) || approaches.contains(cell),
            )) {
          continue;
        }
        expect(
          location.canPlaceObstacle(ring),
          isFalse,
          reason:
              'Blocking $ring isolates $pocket although neither occupies the reserved route',
        );
        demonstrated = true;
        break;
      }
    }
    expect(
      demonstrated,
      isTrue,
      reason: 'The test must exercise flood-fill rejection independently of route overlap',
    );
  });

  test('every allowed tile seam is reciprocal and every open/closed mismatch is rejected', () {
    final allowed = TileConnections.allAllowedSeamPairs;
    expect(allowed, hasLength(512));
    expect(allowed.where((pair) => pair.connected), hasLength(256));
    for (final direction in Direction.cardinals) {
      for (final a in TileConnections.masks) {
        for (final b in TileConnections.masks) {
          final aOpen = a & directionBit(direction) != 0;
          final bOpen = b & directionBit(opposite(direction)) != 0;
          expect(TileConnections.canJoin(a, b, direction), aOpen == bOpen);
          expect(
            TileConnections.canJoin(a, b, direction),
            TileConnections.canJoin(b, a, opposite(direction)),
          );
          final enumerated = allowed.where(
            (pair) => pair.a == a && pair.b == b && pair.direction == direction,
          );
          expect(enumerated.length, aOpen == bOpen ? 1 : 0);
        }
      }
    }
  });

  test(
    'module socket rejects opposite profile alignment at a displaced edge',
    () {
      final a = ModuleSocket('a', Direction.east, [
        const Cell(6, 2),
        const Cell(6, 3),
        const Cell(6, 4),
      ]);
      final b = ModuleSocket('b', Direction.west, [
        const Cell(7, 2),
        const Cell(7, 3),
        const Cell(7, 4),
      ]);
      final displaced = ModuleSocket('c', Direction.west, [
        const Cell(7, 3),
        const Cell(7, 4),
        const Cell(7, 5),
      ]);
      expect(a.compatibleWith(b), isTrue);
      expect(b.compatibleWith(a), isTrue);
      expect(a.compatibleWith(displaced), isFalse);
      expect(
        a.compatibleWith(ModuleSocket('d', Direction.east, b.cells)),
        isFalse,
      );
      for (final cells in <List<Cell>>[
        [],
        [const Cell(7, 2)],
        [const Cell(7, 2), const Cell(7, 2), const Cell(7, 3)],
        [const Cell(7, 2), const Cell(7, 3), const Cell(7, 5)],
      ]) {
        final malformed = ModuleSocket('malformed', Direction.west, cells);
        expect(malformed.isWellFormed, isFalse);
        expect(malformed.compatibleWith(a), isFalse);
        expect(a.compatibleWith(malformed), isFalse);
      }
      expect(
        ModuleSocket('diagonal', Direction.northEast, b.cells).isWellFormed,
        isFalse,
      );
    },
  );

  test('typed kit exhausts all profiles and cosmetic variants and rejects incompatible endpoints', () {
    final pairs = TileConnections.allAllowedKitSeamPairs;
    expect(pairs, hasLength(8192));
    for (final pair in pairs) {
      final a = GridTile(
        const Cell(0, 0),
        pair.seam.a,
        pair.variantA,
        profile: pair.profile,
      );
      final b = GridTile(
        const Cell(0, 0).toward(pair.seam.direction),
        pair.seam.b,
        pair.variantB,
        profile: pair.profile,
      );
      expect(TileConnections.canJoinTiles(a, b, pair.seam.direction), isTrue);
    }
    for (final a in TileProfile.values) {
      for (final b in TileProfile.values) {
        expect(
          TileConnections.canJoinTiles(
            GridTile(const Cell(0, 0), 2, 0, profile: a),
            GridTile(const Cell(1, 0), 8, 1, profile: b),
            Direction.east,
          ),
          a == b,
        );
      }
    }
    final pipe = TilePort.forProfile(TileProfile.pipe);
    expect(
      pipe.compatibleWith(const TilePort(TileProfile.pipe, .20, .35)),
      isFalse,
    );
    expect(
      pipe.compatibleWith(const TilePort(TileProfile.pipe, .18, .5)),
      isFalse,
    );
    expect(pipe.compatibleWith(TilePort.forProfile(TileProfile.root)), isFalse);
  });
}

void _expectExactGraphAdjacency(GridLocation location) {
  final owner = {
    for (final module in location.modules)
      for (final cell in module.floorCells) cell: module.id,
  };
  final observed = <String>{};
  for (final cell in location.floor) {
    for (final direction in Direction.cardinals) {
      final other = owner[cell.toward(direction)];
      if (other != null && other != owner[cell]) {
        observed.add(([owner[cell]!, other]..sort()).join('--'));
      }
    }
  }
  expect(
    observed,
    unorderedEquals(location.graph.edges.map((edge) => edge.id)),
    reason:
        'Nearby macro modules must not acquire unplanned walkable connections',
  );
}

Set<Cell> _voidComponent(GridLocation location, Cell start) {
  bool isVoid(Cell cell) =>
      cell.x >= 0 &&
      cell.x < location.columns &&
      cell.y >= 0 &&
      cell.y < location.rows &&
      !location.floor.contains(cell) &&
      !location.wall.contains(cell);
  final seen = <Cell>{};
  if (!isVoid(start)) return seen;
  final pending = <Cell>[start];
  seen.add(start);
  while (pending.isNotEmpty) {
    final current = pending.removeLast();
    for (final direction in Direction.cardinals) {
      final next = current.toward(direction);
      if (isVoid(next) && seen.add(next)) pending.add(next);
    }
  }
  return seen;
}

void _expectNoAccidentalWallPockets(GridLocation location) {
  final checked = <Cell>{};
  for (var y = 0; y < location.rows; y++) {
    for (var x = 0; x < location.columns; x++) {
      final cell = Cell(x, y);
      if (checked.contains(cell) ||
          location.floor.contains(cell) ||
          location.wall.contains(cell)) {
        continue;
      }
      final component = _voidComponent(location, cell);
      checked.addAll(component);
      final exterior = component.any(
        (cell) =>
            cell.x == 0 ||
            cell.x == location.columns - 1 ||
            cell.y == 0 ||
            cell.y == location.rows - 1,
      );
      expect(
        exterior || component.length > 1,
        isTrue,
        reason:
            '${location.family.name}/${location.seed} accidental enclosed single-cell hole: $component',
      );
    }
  }
  expect(
    location.wallInfill.length,
    location.family == LocationFamily.loop ? 2 : 0,
  );
}

void _expectSocketSeams(GridLocation location) {
  final modules = {for (final module in location.modules) module.id: module};
  for (final door in location.doors) {
    final a = modules[door.a]!.sockets.singleWhere(
      (socket) => socket.direction == door.direction,
    );
    final b = modules[door.b]!.sockets.singleWhere(
      (socket) => socket.direction == opposite(door.direction),
    );
    expect(a.compatibleWith(b), isTrue);
    expect(a.width, 3);
    expect(door.cellsA, unorderedEquals(a.cells));
    expect(door.cellsB, unorderedEquals(b.cells));
    for (final bank in [door.cellsA, door.cellsB]) {
      final horizontalPassage =
          door.direction == Direction.east || door.direction == Direction.west;
      final sorted = bank.toList()
        ..sort(
          (a, b) => horizontalPassage ? a.y.compareTo(b.y) : a.x.compareTo(b.x),
        );
      final lowSupport = sorted.first.toward(
        horizontalPassage ? Direction.north : Direction.west,
      );
      final highSupport = sorted.last.toward(
        horizontalPassage ? Direction.south : Direction.east,
      );
      expect(
        location.wall,
        contains(lowSupport),
        reason: '${door.id} lower jamb must mount in wall',
      );
      expect(
        location.wall,
        contains(highSupport),
        reason: '${door.id} upper jamb must mount in wall',
      );
      expect(location.walk, isNot(contains(lowSupport)));
      expect(location.walk, isNot(contains(highSupport)));
    }
    for (final cell in a.cells) {
      expect(location.walk, contains(cell));
      expect(location.walk, contains(cell.toward(a.direction)));
      expect(location.reserved, contains(cell));
    }
  }
  for (final module in location.modules) {
    for (final direction in Direction.cardinals) {
      final edgeCells = module.floorCells.where(
        (cell) => switch (direction) {
          Direction.north => cell.y == module.origin.y,
          Direction.east => cell.x == module.origin.x + 6,
          Direction.south => cell.y == module.origin.y + 6,
          Direction.west => cell.x == module.origin.x,
          _ => false,
        },
      );
      expect(
        edgeCells.length,
        module.socketMask & directionBit(direction) != 0 ? 3 : 0,
      );
    }
  }
}

void _expectMasks(List<GridTile> tiles, Set<Cell> cells) {
  expect(tiles.map((tile) => tile.cell), unorderedEquals(cells));
  final byCell = {for (final tile in tiles) tile.cell: tile};
  for (final tile in tiles) {
    expect(tile.variant, inInclusiveRange(0, 1));
    expect(tile.mask, TileConnections.maskFor(tile.cell, cells));
    for (final direction in Direction.cardinals) {
      final neighbour = byCell[tile.cell.toward(direction)];
      if (neighbour != null) {
        expect(
          TileConnections.canJoin(tile.mask, neighbour.mask, direction),
          isTrue,
        );
      }
    }
  }
}

void _expectSystemPorts(GridLocation location, List<SystemTile> tiles) {
  expect(tiles, isNotEmpty);
  expect(
    tiles.where((tile) => tile.endpoint == SystemEndpoint.source),
    hasLength(1),
  );
  final byCell = {for (final tile in tiles) tile.cell: tile};
  for (final tile in tiles) {
    expect(location.wall, contains(tile.cell));
    for (final direction in Direction.cardinals) {
      if (tile.mask & directionBit(direction) == 0) continue;
      final neighbour = byCell[tile.cell.toward(direction)];
      final attached = location.fixtures.where(
        (fixture) =>
            fixture.id == tile.fixtureId &&
            fixture.direction == direction &&
            fixture.cell == tile.cell.toward(direction),
      );
      expect(
        neighbour != null || attached.length == 1,
        isTrue,
        reason:
            '${tile.systemId} ${tile.cell} ${direction.name} must have a physical endpoint',
      );
      if (neighbour != null) {
        expect(neighbour.mask & directionBit(opposite(direction)), isNot(0));
      }
    }
    final degree = Direction.cardinals
        .where((direction) => tile.mask & directionBit(direction) != 0)
        .length;
    if (degree == 1) expect(tile.endpoint, isNot(SystemEndpoint.none));
    if (tile.endpoint == SystemEndpoint.cap) expect(degree, 1);
    if (tile.endpoint == SystemEndpoint.fixture) {
      final fixture = location.fixtures.singleWhere(
        (fixture) => fixture.id == tile.fixtureId,
      );
      expect(fixture.port.compatibleWith(tile.port), isTrue);
      expect(fixture.systemId, tile.systemId);
      expect(fixture.mount, tile.cell);
    }
  }
  expect(
    location.pipes
        .map((tile) => tile.cell)
        .toSet()
        .intersection(location.roots.map((tile) => tile.cell).toSet()),
    isEmpty,
  );
}
