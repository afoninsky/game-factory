import 'dart:async';

import 'package:arcane_frontier/game/fixtures.dart';
import 'package:arcane_frontier/game/laboratory.dart';
import 'package:arcane_frontier/game/pathfinding.dart';
import 'package:arcane_frontier/input/field_controller.dart';
import 'package:arcane_frontier/input/semantic_input.dart';
import 'package:arcane_frontier/platform/presentation.dart';
import 'package:arcane_frontier/session.dart';
import 'package:flutter_test/flutter_test.dart';

LabState room({
  Map<Cell, Terrain> changes = const {},
  List<Actor> creatures = const [],
  Cell hero = const Cell(0, 0),
}) {
  final tiles = {
    for (var y = -4; y <= 4; y++)
      for (var x = -4; x <= 4; x++) Cell(x, y): Terrain.ground,
    ...changes,
  };
  return LabState(
    fixture: 'briar',
    runId: 'navigation',
    tiles: tiles,
    actors: chooseIntents({
      'hero': Actor(id: 'hero', cell: hero, hp: 6, behavior: Behavior.hero),
      for (final actor in creatures) actor.id: actor,
    }, tiles),
    entrance: hero,
    sampleOrigin: const Cell(4, 4),
    prepared: const [
      Spell(Magic.heat, Form.line),
      Spell(Magic.cold, Form.touch),
      Spell(Magic.force, Form.line),
    ],
  );
}

StepResult step(LabState state, Intent action) =>
    resolve(state, action, actionId: state.actionId);

class HeldStore extends MemorySaveStore {
  Completer<void>? gate;
  @override
  Future<void> write(String next) async {
    await gate?.future;
    await super.write(next);
  }
}

Future<void> flush() async {
  for (var i = 0; i < 8; i++) {
    await Future<void>.delayed(Duration.zero);
  }
}

