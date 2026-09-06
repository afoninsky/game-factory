import 'dart:io';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';

import '../../tool/magic_research/model.dart';

void main() {
  test('exposure accounting rejects the additive multiplier exploit', () {
    var count = 0;
    var maxNaive = 0.0, maxPriced = 0.0;
    for (var magnitude = 1; magnitude <= 6; magnitude++) {
      for (var targets = 1; targets <= 5; targets++) {
        for (var pulses = 1; pulses <= 6; pulses++) {
          for (var reach = 0; reach <= 2; reach++) {
            final output = magnitude * targets * pulses;
            final naive =
                (magnitude + 1) ~/ 2 + targets - 1 + pulses - 1 + reach;
            final priced = exposureCost(
              magnitude,
              targets,
              pulses,
              reach: reach,
            );
            maxNaive = math.max(maxNaive, output / naive);
            maxPriced = math.max(maxPriced, output / priced);
            expect(output / priced, lessThanOrEqualTo(2));
            count++;
          }
        }
      }
    }
    expect(maxNaive, greaterThan(10));
    stdout.writeln(
      'PRICING_REPORT ${reportJson({'cases': count, 'maxNaiveDamagePerFocus': maxNaive, 'maxBoundedDamagePerFocus': maxPriced})}',
    );
  });

  test('new DoT gives a response window; refresh never postpones ticks', () {
    final s = Arena()..foes = [Unit(1, const Point(1, 1), 10)];
    final applied = s.step(const Action('smoulder', Point(1, 1)));
    expect(applied.foes.single.hp, 10);
    final refreshed = applied.step(const Action('smoulder', Point(1, 1)));
    expect(refreshed.foes.single.hp, 9);
    expect(refreshed.foes.single.burn!.ticks, 2);
    final burn = Burn(2, 1, 4)..apply(1, 99, 90);
    expect(burn.ticks, 1);
    expect(burn.nextCycle, 4);
    final strengthened = Burn(1, 2, 4)..apply(2, 3, 5);
    expect(strengthened.damage, 2);
    expect(strengthened.ticks, 3);
    expect(strengthened.nextCycle, 4);
    // A later equal refresh preserves the earlier due boundary too.
    strengthened.apply(2, 4, 8);
    expect(strengthened.ticks, 4);
    expect(strengthened.nextCycle, 4);
  });

  test('heat exposure aggregates; extra actors do not accelerate it', () {
    for (final extra in [0, 1, 3]) {
      final s = Arena()
        ..hero = const Point(0, 0)
        ..foes = [
          Unit(0, const Point(3, 3), 10)..burn = Burn(1, 3, 1),
          for (var i = 0; i < extra; i++) Unit(i + 1, Point(6, i), 10),
        ]
        ..terrain[const Point(2, 3)] = 'fire';
      final after = s.step(const Action('wait'));
      expect(after.foes.first.hp, 9);
      expect(after.foes.first.burn!.ticks, 2);
    }
  });

  test(
    'trap arms later, consumes before payload, and shares maintained slot',
    () {
      final s = Arena()..foes = [Unit(1, const Point(3, 1), 10)];
      final placed = s.step(const Action('sigil', Point(1, 1)));
      expect(placed.triggers, 0);
      final trigger = placed.step(const Action('wait'));
      expect(trigger.triggers, 1);
      expect(trigger.trap, isNull);
      final next = trigger.step(const Action('wait'));
      expect(next.triggers, 1);
      expect(next.triggerApplications, 1);
      final replaced = placed.step(const Action('aegis', Point(0, 1)));
      expect(replaced.trap, isNull);
      expect(replaced.triggers, 0);
    },
  );

  test('blocked push does not interrupt; successful push into water does', () {
    final s = Arena()..foes = [Unit(1, const Point(1, 1), 10)];
    final blocked = s.copy()..terrain[const Point(2, 1)] = 'wall';
    final failure = blocked.step(const Action('impulse', Point(1, 1)));
    expect(failure.interrupts, 0);
    expect(failure.hp, 5);
    s.terrain[const Point(2, 1)] = 'water';
    final success = s.step(const Action('impulse', Point(1, 1)));
    expect(success.interrupts, 1);
    expect(success.hp, 6);
    expect(success.foes.single.hp, 9);
  });

  test('waiting and protection cannot create focus or free damage', () {
    final s = Arena()..foes = [Unit(1, const Point(1, 1), 100)];
    var state = s;
    for (var i = 0; i < 6; i++) {
      state = state.step(const Action('aegis', Point(0, 1)));
    }
    expect(state.focus, 0);
    expect(state.dealt, 0);
    final after = state.step(const Action('wait'));
    expect(after.focus, 0);
  });

  test('fixed same-seed policy experiment and deterministic replay', () {
    final a = runTrial(10101, ['sear', 'impulse', 'aegis'], 'adaptive2');
    final b = runTrial(10101, ['sear', 'impulse', 'aegis'], 'adaptive2');
    expect(reportJson(a), reportJson(b));
    final report = experiment();
    final trials = report['trials']! as List<Map<String, Object>>;
    expect(trials, hasLength(1728));
    for (final t in trials) {
      expect(t['focus'] as int, greaterThanOrEqualTo(0));
      expect(t['triggers'], t['triggerApplications']);
      expect(t['enemyCasts'] as int, lessThanOrEqualTo(9));
    }
    stdout.writeln('MAGIC_REPORT ${reportJson(report)}');
  }, timeout: const Timeout(Duration(minutes: 8)));
}
