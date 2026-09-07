import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../../tool/world_research/model.dart';

typedef Cell = (int, int);
Cell cell(Object? value) {
  final list = value! as List;
  return (list[0] as int, list[1] as int);
}

Object? mirror(Object? value, int width, [String key = '']) {
  if (key == 'grid') {
    return (value! as List)
        .map((row) => (row as String).split('').reversed.join())
        .toList();
  }
  if (value is Map) {
    return value.map(
      (key, item) => MapEntry(key, mirror(item, width, key as String)),
    );
  }
  if (value is List) {
    if (value.length == 2 && value.every((v) => v is int)) {
      return [width - 1 - (value[0] as int), value[1]];
    }
    return value.map((v) => mirror(v, width)).toList();
  }
  return value;
}

Set<Cell> coordinates(Object? value) {
  if (value is Map) return value.values.expand(coordinates).toSet();
  if (value is List) {
    if (value.length == 2 && value.every((v) => v is int)) return {cell(value)};
    return value.expand(coordinates).toSet();
  }
  return {};
}

Set<Cell> flood(Cell start, List<String> grid, Set<Cell> blocked) {
  final seen = <Cell>{};
  final queue = [start];
  for (var i = 0; i < queue.length; i++) {
    final p = queue[i];
    if (p.$1 < 0 ||
        p.$1 >= grid.first.length ||
        p.$2 < 0 ||
        p.$2 >= grid.length ||
        grid[p.$2][p.$1] == '#' ||
        blocked.contains(p) ||
        !seen.add(p)) {
      continue;
    }
    queue.addAll([
      (p.$1, p.$2 - 1),
      (p.$1 + 1, p.$2),
      (p.$1, p.$2 + 1),
      (p.$1 - 1, p.$2),
    ]);
  }
  return seen;
}

