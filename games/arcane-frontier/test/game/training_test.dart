import 'dart:convert';

import 'package:arcane_frontier/game/content_catalog.dart';
import 'package:arcane_frontier/game/fixtures.dart';
import 'package:arcane_frontier/game/laboratory.dart';
import 'package:arcane_frontier/game/pathfinding.dart';
import 'package:arcane_frontier/game/training.dart';
import 'package:flutter_test/flutter_test.dart';

const heat = Spell(Magic.heat, Form.touch);
const cold = Spell(Magic.cold, Form.line);
const force = Spell(Magic.force, Form.touch);
const heatLine = Spell(Magic.heat, Form.line);
const wait = Intent.wait();
Intent cast(Spell spell, Direction direction) =>
    Intent(ActionKind.cast, spell: spell, direction: direction);
Intent move(Direction direction) =>
    Intent(ActionKind.move, direction: direction);
Intent push(Cell cell) => Intent(ActionKind.interact, target: cell);

LabState step(LabState state, Intent intent) {
  final result = resolve(state, intent, actionId: state.actionId);
  expect(
    result.error,
    isNull,
    reason: '${state.hero.cell}: ${intent.toJson()}',
  );
  expect(result.accepted, isTrue);
  final restored = LabState.decode(result.state.encode());
  expect(restored.encode(), result.state.encode());
  return result.state;
}

LabState walkTo(LabState state, Cell target) {
  final path = findPath(state, target);
  expect(
    path,
    isNotNull,
    reason: 'No safe path from ${state.hero.cell} to $target',
  );
  for (final cell in path!) {
    state = step(state, move(directionTo(state.hero.cell, cell)));
  }
  return state;
}

LabState probe({
  Cell hero = const Cell(0, 0),
  List<Actor> creatures = const [],
  Map<Cell, Feature> features = const {},
  Map<Cell, Terrain> overrides = const {},
  Map<Cell, int> fire = const {},
  List<Spell> spells = const [heat, cold, force],
}) {
  final tiles = <Cell, Terrain>{
    for (var y = -2; y <= 9; y++)
      for (var x = -2; x <= 9; x++) Cell(x, y): Terrain.ground,
    ...overrides,
  };
  final actors = <String, Actor>{
    'hero': Actor(id: 'hero', cell: hero, hp: 6, behavior: Behavior.hero),
    for (final actor in creatures) actor.id: actor,
  };
  return LabState(
    fixture: 'training-annex',
    // Historical v1 fixtures retain their original simultaneous laws.
    rulesVersion: simultaneousRulesVersion,
    runId: 'probe',
    tiles: tiles,
    actors: chooseIntents(actors, tiles, features: features),
    features: features,
    entrance: hero,
    sampleOrigin: const Cell(9, 9),
    prepared: spells,
    fire: fire,
  );
}

Actor creature(
  Behavior kind,
  Cell cell, {
  String id = 'enemy',
  int? hp,
  int phase = 0,
  Direction? heading,
}) => Actor(
  id: id,
  cell: cell,
  hp: hp ?? kind.definition!.health,
  behavior: kind,
  phase: phase,
  heading: heading,
  home: cell,
  group: 'probe',
  script: kind == Behavior.walker
      ? const [Intent(ActionKind.move, direction: Direction.west)]
      : const [],
);

