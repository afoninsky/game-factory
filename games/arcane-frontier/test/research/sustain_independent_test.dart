// Independently authored counterexamples for the reduced research instruments.
// Crafted scenes establish possibility, not prevalence or production balance.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../../tool/sustain_research/combat.dart' as c;
import '../../tool/sustain_research/progression.dart' as p;

p.ResearchEvent research(
  int turn,
  p.ResearchKind kind,
  String group, {
  String world = 'independent',
  bool known = true,
  bool verified = true,
  bool holds = true,
  bool training = false,
  String actor = '',
  int revision = 1,
}) => p.ResearchEvent(
  worldId: world,
  eventId: 'event-$turn',
  kind: kind,
  groupId: group,
  turn: turn,
  playerKnows: known,
  verified: verified,
  outcomeHolds: holds,
  training: training,
  actorId: actor,
  contentRevision: revision,
);

c.CombatState duel({int focus = 0, int enemyHp = 6}) =>
    c.CombatState()
      ..actors = [
        c.Fighter(0, const c.Cell(0, 2), 6, focus: focus, team: 0),
        c.Fighter(1, const c.Cell(1, 2), enemyHp),
      ];

c.CombatState trappedCorridor() {
  final state = duel()
    ..actors[1] = c.Fighter(1, const c.Cell(1, 2), 6, physicalResistance: 1)
    ..objective = const c.Cell(2, 2);
  for (var y = 0; y < 5; y++) {
    for (var x = 0; x < 7; x++) {
      if (y != 2 || x > 2) state.walls.add(c.Cell(x, y));
    }
  }
  state.publish();
  return state;
}

c.CombatState play(
  c.CombatState state,
  c.Recovery mode,
  List<c.Command> actions,
) {
  for (final action in actions) {
    state = state.step(action, mode);
  }
  return state;
}

const channel = c.Command('channel');
const wait = c.Command('wait');
const hit = c.Command('contact', c.Cell(1, 2));
const sear = c.Command('sear', c.Cell(1, 2));
const exitCorridor = [
  c.Command('move', c.Cell(1, 2)),
  c.Command('move', c.Cell(2, 2)),
  c.Command('secure'),
];