void main() {
  test('authored W2 manifests preserve identity, dry access and both transforms', () {
    final fixture = jsonDecode(
      File('docs/research/world-w2/slice-fixtures.json').readAsStringSync(),
    ) as Map;
    final ids = <String>{};
    final definitions = <String, Map>{};
    void register(Object? value) {
      if (value is Map) {
        if (value['id'] is String) {
          final id = value['id'] as String;
          expect(ids.add(id), isTrue, reason: 'duplicate defined ID: $id');
          definitions[id] = value;
        }
        value.values.forEach(register);
      } else if (value is List) {
        value.forEach(register);
      }
    }

    register(fixture);
    expect(
      ids.add((fixture['refuge'] as Map)['recoveryInstrument'] as String),
      isTrue,
    );
    final sites = fixture['sites'] as List;
    expect(sites, hasLength(2));
    final actors = sites
        .expand((s) => (s as Map)['actors'] as List)
        .cast<Map>()
        .toList();
    expect(actors, hasLength(6));
    expect(fixture['actorOrder'], unorderedEquals(actors.map((a) => a['id'])));
    expect((fixture['actorOrder'] as List).toSet(), hasLength(6));
    for (final actor in actors) {
      expect(definitions.containsKey(actor['protectedId']), isTrue);
      expect(factionIds, contains(actor['faction']));
    }
    for (final attached in fixture['attachedObjects'] as List) {
      final object = attached as Map;
      expect(actors.any((a) => a['id'] == object['carrierId']), isTrue);
      expect(actors.any((a) => a['id'] == object['ownerId']), isTrue);
      final site = sites.cast<Map>().firstWhere(
        (s) => s['id'] == object['physicalSite'],
      );
      expect(
        (site['actors'] as List).any(
          (a) => (a as Map)['id'] == object['carrierId'],
        ),
        isTrue,
      );
      expect(object['loose'], isFalse);
    }
    final histories = fixture['historyFamilies'] as List;
    expect(histories, hasLength(3));
    for (final history in histories.cast<Map>()) {
      expect(history['historicalMode'], isNot(history['startingMode']));
      expect(['leftOnly', 'rightOnly'], contains(history['startingMode']));
      expect(['leftOnly', 'rightOnly'], contains(history['historicalMode']));
    }
    expect(fixture['transforms'], ['identity', 'mirror-horizontal']);
    final cases = <Map<String, Object?>>[];
    for (final original in sites.cast<Map>()) {
      final originalGrid = (original['grid'] as List).cast<String>();
      final width = originalGrid.first.length;
      expect(
        stableJson(mirror(mirror(original, width), width)),
        stableJson(original),
      );
      for (final transform in fixture['transforms'] as List) {
        final site = transform == 'identity'
            ? original
            : mirror(original, width) as Map;
        final grid = (site['grid'] as List).cast<String>();
        expect(grid, hasLength(10));
        expect(grid.every((row) => row.length == 12), isTrue);
        for (final p in coordinates(site)) {
          expect(p.$1, inInclusiveRange(0, width - 1));
          expect(p.$2, inInclusiveRange(0, grid.length - 1));
        }
        final objects = (site['objects'] as List).cast<Map>().toList();
        final inhabitants = (site['actors'] as List).cast<Map>().toList();
        final solids = objects
            .where((o) => o['solid'] == true)
            .map((o) => cell(o['cell']))
            .toSet();
        final occupied = inhabitants.map((a) => cell(a['cell'])).toSet();
        expect(occupied, hasLength(3));
        for (final p in occupied) {
          expect(grid[p.$2][p.$1], '.');
          expect(solids, isNot(contains(p)));
        }
        final walkway = (site['serviceWalkway'] as List).map(cell).toSet();
        for (final actor in inhabitants) {
          expect(
            (actor['territory'] as List)
                .map(cell)
                .toSet()
                .intersection(walkway),
            isEmpty,
          );
          expect(walkway, isNot(contains(cell(actor['home']))));
        }
        final wet = (site['initialTerrain'] as List)
            .cast<Map>()
            .where((o) => ['water', 'ice'].contains(o['terrain']))
            .map((o) => cell(o['cell']))
            .toSet();
        if (site['basins'] case final Map basins) {
          expect(basins.keys, unorderedEquals(waterSlotIds));
          expect(basins.values.map(cell).toSet(), hasLength(4));
          wet.addAll(basins.values.map(cell));
          final hydraulic = site['hydraulicModes'] as Map;
          expect(hydraulic.keys, unorderedEquals(modes));
          for (final mode in hydraulic.values.cast<List>()) {
            expect(mode, hasLength(2));
            expect(mode.toSet(), hasLength(2));
            expect(mode.every(basins.containsKey), isTrue);
          }
        }
        final blocked = {...solids, ...occupied, ...wet};
        final entry = cell(site['entry']);
        final reachable = flood(entry, grid, blocked);
        expect(reachable, contains(cell(site['exit'])));
        final routes = site.entries.where(
          (e) => (e.key as String).startsWith('dryRoute'),
        );
        for (final route in [
          site['serviceWalkway'],
          ...routes.map((e) => e.value),
        ]) {
          final cells = (route as List).map(cell).toList();
          expect(cells.first, entry);
          for (var i = 0; i < cells.length; i++) {
            final p = cells[i];
            expect(grid[p.$2][p.$1], '.');
            expect(blocked, isNot(contains(p)));
            if (i > 0) {
              expect(
                (p.$1 - cells[i - 1].$1).abs() + (p.$2 - cells[i - 1].$2).abs(),
                1,
              );
            }
          }
        }
        final required = objects.where(
          (o) => o['kind'] == 'ceramic-record' || o['id'] == 'valve',
        );
        final contacts = <String>[];
        for (final object in required) {
          final p = cell(object['cell']);
          expect(
            reachable.any(
              (q) => (p.$1 - q.$1).abs() + (p.$2 - q.$2).abs() == 1,
            ),
            isTrue,
            reason: '${site['id']}/$transform access ${object['id']}',
          );
          contacts.add(object['id'] as String);
        }
        cases.add({
          'site': site['id'],
          'transform': transform,
          'reachableDryCells': reachable.length,
          'recordOrValveContacts': contacts,
          'actorCount': inhabitants.length,
          'allAuthoredRoutesClear': true,
          'mirrorInvolution': true,
        });
      }
    }
    stdout.writeln(
      'WORLD_FIXTURE_REPORT ${stableJson({
        'fixtureVersion': fixture['fixtureVersion'],
        'cases': cases,
        'definedIds': ids.length,
        'historyFamilies': histories.length,
        'evidence': 'authored-static-layout-and-cardinal-access',
        'limitations': ['Initial frozen actor positions only; no combat or pursuit proof.', 'Dry access is cardinal flood fill with every possible basin slot blocked.', 'Mirroring checks all coordinate pairs and grid; no renderer or published intent fixture.'],
      })}',
    );
  });
}