void main() {
  test(
    'eight directions are equal-cost legal steps and round-trip in saves',
    () {
      for (final d in Direction.values) {
        final state = room();
        final target = state.hero.cell.toward(d);
        expect(findPath(state, target), [target]);
        final result = step(state, Intent(ActionKind.move, direction: d));
        expect(result.accepted, isTrue);
        expect(result.state.hero.cell, target);
        expect(result.state.step, 1);
        expect(
          LabState.decode(result.state.encode()).encode(),
          result.state.encode(),
        );
      }
      for (final study in studies) {
        final old = createStudy(study.id, runId: 'legacy');
        expect(LabState.decode(old.encode()).encode(), old.encode());
      }
    },
  );
  test(
    'both diagonal flanks block physical movement, including a vacating actor',
    () {
      for (final d in Direction.values.where((d) => d.diagonal)) {
        for (final flank in [Cell(d.dx, 0), Cell(0, d.dy)]) {
          for (final terrain in [Terrain.wall, Terrain.roots]) {
            final state = room(changes: {flank: terrain});
            expect(
              step(state, Intent(ActionKind.move, direction: d)).accepted,
              isFalse,
            );
            expect(findPath(state, Cell(d.dx, d.dy))!.length, greaterThan(1));
          }
          final state = room(
            creatures: [
              Actor(
                id: 'walker',
                cell: flank,
                hp: 3,
                behavior: Behavior.walker,
                script: [Intent(ActionKind.move, direction: d)],
              ),
            ],
          );
          expect(
            step(state, Intent(ActionKind.move, direction: d)).accepted,
            isFalse,
          );
        }
      }
    },
  );
  test('diagonal rays stop at stone corners on every segment, but reach through roots', () {
    const spell = Spell(Magic.heat, Form.line);
    expect(footprint(room(), spell, Direction.southEast), [
      const Cell(1, 1),
      const Cell(2, 2),
      const Cell(3, 3),
    ]);
    expect(
      footprint(
        room(changes: {const Cell(2, 1): Terrain.wall}),
        spell,
        Direction.southEast,
      ),
      [const Cell(1, 1)],
    );
    expect(
      footprint(
        room(changes: {const Cell(1, 0): Terrain.wall}),
        spell,
        Direction.southEast,
      ),
      isEmpty,
    );
    final roots = room(
      changes: {
        const Cell(1, 0): Terrain.roots,
        const Cell(1, 1): Terrain.roots,
      },
    );
    expect(footprint(roots, spell, Direction.southEast).length, 3);
    final burned = step(
      roots,
      const Intent(
        ActionKind.cast,
        spell: spell,
        direction: Direction.southEast,
      ),
    );
    expect(burned.state.at(const Cell(1, 1)), Terrain.fire);
  });
  test('diagonal Force respects landing corners and cancels only successful displacement', () {
    final actor = Actor(id: 'foe', cell: const Cell(1, 1), hp: 3);
    const force = Intent(
      ActionKind.cast,
      spell: Spell(Magic.force, Form.line),
      direction: Direction.southEast,
    );
    final open = step(room(creatures: [actor]), force).state;
    expect(open.actors['foe']!.cell, const Cell(2, 2));
    final blocked = step(
      room(creatures: [actor], changes: {const Cell(2, 1): Terrain.roots}),
      force,
    ).state;
    expect(blocked.actors['foe']!.cell, const Cell(1, 1));
    expect(blocked.focus, 10);
  });
  test('diagonal shared destination contests both moves; independent diagonals resolve', () {
    final walker = Actor(
      id: 'walker',
      cell: const Cell(2, 0),
      hp: 3,
      behavior: Behavior.walker,
      script: [const Intent(ActionKind.move, direction: Direction.southWest)],
    );
    final conflict = step(
      room(creatures: [walker]),
      const Intent(ActionKind.move, direction: Direction.southEast),
    ).state;
    expect(conflict.hero.cell, const Cell(0, 0));
    expect(conflict.actors['walker']!.cell, const Cell(2, 0));
    final distant = walker.copy(cell: const Cell(3, 0));
    final separate = step(
      room(creatures: [distant]),
      const Intent(ActionKind.move, direction: Direction.southEast),
    ).state;
    expect(separate.hero.cell, const Cell(1, 1));
    expect(separate.actors['walker']!.cell, const Cell(2, 1));
  });
  test('Force landing can close a different walkers diagonal flank in the same step', () {
    final state = room(
      creatures: [
        Actor(id: 'pushed', cell: const Cell(1, 0), hp: 3),
        Actor(
          id: 'walker',
          cell: const Cell(2, -1),
          hp: 3,
          behavior: Behavior.walker,
          script: [
            const Intent(ActionKind.move, direction: Direction.southEast),
          ],
        ),
      ],
    );
    final after = step(
      state,
      const Intent(
        ActionKind.cast,
        spell: Spell(Magic.force, Form.line),
        direction: Direction.east,
      ),
    ).state;
    expect(after.actors['pushed']!.cell, const Cell(2, 0));
    expect(after.actors['walker']!.cell, const Cell(2, -1));
  });
  test(
    'safe routing prefers a detour and rejects unreachable or occupied targets',
    () {
      final state = room(changes: {const Cell(1, 0): Terrain.water});
      final path = findPath(state, const Cell(2, 0))!;
      expect(path.contains(const Cell(1, 0)), isFalse);
      expect(path.last, const Cell(2, 0));
      expect(findPath(state, const Cell(9, 9)), isNull);
      expect(
        findPath(
          room(
            creatures: [Actor(id: 'foe', cell: const Cell(1, 0), hp: 3)],
          ),
          const Cell(1, 0),
        ),
        isNull,
      );
    },
  );
  test('walking saves every step, does not pick up, and cold restore never resumes a route', () async {
    final store = MemorySaveStore()..value = room().encode();
    final session = LabSession(store);
    await session.load();
    final prefs = AtlasPreferences(SilentPlatform())..reducedMotion = true;
    final field = FieldController(session, prefs, pause: (_) async {});
    await field.selectCell(const Cell(4, 4));
    expect(session.state!.step, 4);
    expect(session.state!.sample, SampleStatus.ground);
    expect(LabState.decode(store.value!).hero.cell, const Cell(4, 4));
    field.selectInteract();
    await field.selectCell(const Cell(4, 4));
    expect(session.state!.sample, SampleStatus.carried);
    expect(field.mode, FieldMode.explore);
    field.dispose();
    session.dispose();
    final cold = LabSession(store);
    await cold.load();
    final restored = FieldController(cold, prefs);
    expect(restored.walking, isFalse);
    expect(restored.route, isEmpty);
    restored.dispose();
    cold.dispose();
    prefs.dispose();
  });
  test(
    'danger plus optional confirmation takes two taps and stops after damage',
    () async {
      final store = MemorySaveStore()
        ..value = room(changes: {const Cell(1, 0): Terrain.water}).encode();
      final session = LabSession(store);
      await session.load();
      final prefs = AtlasPreferences(SilentPlatform())
        ..reducedMotion = true
        ..confirmMovement = true;
      final field = FieldController(session, prefs, pause: (_) async {});
      await field.selectCell(const Cell(1, 0));
      expect(session.state!.step, 0);
      expect(field.notice, contains('Danger'));
      await field.selectCell(const Cell(1, 0));
      expect(session.state!.step, 1);
      expect(session.state!.hero.hp, 5);
      expect(field.walking, isFalse);
      field.dispose();
      session.dispose();
      prefs.dispose();
    },
  );
  test('tap cancellation during an in-flight write consumes the tap and saves only that step', () async {
    final store = HeldStore()..value = room().encode();
    final session = LabSession(store);
    await session.load();
    final prefs = AtlasPreferences(SilentPlatform())..reducedMotion = true;
    final field = FieldController(session, prefs, pause: (_) async {});
    store.gate = Completer<void>();
    final journey = field.selectCell(const Cell(4, 4));
    expect(session.busy, isTrue);
    expect(field.walking, isTrue);
    await field.selectCell(const Cell(-2, 0));
    store.gate!.complete();
    await journey;
    expect(session.state!.step, 1);
    expect(session.state!.hero.cell, const Cell(1, 1));
    expect(field.walking, isFalse);
    expect(field.route, isEmpty);
    field.dispose();
    session.dispose();
    prefs.dispose();
  });
  test('reduced motion still permits cancellation between steps and suspension clears the route', () async {
    for (final suspend in [false, true]) {
      final store = MemorySaveStore()..value = room().encode();
      final session = LabSession(store);
      await session.load();
      final prefs = AtlasPreferences(SilentPlatform())..reducedMotion = true;
      final pause = Completer<void>();
      final field = FieldController(session, prefs, pause: (_) => pause.future);
      final journey = field.selectCell(const Cell(4, 4));
      await flush();
      expect(session.state!.step, 1);
      expect(field.walking, isTrue);
      if (suspend) {
        await session.suspend();
      } else {
        field.stopWalking();
      }
      pause.complete();
      await journey;
      expect(session.state!.step, 1);
      expect(field.route, isEmpty);
      field.dispose();
      session.dispose();
      prefs.dispose();
    }
  });
  test(
    'alternate movement input consumes the interruption during a durable walk',
    () async {
      final store = HeldStore()..value = room().encode();
      final session = LabSession(store);
      await session.load();
      final prefs = AtlasPreferences(SilentPlatform())..reducedMotion = true;
      final field = FieldController(session, prefs, pause: (_) async {});
      store.gate = Completer<void>();
      final journey = field.selectCell(const Cell(4, 4));
      expect(session.busy, isTrue);
      expect(field.handle(AtlasAction.west), isTrue);
      store.gate!.complete();
      await journey;
      expect(session.state!.step, 1);
      expect(session.state!.hero.cell, const Cell(1, 1));
      expect(field.route, isEmpty);
      field.dispose();
      session.dispose();
      prefs.dispose();
    },
  );
  test(
    'a known calm creature moving does not repeatedly interrupt travel',
    () async {
      for (final moving in [true, false]) {
        final actor = Actor(
          id: 'watcher',
          cell: const Cell(-3, -3),
          hp: 3,
          behavior: moving ? Behavior.walker : Behavior.defender,
          script: const [Intent(ActionKind.move, direction: Direction.east)],
        );
        final session = LabSession(
          MemorySaveStore()..value = room(creatures: [actor]).encode(),
        );
        await session.load();
        final prefs = AtlasPreferences(SilentPlatform())..reducedMotion = true;
        final field = FieldController(session, prefs, pause: (_) async {});
        await field.selectCell(const Cell(4, 4));
        expect(session.state!.step, 4);
        field.dispose();
        session.dispose();
        prefs.dispose();
      }
    },
  );
  test('spell selection then diagonal tile casts once; off-axis inspection and selection stay free', () async {
    final session = LabSession(MemorySaveStore()..value = room().encode());
    await session.load();
    final prefs = AtlasPreferences(SilentPlatform())..reducedMotion = true;
    final field = FieldController(session, prefs);
    field.selectSpell(0);
    await field.selectCell(const Cell(2, 1));
    expect(session.state!.step, 0);
    await field.selectCell(const Cell(2, 2));
    expect(session.state!.step, 1);
    expect(session.state!.focus, 10);
    expect(field.mode, FieldMode.explore);
    field.inspect(const Cell(3, 3));
    await field.selectCell(const Cell(2, 1));
    expect(field.inspected, const Cell(2, 1));
    expect(session.state!.step, 1);
    field.dispose();
    session.dispose();
    prefs.dispose();
  });
  test(
    'newly perceived hostile stops the route before another automatic step',
    () async {
      final session = LabSession(
        MemorySaveStore()
          ..value = room(
            hero: const Cell(-4, 0),
            creatures: [Actor(id: 'watcher', cell: const Cell(3, 0), hp: 3)],
          ).encode(),
      );
      await session.load();
      final prefs = AtlasPreferences(SilentPlatform())..reducedMotion = true;
      final field = FieldController(session, prefs, pause: (_) async {});
      await field.selectCell(const Cell(0, 0));
      expect(session.state!.step, 2);
      expect(field.notice, contains('spotted'));
      expect(field.spottedCell, const Cell(3, 0));
      expect(field.walking, isFalse);
      await field.submit(const Intent.wait());
      expect(field.spottedCell, isNull);
      field.dispose();
      session.dispose();
      prefs.dispose();
    },
  );
  test('a creature behind a wall neither interrupts travel nor leaks through inspection', () async {
    final session = LabSession(
      MemorySaveStore()
        ..value = room(
          hero: const Cell(-4, 0),
          changes: {for (var x = -4; x <= 4; x++) Cell(x, -1): Terrain.wall},
          creatures: [
            Actor(
              id: 'hidden',
              cell: const Cell(0, -2),
              hp: 3,
              behavior: Behavior.walker,
              script: const [
                Intent(ActionKind.move, direction: Direction.east),
              ],
            ),
          ],
        ).encode(),
    );
    await session.load();
    expect(
      describeCell(session.state!, const Cell(0, -2)),
      isNot(contains('Creature')),
    );
    final prefs = AtlasPreferences(SilentPlatform())..reducedMotion = true;
    final field = FieldController(session, prefs, pause: (_) async {});
    await field.selectCell(const Cell(4, 0));
    expect(session.state!.step, 8);
    expect(field.spottedCell, isNull);
    field.dispose();
    session.dispose();
    prefs.dispose();
  });
  test(
    'normal walking uses motion duration without an added idle pause',
    () async {
      final session = LabSession(MemorySaveStore()..value = room().encode());
      await session.load();
      final prefs = AtlasPreferences(SilentPlatform());
      final pauses = <Duration>[];
      final field = FieldController(
        session,
        prefs,
        pause: (duration) async {
          pauses.add(duration);
        },
      );
      await field.selectCell(const Cell(2, 2));
      expect(session.state!.step, 2);
      expect(pauses, isEmpty);
      expect(field.journeyRevision, 1);
      field.dispose();
      session.dispose();
      prefs.dispose();
    },
  );
}