void main() {
  group('independent complete-cycle recovery cases', () {
    test('player damage before the NPC opportunity changes its recovery', () {
      final results = <String, Object>{};
      for (final mode in c.Recovery.values) {
        final before = duel()..intents[1] = channel;
        final after = before.step(hit, mode);
        expect(before.actors[1].hp, 6, reason: 'Caller state is unchanged.');
        expect(after.actors[1].hp, 5);
        expect(after.actors[1].focus, switch (mode) {
          c.Recovery.binary => 0,
          c.Recovery.partial => 2,
          c.Recovery.steady => 3,
        });
        expect(
          after.events.indexOf('harm:1:1'),
          lessThan(after.events.indexOf('act:1:channel')),
        );
        expect(
          after.events.indexOf('environment'),
          lessThan(
            after.events.indexWhere((event) => event.startsWith('recovery:1:')),
          ),
        );
        results[mode.name] = after.events;
      }
      stdout.writeln('SUSTAIN_INDEPENDENT_PREHIT ${jsonEncode(results)}');
    });

    test(
      'NPC ward survives until Channel, exposing the next player opening',
      () {
        final before = duel()
          ..wards = [c.Ward(1, 1, 3, 10)]
          ..intents[1] = channel;
        final recovered = before.step(hit, c.Recovery.binary);
        expect(recovered.actors[1].hp, 6);
        expect(recovered.actors[1].focus, 4);
        expect(recovered.wards, isEmpty);

        // The next legally published attempt cannot protect retroactively.
        recovered.intents[1] = const c.Command('aegis', c.Cell(1, 2));
        final exposed = recovered.step(hit, c.Recovery.binary);
        expect(exposed.actors[1].hp, 5);
        expect(exposed.wards.single.pool, 3);
        expect(
          exposed.events.indexOf('harm:1:1'),
          lessThan(exposed.events.indexOf('act:1:aegis')),
        );
      },
    );

    test(
      'Channel releases its own ward on an ally, retaining received protection',
      () {
        final before = c.CombatState()
          ..actors = [
            c.Fighter(0, const c.Cell(0, 2), 6, team: 0),
            c.Fighter(1, const c.Cell(1, 2), 6, team: 0),
            c.Fighter(2, const c.Cell(0, 1), 6),
          ]
          ..wards = [c.Ward(0, 1, 3, 10), c.Ward(1, 0, 3, 10)]
          ..intents = {1: wait, 2: const c.Command('contact', c.Cell(0, 2))};
        final after = before.step(channel, c.Recovery.binary);
        expect(after.player.hp, 6);
        expect(after.player.focus, 4);
        expect(after.wards.single.owner, 1);
        expect(after.wards.single.target, 0);
        expect(after.wards.single.pool, 2);
        expect(before.wards, hasLength(2));
      },
    );

    test('a later actor can spoil an already executed NPC Channel', () {
      final before = c.CombatState()
        ..actors = [
          c.Fighter(0, const c.Cell(0, 0), 6, team: 0),
          c.Fighter(1, const c.Cell(3, 2), 6),
          c.Fighter(2, const c.Cell(4, 2), 6, team: 0),
        ]
        ..intents = {1: channel, 2: const c.Command('contact', c.Cell(3, 2))};
      final after = before.step(wait, c.Recovery.binary);
      expect(after.actors[1].focus, 0);
      expect(after.actors[1].hp, 5);
      expect(
        after.events.indexOf('act:1:channel'),
        lessThan(after.events.indexOf('harm:1:1')),
      );
    });

    test('reciprocal wards fund recovery but leave the following player hit exposed', () {
      final before = duel()
        ..actors.add(c.Fighter(2, const c.Cell(1, 1), 6))
        ..wards = [c.Ward(1, 2, 3, 10), c.Ward(2, 1, 3, 10)]
        ..intents = {1: channel, 2: channel};
      final recovered = before.step(hit, c.Recovery.binary);
      expect(recovered.npcRecovered, 8);
      expect(recovered.actors[1].hp, 6);
      expect(recovered.wards, isEmpty);
      recovered.intents = {
        1: const c.Command('aegis', c.Cell(1, 1)),
        2: const c.Command('aegis', c.Cell(1, 2)),
      };
      final rebuilt = recovered.step(hit, c.Recovery.binary);
      expect(rebuilt.actors[1].hp, 5);
      expect(rebuilt.actors.skip(1).map((a) => a.focus), [2, 2]);
      expect(rebuilt.wards, hasLength(2));
      expect(rebuilt.won, isFalse);
      expect(rebuilt.received, 0);
    });

    test('pre-opportunity displacement cancels Channel without pre-releasing a ward', () {
      for (final mode in c.Recovery.values) {
        final before = duel(focus: 2)
          ..wards = [c.Ward(1, 1, 3, 10)]
          ..intents[1] = channel;
        final after = before.step(
          const c.Command('impulse', c.Cell(1, 2)),
          mode,
        );
        expect(after.actors[1].cell, const c.Cell(2, 2));
        expect(after.actors[1].focus, 0);
        expect(after.npcAttempts, 0);
        expect(after.wards.single.owner, 1);
        expect(after.events, isNot(contains('act:1:channel')));
      }
    });

    test('an absorbed early hit cannot hide later environmental HP loss', () {
      final before = duel()
        ..wards = [c.Ward(1, 1, 3, 10)]
        ..fire[const c.Cell(1, 2)] = 1
        ..intents[1] = channel;
      final after = before.step(hit, c.Recovery.binary);
      expect(after.actors[1].hp, 5);
      expect(after.actors[1].focus, 0);
      expect(after.fire, isEmpty);
      expect(
        after.events.indexOf('environment'),
        lessThan(after.events.indexOf('harm:1:1')),
      );
    });
  });

  group('independent outcome-sensitive recovery counterexamples', () {
    test('binary can lose every legal zero-Focus corridor path while alternatives escape', () {
      var frontier = [trappedCorridor()];
      var visited = 1;
      for (var cycle = 0; cycle < 6; cycle++) {
        final next = <c.CombatState>[];
        for (final state in frontier) {
          for (final action in state.legalActions()) {
            final after = state.step(action, c.Recovery.binary);
            visited++;
            expect(after.won, isFalse);
            expect(after.player.focus, 0);
            if (!after.ended) next.add(after);
          }
        }
        frontier = next;
      }
      expect(
        frontier,
        isEmpty,
        reason: 'All possible legal continuations died.',
      );

      final partial = play(trappedCorridor(), c.Recovery.partial, [
        channel,
        sear,
        sear,
        channel,
        sear,
        ...exitCorridor,
      ]);
      final steady = play(trappedCorridor(), c.Recovery.steady, [
        channel,
        sear,
        sear,
        sear,
        ...exitCorridor,
      ]);
      expect(partial.won, isTrue);
      expect(steady.won, isTrue);
      expect(
        [partial.player.hp, partial.player.focus, partial.cycle],
        [2, 1, 8],
      );
      expect([steady.player.hp, steady.player.focus, steady.cycle], [3, 0, 7]);
      stdout.writeln(
        'SUSTAIN_INDEPENDENT_CORRIDOR ${jsonEncode({'evidence': 'crafted-counterexample-not-frequency', 'binaryStatesVisited': visited, 'partial': c.outcome(partial), 'steady': c.outcome(steady)})}',
      );
    });

    test(
      'a safe opening changes the next meaningful cast under partial recovery',
      () {
        c.CombatState opening(bool chip) {
          final state = c.CombatState()
            ..actors = [
              c.Fighter(0, const c.Cell(0, 2), 6, team: 0),
              c.Fighter(1, const c.Cell(3, 2), 2, role: 'ranged'),
            ]
            ..kit = ['line', 'cool', 'aegis']
            ..intents[1] = channel;
          if (chip) state.fire[state.player.cell] = 1;
          return state;
        }

        final records = <String, Object>{};
        for (final mode in [c.Recovery.partial, c.Recovery.steady]) {
          final safe = opening(false).step(channel, mode);
          final pressured = opening(true).step(channel, mode);
          const line = c.Command('line', c.Cell(1, 2));
          expect(safe.legalActions().any((a) => a.key == line.key), isTrue);
          expect(
            pressured.legalActions().any((a) => a.key == line.key),
            mode == c.Recovery.steady,
          );
          final safeKill = safe.step(line, mode);
          final pressureKill = mode == c.Recovery.partial
              ? pressured.step(channel, mode).step(line, mode)
              : pressured.step(line, mode);
          expect(safeKill.actors[1].hp, 0);
          expect(pressureKill.actors[1].hp, 0);
          expect(safeKill.player.hp, 6);
          expect(pressureKill.player.hp, mode == c.Recovery.partial ? 3 : 5);
          records[mode.name] = {
            'safeKill': c.outcome(safeKill),
            'pressuredKill': c.outcome(pressureKill),
          };
        }
        stdout.writeln('SUSTAIN_INDEPENDENT_OPENING ${jsonEncode(records)}');
      },
    );

    test('Impulse and Channel can refill while indefinitely leaving the objective unfinished', () {
      var state = duel(focus: 2)..publish();
      for (var i = 0; i < 3; i++) {
        state = state.step(
          c.Command('impulse', state.actors[1].cell),
          c.Recovery.partial,
        );
        state = state.step(channel, c.Recovery.partial);
      }
      expect(state.player.hp, 6);
      expect(state.player.focus, 8);
      expect(state.actors[1].hp, 6);
      expect(state.won, isFalse);
      expect(state.damage, 0);
      expect(state.cycle, 6);
    });
  });

  group('independent progression provenance and development cases', () {
    test('unseen completion survives reload without paying before verified knowledge', () {
      var state = p.ProgressionState(
        worldId: 'independent',
        schedule: p.currentSchedule,
      );
      state = state
          .apply(
            research(
              1,
              p.ResearchKind.problemResolved,
              'whose-spring',
              known: false,
            ),
          )
          .state;
      expect(state.xp, 0);
      state = p.ProgressionState.decode(
        state.encode(),
        expectedWorldId: 'independent',
      );
      state = state
          .apply(
            research(
              2,
              p.ResearchKind.problemEvidence,
              'whose-spring',
              verified: false,
            ),
          )
          .state;
      expect(state.xp, 0);
      final verified = state.apply(
        research(3, p.ResearchKind.problemEvidence, 'whose-spring'),
      );
      expect(verified.xpGained, 3);
      final receipt = verified.state.awards.values.single.toJson();
      final repeated = verified.state.apply(
        research(
          4,
          p.ResearchKind.problemEvidence,
          'whose-spring',
          actor: 'renamed-custodian',
          revision: 99,
        ),
      );
      expect(repeated.xpGained, 0);
      expect(repeated.state.awards.values.single.toJson(), receipt);
      expect(repeated.state.xp, 3);
    });

    test('a failed attempt cannot manufacture completion, while a true historical milestone persists', () {
      p.ProgressionState fresh() => p.ProgressionState(
        worldId: 'independent',
        schedule: p.currentSchedule,
      );
      var failed = fresh()
          .apply(
            research(
              1,
              p.ResearchKind.problemResolved,
              'whose-spring',
              known: false,
              holds: false,
            ),
          )
          .state;
      failed = failed
          .apply(research(2, p.ResearchKind.problemEvidence, 'whose-spring'))
          .state;
      expect(failed.resolvedProblems, isEmpty);
      expect(failed.xp, 0);

      var historical = fresh()
          .apply(
            research(
              1,
              p.ResearchKind.problemResolved,
              'whose-spring',
              known: false,
            ),
          )
          .state;
      historical = historical
          .apply(
            research(
              2,
              p.ResearchKind.problemResolved,
              'whose-spring',
              known: false,
              holds: false,
            ),
          )
          .state;
      expect(historical.xp, 0);
      historical = p.ProgressionState.decode(
        historical.encode(),
        expectedWorldId: 'independent',
      );
      final report = historical.apply(
        research(3, p.ResearchKind.problemEvidence, 'whose-spring'),
      );
      expect(report.xpGained, 3);
      expect(report.state.resolvedProblems, {'whose-spring'});
      // W2 milestones are historical terminal facts, not current occupancy flags.
    });

    test('an altered meaning cannot reuse an already committed event ID', () {
      final initial = p.ProgressionState(
        worldId: 'independent',
        schedule: p.currentSchedule,
      );
      final first = research(1, p.ResearchKind.understood, 'force.landing');
      final state = initial.apply(first).state;
      final before = state.encode();
      final collision = state.apply(
        research(1, p.ResearchKind.understood, 'heat.body'),
      );
      expect(collision.accepted, isFalse);
      expect(collision.reason, 'event-id-collision');
      expect(collision.state.encode(), before);
      expect(state.apply(first).xpGained, 0);
      expect(initial.xp, 0);
    });

    test('a receipt cannot be relabeled to another admitted law on reload', () {
      final initial = p.ProgressionState(
        worldId: 'independent',
        schedule: p.currentSchedule,
      );
      final state = initial
          .apply(research(1, p.ResearchKind.understood, 'force.landing'))
          .state;
      final altered = jsonDecode(state.encode()) as Map<String, dynamic>;
      ((altered['awards'] as List).single as Map<String, dynamic>)['awardId'] =
          'law:heat.body:understood';
      expect(
        () => p.ProgressionState.decode(
          jsonEncode(altered),
          expectedWorldId: 'independent',
        ),
        throwsFormatException,
        reason: 'The source event establishes Force, not the relabeled Heat concept.',
      );
    });

    test(
      'world identity and pinned schedules survive replay and caller mutation',
      () {
        final thresholds = [0, 6, 15, 27];
        final initial = p.ProgressionState(
          worldId: 'independent',
          schedule: p.ProgressionSchedule('pinned-test', thresholds),
        );
        thresholds[1] = 1;
        final learned = initial
            .apply(research(1, p.ResearchKind.understood, 'force.landing'))
            .state;
        expect(learned.level, 1);
        final restored = p.ProgressionState.decode(
          learned.encode(),
          expectedWorldId: 'independent',
        );
        expect(restored.schedule.seenXp, 0);
        expect(
          restored
              .apply(research(2, p.ResearchKind.seen, 'force.landing'))
              .xpGained,
          0,
        );
        final foreign = restored.apply(
          research(2, p.ResearchKind.understood, 'heat.body', world: 'other'),
        );
        expect(foreign.accepted, isFalse);
        expect(foreign.reason, 'wrong-world');
        expect(
          () => p.ProgressionState.decode(
            learned.encode(),
            expectedWorldId: 'other',
          ),
          throwsFormatException,
        );
      },
    );

    test('training cannot consume a later real discovery or create XP', () {
      var state = p.ProgressionState(
        worldId: 'independent',
        schedule: p.stagedSchedule,
      );
      state = state
          .apply(
            research(
              1,
              p.ResearchKind.understood,
              'force.landing',
              training: true,
            ),
          )
          .state;
      expect(state.xp, 0);
      expect(state.knowledge, isEmpty);
      final learned = state.apply(
        research(2, p.ResearchKind.understood, 'force.landing'),
      );
      expect(learned.xpGained, 2);
      expect(learned.state.knowledge['force.landing'], 2);
      final repeated = learned.state.apply(
        research(3, p.ResearchKind.seen, 'force.landing'),
      );
      expect(repeated.xpGained, 0);
    });

    test('development has resource breakpoints without giving resources during respec', () {
      final injured = p.CharacterSheet(level: 2, hp: 4, focus: 2);
      final vital = injured.reallocate([
        p.DevelopmentChoice.vitality,
      ], atRefuge: true);
      final capacity = vital.reallocate([
        p.DevelopmentChoice.capacity,
      ], atRefuge: true);
      expect([vital.hp, vital.focus, vital.maxHp], [4, 2, 7]);
      expect([capacity.hp, capacity.focus, capacity.capacity], [4, 2, 13]);
      expect(
        () => capacity.reallocate([
          p.DevelopmentChoice.vitality,
        ], atRefuge: false),
        throwsStateError,
      );
      expect(p.injuryWindow(6, [2, 2, 2])['survived'], isFalse);
      expect(p.injuryWindow(7, [2, 2, 2])['survived'], isTrue);
      expect(p.resourceWindow(12, [6, 6, 1], 3)['success'], isFalse);
      expect(p.resourceWindow(13, [6, 6, 1], 3)['success'], isTrue);
      expect(p.resourceWindow(12, [6, 6], 2)['success'], isTrue);
      expect(p.resourceWindow(13, [6, 6], 2)['success'], isTrue);
      // These are finite accounting witnesses, not proof of fixture prevalence.
    });
  });
}
