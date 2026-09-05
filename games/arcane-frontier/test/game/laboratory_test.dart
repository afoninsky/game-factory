import 'dart:convert';

import 'package:arcane_frontier/game/fixtures.dart';
import 'package:arcane_frontier/game/laboratory.dart';
import 'package:flutter_test/flutter_test.dart';

const east = Direction.east,
    west = Direction.west,
    north = Direction.north,
    south = Direction.south;
Intent move(Direction d) => Intent(ActionKind.move, direction: d);
Intent cast(Magic m, Form f, Direction d) =>
    Intent(ActionKind.cast, direction: d, spell: Spell(m, f));
const wait = Intent.wait(), interact = Intent(ActionKind.interact);
LabState play(LabState state, List<Intent> actions) {
  for (final action in actions) {
    final result = resolve(state, action, actionId: state.actionId);
    expect(result.error, isNull);
    expect(result.accepted, isTrue);
    state = result.state;
  }
  return state;
}

LabState probe({
  required Map<Cell, Terrain> tiles,
  required List<Actor> actors,
  List<Spell> spells = const [
    Spell(Magic.heat, Form.touch),
    Spell(Magic.cold, Form.touch),
    Spell(Magic.force, Form.touch),
  ],
  bool clearThreat = true,
  Cell sample = const Cell(0, 0),
}) {
  final values = {for (final actor in actors) actor.id: actor};
  return LabState(
    fixture: 'probe',
    runId: 'test',
    tiles: tiles,
    actors: chooseIntents(values, tiles),
    entrance: values['hero']!.cell,
    sampleOrigin: sample,
    prepared: spells,
    clearThreat: clearThreat,
  );
}

Actor hero(int x, {int hp = 6}) =>
    Actor(id: 'hero', cell: Cell(x, 0), hp: hp, behavior: Behavior.hero);

