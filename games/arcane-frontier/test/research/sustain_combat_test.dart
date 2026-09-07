import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../../tool/sustain_research/combat.dart';

CombatState adjacent({int hp = 6, int focus = 0}) => CombatState()
  ..actors = [
    Fighter(0, const Cell(2, 2), hp, team: 0, focus: focus),
    Fighter(1, const Cell(3, 2), 8),
  ]
  ..intents = {1: const Command('contact', Cell(2, 2))};

void main() {
  test('three recovery rules differ only at their declared gain boundary', () {
    final expected = {
      Recovery.binary: 0,
      Recovery.partial: 2,
      Recovery.steady: 3,
    };
    for (final mode in Recovery.values) {
      final s = adjacent().step(const Command('channel'), mode);
      expect(s.player.hp, 5);
      expect(s.player.focus, expected[mode]);
      expect(
        s.events.indexOf('environment'),
        lessThan(s.events.indexOf('recovery:0:${expected[mode]}')),
      );
      final clean = CombatState().step(const Command('channel'), mode);
      expect(clean.player.focus, mode == Recovery.steady ? 3 : 4);
    }
  });

  test(
    'HP harm before an NPC opportunity interrupts its published Channel',
    () {
      final s = adjacent(focus: 1)..intents = {1: const Command('channel')};
      final after = s.step(const Command('sear', Cell(3, 2)), Recovery.binary);
      expect(after.byId(1)!.hp, 6);
      expect(after.byId(1)!.focus, 0);
      expect(after.events, contains('act:1:channel'));
      expect(after.npcAttempts, 1);
    },
  );

  test('displacement cancels an unspent opportunity before Channel begins', () {
    final s = adjacent(focus: 2)..intents = {1: const Command('channel')};
    for (final mode in Recovery.values) {
      final after = s.step(const Command('impulse', Cell(3, 2)), mode);
      expect(after.byId(1)!.cell, const Cell(4, 2));
      expect(after.byId(1)!.focus, 0);
      expect(after.npcAttempts, 0);
      expect(after.events, isNot(contains('act:1:channel')));
    }
  });

  test('a later successful push cancels player recovery in every mode', () {
    final s = adjacent()..intents = {1: const Command('impulse', Cell(2, 2))};
    s.byId(1)!.focus = 2;
    for (final mode in Recovery.values) {
      final after = s.step(const Command('channel'), mode);
      expect(after.player.cell, const Cell(1, 2));
      expect(after.player.focus, 0);
      expect(after.displacedInterrupted, 1);
    }
  });

  test(
    'environment and death precede recovery without skipping the boundary',
    () {
      for (final mode in Recovery.values) {
        final s = adjacent(hp: 1)..fire = {const Cell(2, 2): 3};
        final after = s.step(const Command('channel'), mode);
        expect(after.player.hp, 0);
        expect(after.player.focus, 0);
        expect(after.fire[const Cell(2, 2)], 2);
        expect(after.events, contains('environment'));
      }
      final burning = CombatState()..fire = {const Cell(0, 2): 2};
      expect(
        burning.step(const Command('channel'), Recovery.binary).player.focus,
        0,
      );
      expect(
        burning.step(const Command('channel'), Recovery.partial).player.focus,
        2,
      );
    },
  );

  test('Channel releases owned protection but preserves an external ward', () {
    final own = adjacent()..wards = [Ward(0, 0, 3, 5)];
    final vulnerable = own.step(const Command('channel'), Recovery.binary);
    expect(vulnerable.player.focus, 0);
    expect(vulnerable.player.hp, 5);
    expect(vulnerable.wards, isEmpty);
    final external = adjacent()..wards = [Ward(1, 0, 3, 5)];
    final protected = external.step(const Command('channel'), Recovery.binary);
    expect(protected.player.focus, 4);
    expect(protected.player.hp, 6);
    expect(protected.wards.single.pool, 2);
  });

  test(
    'ward expiry protects casting and two subsequent environment boundaries',
    () {
      var s = CombatState()..player.focus = 2;
      s = s.step(const Command('aegis', Cell(0, 2)), Recovery.binary);
      expect(s.wards.single.expires, 2);
      s = s.step(const Command('wait'), Recovery.binary);
      expect(s.wards, hasLength(1));
      s = s.step(const Command('wait'), Recovery.binary);
      expect(s.wards, isEmpty);
    },
  );

  test('blocked push pays but does not cancel an opponent opportunity', () {
    final s = adjacent(focus: 2)..walls = {const Cell(4, 2)};
    final after = s.step(const Command('impulse', Cell(3, 2)), Recovery.binary);
    expect(after.player.focus, 0);
    expect(after.player.hp, 5);
    expect(after.byId(1)!.cell, const Cell(3, 2));
  });

  test(
    'target cells stay fixed; diagonal contact cannot cross a solid corner',
    () {
      final moved = adjacent().step(
        const Command('move', Cell(1, 1)),
        Recovery.binary,
      );
      expect(moved.player.hp, 6);
      final blocked = adjacent()..walls = {const Cell(2, 1)};
      expect(
        blocked.legalActions().any(
          (a) => a.key == const Command('move', Cell(1, 1)).key,
        ),
        isFalse,
      );
      expect(blocked.ray(const Cell(2, 2), const Cell(1, 1)), isEmpty);
    },
  );

  test(
    'Wait cannot create Focus and a full-pool Channel cannot spend a cycle',
    () {
      final s = CombatState()..player.focus = 12;
      expect(s.legalActions().any((a) => a.kind == 'channel'), isFalse);
      expect(
        () => s.step(const Command('channel'), Recovery.binary),
        throwsArgumentError,
      );
      final after = s.step(const Command('wait'), Recovery.binary);
      expect(after.player.focus, 12);
      expect(after.cycle, 1);
    },
  );

  test(
    'Cool consumes one Focus and the actual finite environmental source',
    () {
      final s = CombatState()
        ..kit = ['cool', 'sear', 'impulse']
        ..fire = {const Cell(1, 2): 4}
        ..player.focus = 1;
      final after = s.step(const Command('cool', Cell(1, 2)), Recovery.binary);
      expect(after.player.focus, 0);
      expect(after.fire, isEmpty);
      expect(after.utility, 1);
      expect(s.fire[const Cell(1, 2)], 4);
    },
  );

  test(
    'experiment records negative balance outcomes without asserting a winner',
    () {
      final a = runTrial(1009, 'cover', 0, 'informed', Recovery.binary);
      final b = runTrial(1009, 'cover', 0, 'informed', Recovery.binary);
      expect(jsonEncode(a), jsonEncode(b));
      final report = experiment();
      final rows = report['trials']! as List<Map<String, Object>>;
      expect(rows, hasLength(5184));
      final seeds = <String, Set<int>>{'development': {}, 'holdout': {}};
      for (final row in rows) {
        seeds[row['split']]!.add(row['seed']! as int);
        expect(row['focus'], inInclusiveRange(0, 12));
        expect(row['hp'], inInclusiveRange(0, 6));
        expect(row['cycles'], lessThanOrEqualTo(24));
        expect(
          row['result'],
          isIn(['success', 'death', 'objectiveLost', 'unfinished']),
        );
      }
      expect(seeds['development']!.intersection(seeds['holdout']!), isEmpty);
      final chains = report['chains']! as List<Map<String, Object>>;
      expect(chains, hasLength(6));
      for (final row in chains) {
        expect(row['totalCycles'], lessThanOrEqualTo(240));
      }
      stdout.writeln('SUSTAIN_COMBAT_REPORT ${jsonEncode(report)}');
    },
    timeout: const Timeout(Duration(minutes: 8)),
  );
}
