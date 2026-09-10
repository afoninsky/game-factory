import 'dart:convert';
import 'dart:io';

import 'package:arcane_frontier/location_framework/conservatory_layers.dart';
import 'package:arcane_frontier/location_framework/grid_location.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('shared conservatory planner realizes every topology family', () {
    final signatures = <String>{};
    for (final family in LocationFamily.values) {
      final layers = ConservatoryLayers.generate(family: family, seed: 41);
      final location = layers.location;
      final context = family.name;
      expect(layers.diagnostics, isEmpty, reason: context);
      expect(location.diagnostics, isEmpty, reason: context);
      expect(location.floodFill(), unorderedEquals(location.walk));
      expect(location.path(location.entry, location.exit), isNotEmpty);
      expect(
        location.fixtures.every(
          (fixture) =>
              location.path(location.entry, fixture.approach).isNotEmpty,
        ),
        isTrue,
        reason: context,
      );
      expect(layers.floorPlanting.length, location.obstacles.length);
      expect(layers.wallPlanting.length, greaterThanOrEqualTo(2));
      expect(
        layers.wallPlanting.map((tile) => tile.runId).toSet().length,
        greaterThanOrEqualTo(1),
      );
      expect(layers.toJson()['family'], family.name);
      expect(layers.toJson()['slice'], 'buried-conservatory-${family.name}-41');
      signatures.add(
        jsonEncode({
          'graph': location.graph.toJson(),
          'walk': location.walk.map((cell) => cell.toJson()).toList(),
          'objects': layers.planting.map((tile) => tile.toJson()).toList(),
        }),
      );
    }
    expect(signatures, hasLength(LocationFamily.values.length));
  });

  test(
    'shared decorative planning is deterministic across families and seeds',
    () {
      for (final family in LocationFamily.values) {
        for (final seed in [17, 41, 82]) {
          final a = ConservatoryLayers.generate(family: family, seed: seed);
          final b = ConservatoryLayers.generate(family: family, seed: seed);
          expect(jsonEncode(a.toJson()), jsonEncode(b.toJson()));
        }
      }
    },
  );

  test(
    'golden conservatory preserves the accepted neutral gameplay grid exactly',
    () {
      final accepted = jsonDecode(
        File('docs/evidence/neutral-grid/branching-grid.json')
            .readAsStringSync(),
      ) as Map<String, dynamic>;
      final layers = ConservatoryLayers.golden();
      final actual = layers.location.toJson();
      for (final field in [
        'family',
        'seed',
        'columns',
        'rows',
        'graph',
        'modules',
        'floor',
        'wall',
        'wallInfill',
        'reserved',
        'walk',
        'collision',
        'obstacles',
        'fixtures',
        'doors',
        'pipes',
        'roots',
        'entry',
        'exit',
      ]) {
        expect(
          actual[field],
          equals(accepted[field]),
          reason:
              '$field must stay identical to the accepted branching41 slice',
        );
      }
      expect(layers.irrigation, same(layers.location.pipes));
      expect(layers.roots, same(layers.location.roots));
      expect(layers.workstations, same(layers.location.fixtures));
      expect(
        layers.location.floodFill(),
        unorderedEquals(layers.location.walk),
      );
    },
  );

  test('all planting remains one cell and clear of paths, approaches, installed systems and door jambs', () {
    final layers = ConservatoryLayers.golden();
    final location = layers.location;
    expect(layers.diagnostics, isEmpty);
    expect(
      layers.planting.map((tile) => tile.cell).toSet().length,
      layers.planting.length,
    );
    expect(
      layers.wallPlanting.length,
      greaterThanOrEqualTo(30),
      reason: 'The slice has connected perimeter planting, not a few isolated props',
    );
    final protected = <Cell>{
      ...location.reserved,
      for (final fixture in location.fixtures) fixture.cell,
      for (final fixture in location.fixtures) fixture.approach,
      for (final tile in [...location.pipes, ...location.roots]) tile.cell,
    };
    for (final door in location.doors) {
      final horizontal =
          door.direction == Direction.east || door.direction == Direction.west;
      for (final bank in [door.cellsA, door.cellsB]) {
        final ordered = bank.toList()
          ..sort(
            (a, b) => horizontal ? a.y.compareTo(b.y) : a.x.compareTo(b.x),
          );
        protected.addAll(bank);
        protected.add(
          ordered.first.toward(horizontal ? Direction.north : Direction.west),
        );
        protected.add(
          ordered.last.toward(horizontal ? Direction.south : Direction.east),
        );
      }
    }
    expect(layers.protectedCells, containsAll(protected));
    for (final tile in layers.planting) {
      expect(tile.footprintColumns, 1);
      expect(tile.footprintRows, 1);
      expect(tile.bodyInset, inInclusiveRange(.05, .45));
      expect(tile.cell.x, inInclusiveRange(0, location.columns - 1));
      expect(tile.cell.y, inInclusiveRange(0, location.rows - 1));
      expect(tile.variant, inInclusiveRange(0, 2));
      expect(protected, isNot(contains(tile.cell)));
      expect(location.walk, isNot(contains(tile.cell)));
      expect(location.collision, contains(tile.cell));
      expect(tile.supportCell, tile.cell);
      if (tile.kind == ConservatoryPlantKind.floorPlanter) {
        expect(
          location.obstacles
              .where((obstacle) => obstacle.id == tile.obstacleId)
              .single
              .cells,
          contains(tile.cell),
        );
        expect(tile.ports, isEmpty);
      } else {
        expect(location.wall, contains(tile.supportCell));
      }
    }
    expect(
      layers.floorPlanting.map((tile) => tile.cell),
      unorderedEquals(location.obstacles.expand((obstacle) => obstacle.cells)),
    );
    for (final fixture in layers.workstations) {
      expect(location.path(location.entry, fixture.approach), isNotEmpty);
    }
  });

  test('wall trellises have reciprocal typed ports and every branch reaches its own supported anchor', () {
    final layers = ConservatoryLayers.golden();
    final tiles = {for (final tile in layers.wallPlanting) tile.cell: tile};
    expect(
      tiles,
      hasLength(50),
      reason:
          'Glazing uses exactly the original fifty supported planting cells',
    );
    final runIds = tiles.values.map((tile) => tile.runId).toSet();
    expect(runIds.length, greaterThanOrEqualTo(3));
    for (final runId in runIds) {
      final run = tiles.values.where((tile) => tile.runId == runId).toList();
      expect(run.length, greaterThanOrEqualTo(2));
      expect(run.where((tile) => tile.anchor), hasLength(1));
      expect(run.where((tile) => tile.terminal), isNotEmpty);
      for (final tile in run) {
        var current = tile;
        final seen = <Cell>{};
        while (current.parentCell != null) {
          expect(
            seen.add(current.cell),
            isTrue,
            reason: 'Trellis support graph cannot contain a cycle',
          );
          final parent = tiles[current.parentCell]!;
          expect(parent.childCells, contains(current.cell));
          expect(parent.cell.distance(current.cell), 1);
          expect(parent.runId, tile.runId);
          current = parent;
        }
        expect(current.anchor, isTrue);
        expect(layers.location.wall, contains(current.supportCell));
        final expected = <Cell>{?tile.parentCell, ...tile.childCells};
        expect(
          tile.ports.map((port) => port.mateCell),
          unorderedEquals(expected),
        );
        for (final port in tile.ports) {
          expect(port.profile, 'conservatory-trellis');
          expect(port.width, .10);
          expect(port.edgeOffset, .5);
          expect(
            tiles[port.mateCell]!.ports.where(port.compatibleWith),
            hasLength(1),
          );
        }
        expect(tile.glazingPorts, hasLength(tile.ports.length * 3));
        for (final port in tile.glazingPorts) {
          final oppositePorts = tiles[port.mateCell]!.glazingPorts.where(
            port.compatibleWith,
          );
          expect(oppositePorts, hasLength(1));
          expect(
            oppositePorts.single.edgeOffset,
            port.edgeOffset,
            reason: 'Opposite edges use the same global transverse coordinate',
          );
          if (port.profile == 'conservatory-glazing-rail') {
            expect(port.width, .05);
            expect([.1875, .8125], contains(port.edgeOffset));
          } else {
            expect(port.profile, 'conservatory-glass');
            expect(port.width, .625);
            expect(port.edgeOffset, .5);
          }
        }
        final sources = [...layers.irrigation, ...layers.roots].where(
          (source) =>
              source.cell == tile.sourceProximityCell &&
              source.systemId == tile.sourceSystemId,
        );
        expect(sources, hasLength(1));
        // The nearby source is contextual, not an invented pipe/root port.
        expect(
          tile.ports.any((port) => port.mateCell == tile.sourceProximityCell),
          isFalse,
        );
      }
    }
  });

  test('decorative plan is deterministic', () {
    expect(
      jsonEncode(ConservatoryLayers.golden().toJson()),
      jsonEncode(ConservatoryLayers.golden().toJson()),
    );
  });
}
