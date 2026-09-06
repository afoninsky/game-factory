import 'dart:convert';

import 'package:arcane_frontier/game/laboratory.dart';
import 'package:arcane_frontier/game/training.dart';
import 'package:flutter_test/flutter_test.dart';

const heat = Spell(Magic.heat, Form.touch);
const heatLine = Spell(Magic.heat, Form.line);
const cold = Spell(Magic.cold, Form.touch);
const force = Spell(Magic.force, Form.touch);
const wait = Intent.wait();

Intent cast(Spell spell, [Direction direction = Direction.east]) =>
    Intent(ActionKind.cast, spell: spell, direction: direction);
Intent move(Direction direction) =>
    Intent(ActionKind.move, direction: direction);

Actor walker(String id, Cell cell, Direction direction) => Actor(
  id: id,
  cell: cell,
  hp: 3,
  behavior: Behavior.walker,
  group: 'probe',
  script: [move(direction)],
);

LabState world({
  Cell hero = const Cell(0, 0),
  int hp = 6,
  List<Actor> enemies = const [],
  Map<Cell, Terrain> terrain = const {},
  Map<Cell, Feature> features = const {},
  Map<Cell, int> fire = const {},
  List<Spell> spells = const [heat, cold, force],
}) {
  final tiles = <Cell, Terrain>{
    for (var y = -2; y <= 8; y++)
      for (var x = -2; x <= 8; x++) Cell(x, y): Terrain.ground,
    ...terrain,
  };
  final actors = <String, Actor>{
    'hero': Actor(id: 'hero', cell: hero, hp: hp, behavior: Behavior.hero),
    for (final actor in enemies) actor.id: actor,
  };
  return LabState(
    fixture: 'training-annex',
    rulesVersion: orderedRulesVersion,
    runId: 'ordered-probe',
    tiles: tiles,
    actors: chooseIntents(actors, tiles, features: features),
    features: features,
    fire: fire,
    entrance: hero,
    sampleOrigin: const Cell(8, 8),
    prepared: spells,
  );
}

LabState step(LabState before, Intent action) {
  final encoded = before.encode();
  final result = resolve(before, action, actionId: before.actionId);
  expect(result.accepted, isTrue, reason: result.error);
  expect(
    before.encode(),
    encoded,
    reason: 'Resolution cannot mutate its input',
  );
  expect(result.state.step, before.step + 1);
  expect(result.state.revision, before.revision + 1);
  expect(
    LabState.decode(result.state.encode()).encode(),
    result.state.encode(),
  );
  return result.state;
}