void main() {
  test(
    'save validation rejects malformed intentions and contradictory outcomes',
    () {
      final brokenIntent = createStudy(
        'force-water',
        runId: 'invalid',
      ).toJson();
      final actors = brokenIntent['actors'] as List;
      final creature =
          actors.firstWhere((a) => a['id'] != 'hero') as Map<String, dynamic>;
      creature['intent'] = {
        'kind': 'move',
        'direction': null,
        'target': null,
        'spell': null,
      };
      expect(
        () => LabState.decode(jsonEncode(brokenIntent)),
        throwsFormatException,
      );
      final dead = createStudy('briar', runId: 'dead').toJson();
      (dead['actors'] as List).firstWhere((a) => a['id'] == 'hero')['hp'] = 0;
      expect(() => LabState.decode(jsonEncode(dead)), throwsFormatException);
      final returned = createStudy('briar', runId: 'returned').toJson();
      returned['sample'] = 'returned';
      expect(
        () => LabState.decode(jsonEncode(returned)),
        throwsFormatException,
      );
    },
  );
  test('A safe burn and mundane bypass reach the same intact finding', () {
    final a = createStudy('briar', runId: 'a');
    final burned = play(a, [
      cast(Magic.heat, Form.touch, east),
      wait,
      wait,
      move(east),
      move(east),
      interact,
      move(west),
      move(west),
      interact,
    ]);
    expect([burned.step, burned.focus, burned.hero.hp], [9, 11, 6]);
    expect(burned.outcome, Outcome.success);
    final mundane = play(a, [
      move(south),
      move(south),
      move(east),
      move(east),
      move(north),
      move(north),
      interact,
      move(south),
      move(south),
      move(west),
      move(west),
      move(north),
      move(north),
      interact,
    ]);
    expect([mundane.step, mundane.focus, mundane.hero.hp], [14, 12, 6]);
    expect(mundane.sample, SampleStatus.returned);
  });
  test(
    'B fire spread has a rescue window; broader Heat loses it immediately',
    () {
      final b = createStudy('ember', runId: 'b');
      final first = play(b, [cast(Magic.heat, Form.touch, east)]);
      expect(first.fire[const Cell(1, 1)], 2);
      expect(first.sample, SampleStatus.ground);
      final second = play(first, [wait]);
      expect(second.fire[const Cell(2, 1)], 3);
      expect(second.sample, SampleStatus.ground);
      final lost = play(second, [wait]);
      expect(lost.outcome, Outcome.sampleLost);
      expect(lost.sample, SampleStatus.destroyed);
      final saved = play(b, [
        cast(Magic.heat, Form.touch, east),
        cast(Magic.cold, Form.touch, east),
        move(east),
        move(east),
        interact,
        move(west),
        move(west),
        interact,
      ]);
      expect([saved.step, saved.focus, saved.hero.hp], [8, 10, 6]);
      expect(saved.outcome, Outcome.success);
      final line = createStudy(
        'ember',
        runId: 'line',
        prepared: [
          const Spell(Magic.heat, Form.line),
          const Spell(Magic.cold, Form.touch),
          const Spell(Magic.force, Form.touch),
        ],
      );
      expect(
        play(line, [cast(Magic.heat, Form.line, east)]).outcome,
        Outcome.sampleLost,
      );
    },
  );
  test('C ice persists for both journeys; water can kill on return', () {
    final c = createStudy('water', runId: 'c');
    final frozen = play(c, [
      cast(Magic.cold, Form.line, east),
      move(east),
      move(east),
      move(east),
      move(east),
      interact,
      move(west),
      move(west),
      move(west),
      move(west),
      interact,
    ]);
    expect([frozen.step, frozen.focus, frozen.hero.hp], [11, 10, 6]);
    expect(frozen.outcome, Outcome.success);
    final drowned = play(c, [
      move(east),
      move(east),
      move(east),
      move(east),
      interact,
      move(west),
      move(west),
      move(west),
    ]);
    expect(drowned.outcome, Outcome.defeat);
    final route = [
      north,
      north,
      east,
      north,
      east,
      east,
      south,
      east,
      south,
      south,
    ];
    final reverse = [
      north,
      north,
      west,
      north,
      west,
      west,
      south,
      west,
      south,
      south,
    ];
    final dry = play(c, [
      ...route.map(move),
      interact,
      ...reverse.map(move),
      interact,
    ]);
    expect([dry.step, dry.focus, dry.hero.hp], [22, 12, 6]);
    expect(dry.outcome, Outcome.success);
  });
  test(
    'D water makes Force economical while the wall demands another plan',
    () {
      final wet = createStudy('force-water', runId: 'wet');
      final pushed = play(wet, [
        cast(Magic.force, Form.touch, east),
        wait,
        wait,
      ]);
      expect([pushed.step, pushed.focus, pushed.hero.hp], [3, 11, 1]);
      expect(pushed.outcome, Outcome.success);
      for (final id in ['force-water', 'force-wall']) {
        final ranged = play(createStudy(id, runId: id), [
          move(west),
          cast(Magic.heat, Form.line, east),
          cast(Magic.heat, Form.line, east),
        ]);
        expect([ranged.step, ranged.focus, ranged.hero.hp], [3, 8, 1]);
        expect(ranged.outcome, Outcome.success);
      }
      final blocked = play(createStudy('force-wall', runId: 'wall'), [
        cast(Magic.force, Form.touch, east),
      ]);
      expect(blocked.outcome, Outcome.defeat);
      expect(blocked.creatures.single.hp, 3);
    },
  );
  test(
    'two moves to an empty cell both stop independent of actor storage order',
    () {
      final tiles = {for (var x = 0; x < 3; x++) Cell(x, 0): Terrain.ground};
      final a = hero(0),
          b = Actor(
            id: 'walker',
            cell: const Cell(2, 0),
            hp: 3,
            behavior: Behavior.walker,
            script: [move(west)],
          );
      final first = play(probe(tiles: tiles, actors: [a, b]), [move(east)]);
      final reversed = play(probe(tiles: tiles, actors: [b, a]), [move(east)]);
      expect(first.encode(), reversed.encode());
      expect(first.hero.cell, const Cell(0, 0));
      expect(first.creatures.single.cell, const Cell(2, 0));
      expect(first.step, 1);
    },
  );
  test(
    'Heat targets after movement; Cold protects a simultaneous water entry',
    () {
      final tiles = {for (var x = 0; x < 3; x++) Cell(x, 0): Terrain.ground};
      final moving = probe(
        tiles: tiles,
        actors: [
          hero(0),
          Actor(
            id: 'walker',
            cell: const Cell(1, 0),
            hp: 3,
            behavior: Behavior.walker,
            script: [move(east)],
          ),
        ],
      );
      expect(
        play(moving, [cast(Magic.heat, Form.touch, east)]).creatures.single.hp,
        3,
      );
      final water = probe(
        tiles: {...tiles, const Cell(1, 0): Terrain.water},
        actors: [
          hero(0),
          Actor(
            id: 'walker',
            cell: const Cell(2, 0),
            hp: 3,
            behavior: Behavior.walker,
            script: [move(west)],
          ),
        ],
      );
      final cold = play(water, [cast(Magic.cold, Form.touch, east)]);
      expect(cold.creatures.single.cell, const Cell(1, 0));
      expect(cold.creatures.single.hp, 3);
    },
  );
  test(
    'lethal Heat does not erase the committed strike, including overkill',
    () {
      final state = probe(
        tiles: {
          const Cell(0, 0): Terrain.ground,
          const Cell(1, 0): Terrain.ground,
        },
        actors: [
          hero(0, hp: 1),
          Actor(id: 'foe', cell: const Cell(1, 0), hp: 1),
        ],
      );
      final mutual = play(state, [cast(Magic.heat, Form.touch, east)]);
      expect(mutual.outcome, Outcome.defeat);
      expect(mutual.hero.hp, 0);
      expect(mutual.creatures, isEmpty);
    },
  );
  test(
    'Force Line moves separated targets but never chain-pushes occupied cells',
    () {
      const spells = [
        Spell(Magic.force, Form.line),
        Spell(Magic.heat, Form.touch),
        Spell(Magic.cold, Form.touch),
      ];
      final tiles = {
        for (var x = 0; x < 4; x++) Cell(x, 0): Terrain.ground,
        const Cell(4, 0): Terrain.water,
      };
      final separated = play(
        probe(
          tiles: tiles,
          spells: spells,
          actors: [
            hero(0),
            Actor(id: 'a', cell: const Cell(1, 0), hp: 3),
            Actor(id: 'b', cell: const Cell(3, 0), hp: 3),
          ],
        ),
        [cast(Magic.force, Form.line, east)],
      );
      expect(separated.actors['a']!.cell, const Cell(2, 0));
      expect(separated.actors['b']!.hp, 2);
      expect(separated.hero.hp, 6);
      final packed = play(
        probe(
          tiles: tiles,
          spells: spells,
          actors: [
            hero(0),
            Actor(id: 'a', cell: const Cell(1, 0), hp: 3),
            Actor(id: 'b', cell: const Cell(2, 0), hp: 3),
          ],
        ),
        [cast(Magic.force, Form.line, east)],
      );
      expect(packed.actors['a']!.cell, const Cell(1, 0));
      expect(packed.actors['b']!.cell, const Cell(3, 0));
      expect(packed.hero.hp, 5);
    },
  );
  test(
    'a carried sample burns before interaction and cannot be resurrected',
    () {
      final state = probe(
        tiles: {
          const Cell(0, 0): Terrain.ground,
          const Cell(1, 0): Terrain.ground,
          const Cell(2, 0): Terrain.fuel,
        },
        actors: [hero(0)],
        clearThreat: false,
        sample: const Cell(1, 0),
      );
      final lost = play(state, [
        move(east),
        interact,
        cast(Magic.heat, Form.touch, east),
        move(east),
      ]);
      expect([lost.hero.hp, lost.focus], [5, 11]);
      expect(lost.sample, SampleStatus.destroyed);
      expect(
        resolve(lost, interact, actionId: lost.actionId).accepted,
        isFalse,
      );
    },
  );
  test('damage prevents a posthumous pickup', () {
    final state = probe(
      tiles: {
        const Cell(0, 0): Terrain.ground,
        const Cell(1, 0): Terrain.ground,
      },
      actors: [
        hero(0, hp: 1),
        Actor(id: 'a', cell: const Cell(1, 0), hp: 3),
      ],
      sample: const Cell(0, 0),
      clearThreat: false,
    );
    final dead = play(state, [interact]);
    expect(dead.sample, SampleStatus.ground);
    expect(dead.outcome, Outcome.defeat);
  });
  test(
    'invalid input and duplicate action identities cannot advance or recharge',
    () {
      final state = createStudy('briar', runId: 'id');
      final invalid = resolve(state, move(east), actionId: state.actionId);
      expect(invalid.accepted, isFalse);
      expect(identical(invalid.state, state), isTrue);
      final actionId = state.actionId;
      final next = play(state, [cast(Magic.heat, Form.touch, east)]);
      final duplicate = resolve(
        next,
        cast(Magic.heat, Form.touch, east),
        actionId: actionId,
      );
      expect(identical(duplicate.state, next), isTrue);
      final waited = play(next, List.filled(40, wait));
      expect(waited.focus, 11);
      expect(waited.hero.hp, 6);
      expect(waited.outcome, Outcome.exploring);
    },
  );
  test('save roundtrip preserves next intent, changes, sample, and action identity', () {
    for (final study in studies) {
      final state = play(createStudy(study.id, runId: 'saved'), [
        study.id.startsWith('force') || study.id == 'last-strike'
            ? move(west)
            : wait,
      ]);
      final restored = LabState.decode(state.encode());
      expect(restored.encode(), state.encode());
      expect(play(restored, [wait]).encode(), play(state, [wait]).encode());
    }
    expect(() => LabState.decode('{broken'), throwsFormatException);
    expect(() => LabState.decode('{"version":2}'), throwsFormatException);
  });
}