void main() {
  test(
    'catalogues cover every implemented spell, creature, and placeable kind',
    () {
      expect(GameContent.spells.toSet(), Spell.all.toSet());
      expect(
        GameContent.spells.length,
        Magic.values.length * Form.values.length,
      );
      expect(
        GameContent.monsters.map((m) => m.kind).toSet(),
        Behavior.values.where((b) => b != Behavior.hero).toSet(),
      );
      expect(
        GameContent.materials
            .map((m) => m.terrain)
            .whereType<Terrain>()
            .toSet(),
        Terrain.values.toSet(),
      );
      expect(
        GameContent.materials
            .map((m) => m.feature)
            .whereType<FeatureKind>()
            .toSet(),
        FeatureKind.values.where((kind) => Feature(kind).movable).toSet(),
      );
      expect(
        GameContent.materials.map((m) => m.id).toSet().length,
        GameContent.materials.length,
      );
      final world = createTraining(runId: 'catalogue');
      expect(world.tiles.values.toSet(), containsAll(Terrain.values));
      expect(
        world.features.values.map((f) => f.kind).toSet(),
        containsAll(FeatureKind.values),
      );
    },
  );

  test(
    'all six rooms, devices, and the specimen have a safe connected route',
    () {
      final state = createTraining(runId: 'connected');
      expect(trainingRooms, hasLength(6));
      for (final room in trainingRooms) {
        expect(findPath(state, room.start), isNotNull, reason: room.name);
        expect(room.contains(room.start), isTrue);
      }
      for (final device in state.features.entries.where(
        (e) => e.value.device,
      )) {
        expect(
          Direction.cardinals.any(
            (d) => findPath(state, device.key.toward(d)) != null,
          ),
          isTrue,
          reason: '${device.value.kind} at ${device.key}',
        );
      }
      expect(findPath(state, courseSpecimen), isNotNull);
      expect(LabState.decode(state.encode()).encode(), state.encode());
    },
  );

  test(
    'every roster entry materializes alone or in a trio in every exercise room',
    () {
      final original = createTraining(runId: 'roster');
      for (final room in trainingRooms.where((r) => r.id != 'hub')) {
        for (final definition in GameContent.monsters) {
          for (final count in [1, 3]) {
            final state = materializeCreatures(
              original,
              room.id,
              List.filled(count, definition.kind),
            );
            final spawned = state.creatures
                .where((a) => a.group == room.id)
                .toList();
            expect(spawned, hasLength(count));
            expect(
              spawned.every(
                (a) =>
                    room.contains(a.cell) &&
                    a.behavior == definition.kind &&
                    a.hp == definition.health &&
                    gridRange(a.cell, state.hero.cell) >= 3 &&
                    gridRange(a.cell, state.hero.cell) <= 4 &&
                    visibleTo(
                      state.hero,
                      a.cell,
                      state.tiles,
                      state.features,
                    ) &&
                    !state.blocked(a.cell) &&
                    !hazardous(state, a.cell),
              ),
              isTrue,
            );
            expect(
              state.actors.values.map((a) => a.cell).toSet().length,
              state.actors.length,
            );
            expect(state.activeRoom, room.id);
            expect([state.step, state.revision], [0, 1]);
            expect(LabState.decode(state.encode()).encode(), state.encode());
          }
        }
      }
      expect(
        () => materializeCreatures(original, 'hub', [Behavior.pursuer]),
        throwsArgumentError,
      );
      expect(
        () => materializeCreatures(original, 'arena', []),
        throwsArgumentError,
      );
      expect(
        () => materializeCreatures(original, 'arena', [Behavior.hero]),
        throwsArgumentError,
      );
    },
  );

  test('arena formation is near its starting mark and a full area fails without mutation', () {
    final original = createTraining(runId: 'formation');
    final formation = materializeCreatures(original, 'arena', [
      Behavior.pursuer,
      Behavior.charger,
      Behavior.sentinel,
    ]);
    expect(
      formation.creatures
          .where((actor) => actor.group == 'arena')
          .map((actor) => actor.cell)
          .toList(),
      [const Cell(34, 33), const Cell(32, 33), const Cell(36, 33)],
    );
    final start = trainingRoom('arena').start;
    final occupied = original.copy(
      actors: {
        ...original.actors,
        for (final cell in original.tiles.keys.where(
          (cell) =>
              gridRange(cell, start) >= 3 &&
              gridRange(cell, start) <= 4 &&
              !original.blocked(cell) &&
              original.occupant(cell) == null,
        ))
          'visitor-$cell': creature(
            Behavior.defender,
            cell,
            id: 'visitor-$cell',
          ),
      },
    );
    final encoded = occupied.encode();
    expect(
      () => materializeCreatures(occupied, 'arena', [Behavior.pursuer]),
      throwsArgumentError,
    );
    expect(occupied.encode(), encoded);
  });

  test(
    'preparing ends a live exercise; setup revisions cannot replay paid steps',
    () {
      var state = materializeCreatures(
        createTraining(runId: 'prepare'),
        'arena',
        [Behavior.charger],
      );
      final paidAction = state.actionId;
      state = step(state, cast(heat, Direction.north));
      expect(state.focus, 11);
      state = step(state, wait);
      expect(state.focus, 11, reason: 'Waiting does not regenerate resources.');
      final previousStep = state.step;
      final changed = prepareTraining(state, [heatLine, cold, force]);
      expect(changed.prepared, [heatLine, cold, force]);
      expect([changed.focus, changed.hero.hp], [12, 6]);
      expect(changed.hero.cell, trainingEntrance);
      expect(changed.step, previousStep);
      expect(changed.revision, state.revision + 1);
      expect(changed.activeRoom, isEmpty);
      expect(changed.creatures.where((a) => a.group == 'arena'), isEmpty);
      expect(resolve(changed, wait, actionId: paidAction).accepted, isFalse);
      expect(
        () => prepareTraining(state, [heat, heat, cold]),
        throwsArgumentError,
      );
      expect(LabState.decode(changed.encode()).encode(), changed.encode());
    },
  );

  test('all material choices persist; reserved, occupied, and outside targets fail unchanged', () {
    final original = createTraining(runId: 'materials');
    const target = Cell(2, 8);
    for (final material in GameContent.materials) {
      final placed = placeTrainingMaterial(original, target, material.id);
      expect(placed.at(target), material.terrain ?? Terrain.ground);
      expect(placed.features[target]?.kind, material.feature);
      expect(placed.fire[target], material.terrain == Terrain.fire ? 3 : null);
      expect(LabState.decode(placed.encode()).encode(), placed.encode());
    }
    final encoded = original.encode();
    for (final cell in [
      const Cell(-1, 8),
      const Cell(0, 8),
      const Cell(2, 2),
      trainingRoom('objects').start,
      const Cell(8, 1),
      trainingEntrance,
      courseSpecimen,
    ]) {
      expect(
        () => placeTrainingMaterial(original, cell, 'terrain/wall'),
        throwsArgumentError,
      );
    }
    for (final entry in original.features.entries.where(
      (entry) =>
          entry.value.movable && trainingRoom('objects').contains(entry.key),
    )) {
      for (final material in GameContent.materials) {
        expect(invalidPlacement(original, entry.key, material), isNotNull);
        expect(
          () => placeTrainingMaterial(original, entry.key, material.id),
          throwsArgumentError,
        );
        expect(original.features[entry.key], same(entry.value));
        expect(original.encode(), encoded);
      }
    }
    final occupied = original.copy(
      actors: {
        ...original.actors,
        'visitor': creature(Behavior.defender, target, id: 'visitor'),
      },
    );
    expect(
      () => placeTrainingMaterial(occupied, target, 'object/crate'),
      throwsArgumentError,
    );
    expect(
      () => placeTrainingMaterial(original, target, 'unknown'),
      throwsArgumentError,
    );
    expect(original.encode(), encoded);
  });

  test('room reset preserves outside changes and discoveries while ending the live exercise', () {
    var state = placeTrainingMaterial(
      createTraining(runId: 'reset'),
      const Cell(2, 8),
      'terrain/wall',
    );
    state = materializeCreatures(state, 'arena', [Behavior.pursuer]);
    state = state.copy(
      observations: {'A retained finding'},
      focus: 2,
      actors: {...state.actors, 'hero': state.hero.copy(hp: 1)},
    );
    final reset = resetTrainingRoom(state, 'traps');
    expect(reset.at(const Cell(2, 8)), Terrain.wall);
    expect(reset.observations, {'A retained finding'});
    expect(reset.creatures.where((a) => a.group == 'arena'), isEmpty);
    expect(reset.activeRoom, isEmpty);
    expect([reset.hero.hp, reset.focus], [6, 12]);
    expect(reset.hero.cell, trainingRoom('traps').start);
    expect(reset.step, state.step);
    expect(LabState.decode(reset.encode()).encode(), reset.encode());
  });

  test('reset safely relocates visitors covered by restored stone and revives defeat explicitly', () {
    var state = createTraining(runId: 'visitors');
    const wall = Cell(8, 4);
    state = state.copy(
      tiles: {...state.tiles, wall: Terrain.ground},
      actors: {
        ...state.actors,
        'visitor': creature(Behavior.defender, wall, id: 'visitor'),
        'hero': state.hero.copy(hp: 0),
      },
      outcome: Outcome.defeat,
    );
    final reset = resetTrainingRoom(state, 'objects');
    expect(reset.at(wall), Terrain.wall);
    expect(reset.actors['visitor'], isNotNull);
    expect(reset.actors['visitor']!.cell, isNot(wall));
    expect(reset.hero.hp, 6);
    expect(reset.outcome, Outcome.exploring);
    expect(LabState.decode(reset.encode()).encode(), reset.encode());
  });

  test(
    'manual pushes and Force share blockers without chains or collision damage',
    () {
      final initial = probe(
        features: {const Cell(1, 0): const Feature(FeatureKind.crate)},
      );
      final manual = step(initial, push(const Cell(1, 0)));
      final magical = step(initial, cast(force, Direction.east));
      expect(manual.features[const Cell(2, 0)]?.kind, FeatureKind.crate);
      expect(magical.features[const Cell(2, 0)]?.kind, FeatureKind.crate);
      expect([manual.focus, magical.focus], [12, 11]);
      final blocked = initial.copy(
        features: {
          ...initial.features,
          const Cell(2, 0): const Feature(FeatureKind.stone),
        },
      );
      expect(
        resolve(
          blocked,
          push(const Cell(1, 0)),
          actionId: blocked.actionId,
        ).accepted,
        isFalse,
      );
      final paid = step(blocked, cast(force, Direction.east));
      expect(paid.features.keys.toSet(), blocked.features.keys.toSet());
      expect([paid.focus, paid.hero.hp], [11, 6]);
      expect(
        canStep(
          initial,
          const Cell(0, 0),
          Direction.southEast,
          movingId: 'hero',
        ),
        isFalse,
      );
      expect(
        footprint(initial, heatLine, Direction.east),
        hasLength(3),
        reason: 'Wood does not block a spell ray.',
      );
    },
  );

  test('Heat consumes crates on ice; Cold extinguishes finite fire and stone survives', () {
    var state = probe(
      features: {const Cell(1, 0): const Feature(FeatureKind.crate)},
      overrides: {const Cell(1, 0): Terrain.ice},
    );
    state = step(state, cast(heat, Direction.east));
    expect(state.features[const Cell(1, 0)], isNull);
    expect(state.at(const Cell(1, 0)), Terrain.fire);
    expect(state.fire[const Cell(1, 0)], 2);
    state = step(state, cast(cold, Direction.east));
    expect(state.at(const Cell(1, 0)), Terrain.spent);
    expect(state.fire, isEmpty);
    state = step(state, cast(heat, Direction.east));
    expect(state.at(const Cell(1, 0)), Terrain.spent);
    var stone = probe(
      features: {const Cell(1, 0): const Feature(FeatureKind.stone)},
    );
    stone = step(stone, cast(heat, Direction.east));
    stone = step(stone, cast(cold, Direction.east));
    expect(stone.features[const Cell(1, 0)]?.kind, FeatureKind.stone);
  });

  test('pushing a crate into active fire consumes it without extending the fire lifetime', () {
    final state = probe(
      features: {const Cell(1, 0): const Feature(FeatureKind.crate)},
      overrides: {const Cell(2, 0): Terrain.fire},
      fire: {const Cell(2, 0): 1},
    );
    final burned = step(state, cast(force, Direction.east));
    expect(burned.features, isEmpty);
    expect(burned.at(const Cell(2, 0)), Terrain.spent);
    expect(burned.fire, isEmpty);
  });

  test('weights open gates; mechanisms survive displacement and occupied doors never crush', () {
    final state = probe(
      features: {
        const Cell(1, 0): const Feature(FeatureKind.stone),
        const Cell(2, 0): const Feature(FeatureKind.plate),
        const Cell(4, 0): const Feature(FeatureKind.gate, link: Cell(2, 0)),
      },
    );
    expect(footprint(state, heatLine, Direction.east), [
      const Cell(1, 0),
      const Cell(2, 0),
      const Cell(3, 0),
    ]);
    var opened = step(state, cast(force, Direction.east));
    expect(opened.features[const Cell(4, 0)]!.open, isTrue);
    expect(opened.features[const Cell(2, 0)]!.floor!.kind, FeatureKind.plate);
    opened = walkTo(opened, const Cell(1, 0));
    opened = step(opened, push(const Cell(2, 0)));
    expect(opened.features[const Cell(2, 0)]!.kind, FeatureKind.plate);
    expect(opened.features[const Cell(4, 0)]!.open, isFalse);
    final occupied = state.copy(
      features: {
        ...state.features,
        const Cell(4, 0): const Feature(
          FeatureKind.gate,
          link: Cell(2, 0),
          open: true,
        ),
      },
      actors: {
        ...state.actors,
        'hero': state.hero.copy(cell: const Cell(4, 0)),
      },
    );
    final held = step(occupied, wait);
    expect(held.features[const Cell(4, 0)]!.open, isTrue);
    final clear = step(held, move(Direction.south));
    expect(clear.features[const Cell(4, 0)]!.open, isFalse);
    expect(clear.hero.hp, 6);
  });

  test('three constructions work: burn-and-displace, water displacement, and a weighted barrier', () {
    var flame = probe(
      hero: const Cell(1, 2),
      spells: [heatLine, cold, force],
      creatures: [creature(Behavior.defender, const Cell(1, 1))],
      features: {const Cell(1, 0): const Feature(FeatureKind.crate)},
    );
    flame = step(flame, cast(heatLine, Direction.north));
    flame = step(flame, cast(force, Direction.north));
    expect(flame.creatures, isEmpty);
    expect(flame.focus, 9);
    var water = probe(
      creatures: [creature(Behavior.defender, const Cell(1, 0))],
      overrides: {const Cell(2, 0): Terrain.water},
    );
    water = step(water, cast(force, Direction.east));
    water = step(step(water, wait), wait);
    expect(water.creatures, isEmpty);
    expect(water.focus, 11);
    var barrier = probe(
      spells: [heatLine, cold, force],
      features: {
        const Cell(1, 0): const Feature(FeatureKind.crate),
        const Cell(2, 0): const Feature(FeatureKind.plate),
        const Cell(4, 0): const Feature(FeatureKind.gate, link: Cell(2, 0)),
      },
    );
    barrier = step(barrier, cast(force, Direction.east));
    expect(barrier.features[const Cell(4, 0)]!.open, isTrue);
    barrier = step(barrier, cast(heatLine, Direction.east));
    expect(barrier.features[const Cell(4, 0)]!.open, isFalse);
    expect(barrier.features[const Cell(2, 0)]!.kind, FeatureKind.plate);
  });

  test(
    'charger locks its lane, can be dodged, and spends a full recovery step',
    () {
      var state = probe(
        hero: const Cell(3, 0),
        creatures: [creature(Behavior.charger, const Cell(0, 0))],
      );
      expect(state.actors['enemy']!.intent.kind, ActionKind.windup);
      state = step(state, wait);
      expect(state.actors['enemy']!.intent.kind, ActionKind.charge);
      state = step(state, move(Direction.north));
      expect(state.actors['enemy']!.cell, const Cell(2, 0));
      expect(state.hero.hp, 6);
      expect(state.actors['enemy']!.intent.kind, ActionKind.recover);
      state = step(state, wait);
      expect(state.actors['enemy']!.cell, const Cell(2, 0));
      expect(state.actors['enemy']!.intent.kind, ActionKind.windup);
    },
  );

  test('successful Force interrupts windup; blocked Force remains paid and committed charge lands', () {
    final initial = probe(
      creatures: [creature(Behavior.charger, const Cell(1, 0))],
    );
    final pushed = step(initial, cast(force, Direction.east));
    expect(pushed.actors['enemy']!.cell, const Cell(2, 0));
    expect(pushed.actors['enemy']!.intent.kind, ActionKind.recover);
    expect(pushed.hero.hp, 6);
    final blocked = probe(
      hero: const Cell(1, 0),
      creatures: [
        creature(
          Behavior.charger,
          const Cell(0, 0),
          phase: 1,
          heading: Direction.east,
        ),
      ],
      overrides: {const Cell(-1, 0): Terrain.wall},
    );
    final hit = step(blocked, cast(force, Direction.west));
    expect([hit.hero.hp, hit.focus], [4, 11]);
  });

  test(
    'charges recheck forced diagonal corners and simultaneous lane claims',
    () {
      final forced = probe(
        hero: const Cell(3, 0),
        creatures: [
          creature(
            Behavior.charger,
            const Cell(0, 0),
            phase: 1,
            heading: Direction.southEast,
          ),
        ],
        features: {const Cell(2, 0): const Feature(FeatureKind.stone)},
      );
      final stopped = step(forced, cast(force, Direction.west));
      expect(stopped.actors['enemy']!.cell, const Cell(0, 0));
      final crossing = probe(
        hero: const Cell(1, 1),
        creatures: [
          creature(
            Behavior.charger,
            const Cell(0, 0),
            phase: 1,
            heading: Direction.east,
          ),
        ],
      );
      final conflict = step(crossing, move(Direction.north));
      expect(conflict.actors['enemy']!.cell, const Cell(0, 0));
      expect(conflict.hero.cell, const Cell(1, 1));
      final contact = probe(
        hero: const Cell(1, 1),
        creatures: [
          creature(
            Behavior.charger,
            const Cell(0, 0),
            phase: 1,
            heading: Direction.southEast,
          ),
          creature(Behavior.walker, const Cell(2, 0), id: 'blocker'),
        ],
      );
      expect(
        step(contact, wait).hero.hp,
        6,
        reason: 'A moved actor blocks the physical contact corner.',
      );
    },
  );

  test('sentinel ray stays fixed and committed lethal attacks include friendly fire', () {
    var dodged = probe(
      hero: const Cell(3, 0),
      creatures: [creature(Behavior.sentinel, const Cell(0, 0))],
    );
    dodged = step(dodged, wait);
    dodged = step(dodged, move(Direction.north));
    expect(dodged.hero.hp, 6);
    expect(dodged.actors['enemy']!.intent.kind, ActionKind.recover);
    var mutual = probe(
      hero: const Cell(3, 0),
      spells: [heatLine, cold, force],
      creatures: [
        creature(Behavior.sentinel, const Cell(0, 0), hp: 2),
        creature(Behavior.defender, const Cell(2, 0), id: 'bystander'),
      ],
    );
    mutual = step(mutual, wait);
    mutual = step(mutual, cast(heatLine, Direction.west));
    expect(mutual.creatures, isEmpty);
    expect(mutual.hero.hp, 2);
  });

  test('perception is occluded and bounded; a warden gives a warning on territory entry', () {
    final hidden = probe(
      hero: const Cell(3, 0),
      creatures: [creature(Behavior.pursuer, const Cell(0, 0))],
      overrides: {const Cell(1, 0): Terrain.wall},
    );
    expect(hidden.actors['enemy']!.intent.kind, ActionKind.wait);
    final distant = probe(
      hero: const Cell(6, 0),
      creatures: [creature(Behavior.pursuer, const Cell(0, 0))],
    );
    expect(distant.actors['enemy']!.intent.kind, ActionKind.wait);
    var warden = probe(
      hero: const Cell(5, 0),
      creatures: [creature(Behavior.territorial, const Cell(0, 0))],
    );
    warden = step(warden, move(Direction.west));
    expect(warden.actors['enemy']!.phase, 0);
    expect(warden.actors['enemy']!.intent.kind, ActionKind.wait);
    warden = step(warden, wait);
    expect(warden.actors['enemy']!.phase, 1);
    expect(warden.actors['enemy']!.intent.kind, ActionKind.move);
    warden = step(warden, move(Direction.east));
    expect(warden.actors['enemy']!.phase, 0);
    expect(
      gridRange(warden.actors['enemy']!.home!, warden.actors['enemy']!.cell),
      lessThanOrEqualTo(4),
    );
  });

  test('field course supports an intact dry return and a different frozen-water return', () {
    final original = createTraining(runId: 'course');
    var dry = walkTo(original, courseSpecimen);
    dry = step(dry, const Intent(ActionKind.interact));
    dry = walkTo(dry, trainingEntrance);
    dry = step(dry, const Intent(ActionKind.interact));
    expect(
      [dry.sample, dry.hero.hp, dry.focus],
      [SampleStatus.returned, 6, 12],
    );
    expect(dry.outcome, Outcome.exploring);
    var ice = walkTo(original, const Cell(18, 43));
    ice = step(ice, cast(cold, Direction.south));
    ice = step(ice, move(Direction.south));
    expect(ice.at(ice.hero.cell), Terrain.ice);
    ice = walkTo(ice, courseSpecimen);
    ice = step(ice, const Intent(ActionKind.interact));
    ice = walkTo(ice, const Cell(18, 45));
    ice = step(ice, move(Direction.north));
    ice = walkTo(ice, trainingEntrance);
    ice = step(ice, const Intent(ActionKind.interact));
    expect(
      [ice.sample, ice.hero.hp, ice.focus],
      [SampleStatus.returned, 6, 10],
    );
  });

  test('specimen loss leaves annex usable and course reset restores only the specimen exercise', () {
    var state = walkTo(createTraining(runId: 'lost'), const Cell(20, 54));
    state = step(state, cast(heat, Direction.north));
    expect(state.sample, SampleStatus.destroyed);
    expect(state.outcome, Outcome.exploring);
    state = resetTrainingRoom(state, 'course');
    expect(state.sample, SampleStatus.ground);
    expect(state.sampleCell, courseSpecimen);
    expect(state.fire[courseSpecimen], isNull);
  });

  test('legacy schema remains unchanged and malformed training overlays fail closed', () {
    final legacy = createStudy('briar', runId: 'legacy');
    for (final malformed in [
      'null',
      '[]',
      '{"version":2}',
      '{"version":2,"fixture":"training-annex"}',
    ]) {
      expect(() => LabState.decode(malformed), throwsFormatException);
    }
    expect(legacy.toJson()['version'], 1);
    expect(legacy.toJson().containsKey('features'), isFalse);
    expect(LabState.decode(legacy.encode()).encode(), legacy.encode());
    final invalid = createTraining(runId: 'invalid').toJson();
    final gate = (invalid['features'] as List).firstWhere(
      (entry) => entry[1]['kind'] == 'gate',
    );
    gate[1]['link'] = [19, 19];
    expect(() => LabState.decode(jsonEncode(invalid)), throwsFormatException);
    final stale = createTraining(runId: 'stale').toJson()
      ..['activeRoom'] = 'unknown-room';
    expect(() => LabState.decode(jsonEncode(stale)), throwsFormatException);
    expect(
      () => prepareTraining(legacy, [heat, cold, force]),
      throwsArgumentError,
    );
  });
}