void main() {
  test(
    'sentinel keeps its lane and a victim killed by it loses its later action',
    () {
      final before = world(
        hero: const Cell(3, 1),
        enemies: [
          Actor(
            id: 'sentinel',
            cell: const Cell(0, 0),
            hp: 6,
            behavior: Behavior.sentinel,
            phase: 1,
            heading: Direction.east,
          ),
          Actor(
            id: 'victim',
            cell: const Cell(1, 0),
            hp: 1,
            behavior: Behavior.walker,
            group: 'probe',
            script: [move(Direction.south)],
          ),
        ],
      );
      final result = resolve(before, wait, actionId: before.actionId);
      final after = step(before, wait);
      expect(after.hero.hp, 6);
      expect(after.actors.containsKey('victim'), isFalse);
      expect(after.actors['sentinel']!.intent.kind, ActionKind.recover);
      expect(result.beats.map((beat) => beat.actorId), [
        'sentinel',
        'environment',
      ]);

      final interrupted = step(
        world(
          enemies: [
            Actor(
              id: 'sentinel',
              cell: const Cell(1, 0),
              hp: 6,
              behavior: Behavior.sentinel,
              phase: 1,
              heading: Direction.west,
            ),
          ],
        ),
        cast(force),
      );
      expect(interrupted.hero.hp, 6);
      expect(interrupted.actors['sentinel']!.cell, const Cell(2, 0));
      expect(interrupted.actors['sentinel']!.intent.kind, ActionKind.recover);
    },
  );

  test('a dodged charge follows its promised path without extending or retargeting', () {
    final before = world(
      hero: const Cell(3, 0),
      enemies: [
        Actor(
          id: 'boar',
          cell: const Cell(0, 0),
          hp: 4,
          behavior: Behavior.charger,
          phase: 1,
          heading: Direction.east,
        ),
      ],
    );
    final after = step(before, move(Direction.south));
    expect(after.actors['boar']!.cell, const Cell(2, 0));
    expect(after.actors['boar']!.intent.kind, ActionKind.recover);
    expect(after.hero.cell, const Cell(3, 1));
    expect(after.hero.hp, 6);
  });

  test('an earlier actor blocking the promised charge consumes it without a new path', () {
    final before = world(
      hero: const Cell(3, 0),
      enemies: [
        walker('first', const Cell(1, -1), Direction.south),
        Actor(
          id: 'boar',
          cell: const Cell(0, 0),
          hp: 4,
          behavior: Behavior.charger,
          phase: 1,
          heading: Direction.east,
        ),
      ],
    );
    final after = step(before, wait);
    expect(after.actors['first']!.cell, const Cell(1, 0));
    expect(after.actors['boar']!.cell, const Cell(0, 0));
    expect(after.actors['boar']!.intent.kind, ActionKind.recover);
    expect(after.hero.hp, 6);
  });

  test(
    'terrain Force and direct Heat retain different costs against a defender',
    () {
      LabState defender() => world(
        enemies: [Actor(id: 'defender', cell: const Cell(1, 0), hp: 3)],
        terrain: {const Cell(2, 0): Terrain.water},
      );
      var direct = step(defender(), cast(heat));
      direct = step(direct, cast(heat));
      expect(direct.creatures, isEmpty);
      expect(direct.hero.hp, 5);
      expect(direct.focus, 10);
      expect(direct.step, 2);
      var trap = step(defender(), cast(force));
      trap = step(step(trap, wait), wait);
      expect(trap.creatures, isEmpty);
      expect(trap.hero.hp, 6);
      expect(trap.focus, 11);
      expect(trap.step, 3);
    },
  );

  test('ordered Heat impacts the visible moving construct before it moves', () {
    final before = world(
      enemies: [walker('construct', const Cell(1, 0), Direction.east)],
    );
    final after = step(before, cast(heat));
    expect(after.actors['construct']!.cell, const Cell(2, 0));
    expect(after.actors['construct']!.hp, 1);
    expect(after.focus, 11);
    expect(after.hero.hp, 6);
  });

  test(
    'lethal Heat prevents a committed strike and the unchanged 4HP boar charge',
    () {
      final before = world(
        hp: 1,
        enemies: [Actor(id: 'defender', cell: const Cell(1, 0), hp: 1)],
      );
      final after = step(before, cast(heat));
      expect(after.hero.hp, 1);
      expect(after.creatures, isEmpty);
      expect(after.outcome, Outcome.exploring);
      var boar = world(
        enemies: [
          Actor(
            id: 'boar',
            cell: const Cell(1, 0),
            hp: 4,
            behavior: Behavior.charger,
          ),
        ],
      );
      boar = step(boar, cast(heat));
      expect(boar.actors['boar']!.intent.kind, ActionKind.charge);
      boar = step(boar, cast(heat));
      expect(boar.creatures, isEmpty);
      expect(boar.hero.hp, 6);
      expect(boar.focus, 10);
    },
  );

  test('Force consumes response plus boar recovery; blocked Force still allows charge', () {
    var state = world(
      enemies: [
        Actor(
          id: 'boar',
          cell: const Cell(1, 0),
          hp: 4,
          behavior: Behavior.charger,
        ),
      ],
      terrain: {const Cell(2, 0): Terrain.water},
    );
    state = step(state, cast(force));
    expect(state.actors['boar']!.cell, const Cell(2, 0));
    expect(state.actors['boar']!.hp, 3);
    expect(state.actors['boar']!.intent.kind, ActionKind.recover);
    state = step(state, wait);
    expect(state.actors['boar']!.hp, 2);
    expect(state.actors['boar']!.intent.kind, ActionKind.move);
    state = step(state, wait);
    expect(state.actors['boar']!.cell, const Cell(2, -1));
    expect(state.actors['boar']!.hp, 2);
    expect(state.focus, 11);

    final blocked = world(
      hero: const Cell(1, 0),
      enemies: [
        Actor(
          id: 'boar',
          cell: const Cell(0, 0),
          hp: 4,
          behavior: Behavior.charger,
          phase: 1,
          heading: Direction.east,
        ),
      ],
      terrain: {const Cell(-1, 0): Terrain.wall},
    );
    final hit = step(blocked, cast(force, Direction.west));
    expect(hit.hero.hp, 4);
    expect(hit.focus, 11);
    expect(hit.actors['boar']!.cell, const Cell(0, 0));
  });

  test(
    'gate opening preserves Wait; gate closing blocks the announced move',
    () {
      const plate = Cell(2, 0), gate = Cell(4, 0);
      final opener = world(
        enemies: [walker('construct', const Cell(5, 0), Direction.west)],
        features: {
          const Cell(1, 0): const Feature(FeatureKind.stone),
          plate: const Feature(FeatureKind.plate),
          gate: const Feature(FeatureKind.gate, link: plate),
        },
      );
      expect(opener.actors['construct']!.intent.kind, ActionKind.wait);
      final opened = step(opener, cast(force));
      expect(opened.features[gate]!.open, isTrue);
      expect(opened.actors['construct']!.cell, const Cell(5, 0));
      expect(opened.actors['construct']!.intent.kind, ActionKind.move);

      final closer = world(
        enemies: [walker('construct', const Cell(5, 0), Direction.west)],
        spells: [heatLine, cold, force],
        features: {
          plate: const Feature(
            FeatureKind.crate,
            floor: Feature(FeatureKind.plate),
          ),
          gate: const Feature(FeatureKind.gate, link: plate, open: true),
        },
      );
      expect(closer.actors['construct']!.intent.kind, ActionKind.move);
      final closed = step(closer, cast(heatLine));
      expect(closed.features[gate]!.open, isFalse);
      expect(closed.actors['construct']!.cell, const Cell(5, 0));
      expect(closed.features[plate]!.kind, FeatureKind.plate);
    },
  );

  test('persisted encounter order chooses the first move, independent of map storage', () {
    final a = walker('a', const Cell(0, 0), Direction.east);
    final b = walker('b', const Cell(2, 0), Direction.west);
    final before = world(hero: const Cell(5, 5), enemies: [b, a]);
    expect(before.enemyOrder, ['b', 'a']);
    final restored = LabState.decode(before.encode());
    expect(restored.enemyOrder, ['b', 'a']);
    final reordered = before.copy(
      actors: {
        'hero': before.hero,
        'a': before.actors['a']!,
        'b': before.actors['b']!,
      },
    );
    final after = step(restored, wait);
    expect(after.actors['b']!.cell, const Cell(1, 0));
    expect(after.actors['a']!.cell, const Cell(0, 0));
    expect(step(reordered, wait).encode(), after.encode());
    final reverse = step(world(hero: const Cell(5, 5), enemies: [a, b]), wait);
    expect(reverse.actors['a']!.cell, const Cell(1, 0));
    expect(reverse.actors['b']!.cell, const Cell(2, 0));
  });

  test('Cold crossing stays safe; Heat melting ahead causes only the final water pulse', () {
    var crossing = world(terrain: {const Cell(1, 0): Terrain.water});
    crossing = step(crossing, cast(cold));
    crossing = step(crossing, move(Direction.east));
    crossing = step(crossing, move(Direction.east));
    expect(crossing.hero.hp, 6);
    expect(crossing.focus, 11);
    expect(crossing.step, 3);
    var risky = world(terrain: {const Cell(1, 0): Terrain.water});
    risky = step(step(risky, move(Direction.east)), move(Direction.east));
    expect(risky.hero.hp, 5);
    expect(risky.focus, 12);

    final moving = walker('construct', const Cell(2, 0), Direction.west);
    final melted = step(
      world(enemies: [moving], terrain: {const Cell(1, 0): Terrain.ice}),
      cast(heat),
    );
    expect(melted.actors['construct']!.cell, const Cell(1, 0));
    expect(melted.actors['construct']!.hp, 2);
    expect(melted.at(const Cell(1, 0)), Terrain.water);
    final frozen = step(
      world(enemies: [moving], terrain: {const Cell(1, 0): Terrain.water}),
      cast(cold),
    );
    expect(frozen.actors['construct']!.hp, 3);
    expect(frozen.at(const Cell(1, 0)), Terrain.ice);
  });

  test('each environment pulse is independent of enemy count and newborn fire waits', () {
    for (final count in [1, 3]) {
      final before = world(
        hero: const Cell(0, 0),
        enemies: [
          for (var n = 0; n < count; n++)
            Actor(id: 'enemy$n', cell: Cell(4 + n, 0), hp: 3),
        ],
        terrain: {
          const Cell(0, 0): Terrain.water,
          const Cell(4, 0): Terrain.fire,
          const Cell(5, 0): Terrain.fuel,
        },
        fire: {const Cell(4, 0): 3},
      );
      final after = step(before, wait);
      expect(after.hero.hp, 5);
      expect(after.actors['enemy0']!.hp, 2);
      expect(after.fire[const Cell(4, 0)], 2);
      expect(after.fire[const Cell(5, 0)], 3);
      if (count == 3) expect(after.actors['enemy1']!.hp, 3);
    }
  });

  test('defeat skips later enemy actions but still completes one environment pulse', () {
    final before = world(
      hp: 1,
      enemies: [
        Actor(id: 'first', cell: const Cell(1, 0), hp: 3),
        walker('later', const Cell(3, 0), Direction.east),
      ],
      terrain: {const Cell(7, 7): Terrain.fire},
      fire: {const Cell(7, 7): 3},
    );
    final after = step(before, wait);
    expect(after.hero.hp, 0);
    expect(after.outcome, Outcome.defeat);
    expect(after.actors['later']!.cell, const Cell(3, 0));
    expect(after.actors['later']!.cursor, 0);
    expect(after.fire[const Cell(7, 7)], 2);
  });

  test(
    'committed melee misses a dodged cell and does not choose a replacement',
    () {
      final before = world(
        enemies: [Actor(id: 'defender', cell: const Cell(1, 0), hp: 3)],
      );
      final after = step(before, move(Direction.south));
      expect(after.hero.hp, 6);
      expect(after.actors['defender']!.cell, const Cell(1, 0));
    },
  );

  test(
    'physical pushing is rejected atomically; Force still moves the prop',
    () {
      final before = world(
        features: {const Cell(1, 0): const Feature(FeatureKind.stone)},
      );
      final rejected = resolve(
        before,
        const Intent(ActionKind.interact, target: Cell(1, 0)),
        actionId: before.actionId,
      );
      expect(rejected.accepted, isFalse);
      expect(rejected.state, same(before));
      expect(rejected.beats, isEmpty);
      final after = step(before, cast(force));
      expect(after.features[const Cell(2, 0)]!.kind, FeatureKind.stone);
      expect(after.focus, 11);
    },
  );

  test(
    'ordered beats preserve causal state and are not part of saved world',
    () {
      final before = world(
        enemies: [walker('construct', const Cell(1, 0), Direction.east)],
      );
      final result = resolve(before, cast(heat), actionId: before.actionId);
      expect(result.beats.map((beat) => beat.actorId), [
        'hero',
        'construct',
        'environment',
      ]);
      expect(result.beats.first.after.actors['construct']!.hp, 1);
      expect(
        result.beats.first.after.actors['construct']!.cell,
        const Cell(1, 0),
      );
      expect(result.beats[1].after.actors['construct']!.cell, const Cell(2, 0));
      expect(result.beats.last.after.encode(), result.state.encode());
      expect(result.state.toJson().containsKey('beats'), isFalse);
      expect(
        resolve(result.state, cast(heat), actionId: before.actionId).accepted,
        isFalse,
      );
    },
  );

  test(
    'ordered save schema requires its exact rules version and complete order',
    () {
      final current = createTraining(runId: 'versioned');
      final json = current.toJson();
      expect(json['version'], 3);
      expect(json['rulesVersion'], orderedRulesVersion);
      for (final changed in [
        {...json}..remove('rulesVersion'),
        {...json, 'rulesVersion': simultaneousRulesVersion},
        {...json, 'enemyOrder': []},
        {
          ...json,
          'enemyOrder': ['range-defender', 'range-defender'],
        },
        {
          ...json,
          'enemyOrder': ['hero', 'range-defender'],
        },
      ]) {
        expect(
          () => LabState.decode(jsonEncode(changed)),
          throwsFormatException,
        );
      }
      final legacyJson = {...json, 'version': 2}
        ..remove('rulesVersion')
        ..remove('enemyOrder');
      final legacy = LabState.decode(jsonEncode(legacyJson));
      expect(legacy.rulesVersion, simultaneousRulesVersion);
      expect(legacy.toJson()['version'], 2);
    },
  );

  test(
    'player perception uses five cells, walls and blocked diagonal corners',
    () {
      final before = world(
        enemies: [
          Actor(id: 'edge', cell: const Cell(5, 0), hp: 3),
          Actor(id: 'outside', cell: const Cell(6, 0), hp: 3),
          Actor(id: 'corner', cell: const Cell(1, 1), hp: 3),
        ],
        terrain: {const Cell(0, 1): Terrain.wall},
      );
      expect(perceivedCreatures(before).map((a) => a.id), ['edge']);
      expect(playerCanPerceive(before, const Cell(1, 1)), isFalse);
      expect(
        playerCanPerceive(
          before.copy(tiles: {...before.tiles, const Cell(2, 0): Terrain.wall}),
          const Cell(5, 0),
        ),
        isFalse,
      );
    },
  );
}
