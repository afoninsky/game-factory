import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../../tool/magic_research/laws.dart';
import '../../tool/magic_research/model.dart';

void main() {
  test('new material reuses existing cooling and heating operations', () {
    final laws = MaterialLaws({
      'water': const MaterialDef(freezeTo: 'ice'),
      'ice': const MaterialDef(meltTo: 'water'),
      'wood': const MaterialDef(fuel: true),
      'spent': const MaterialDef(),
      // Extension adds records, not a material-ID switch in the resolver.
      'wax': const MaterialDef(meltTo: 'liquid-wax'),
      'liquid-wax': const MaterialDef(freezeTo: 'wax'),
      'linen': const MaterialDef(fuel: true),
    });
    expect(laws.apply('linen', 'heat'), 'spent');
    expect(laws.apply(laws.apply('wax', 'heat'), 'cool'), 'wax');
    expect(laws.apply('water', 'cool'), 'ice');
    expect(() => laws.apply('unknown', 'heat'), throwsArgumentError);
  });

  test(
    'causal discovery is idempotent, practice excluded, prior work counts',
    () {
      final knowledge = Knowledge();
      for (var i = 0; i < 1000; i++) {
        knowledge.observe(
          'thermal.freeze',
          'water',
          'ice',
          informative: true,
          practice: false,
        );
        knowledge.observe(
          'cast',
          'empty',
          'unchanged',
          informative: false,
          practice: false,
        );
        knowledge.observe(
          'force.displace',
          'open',
          'moved',
          informative: true,
          practice: true,
        );
      }
      expect(knowledge.observations, {'thermal.freeze:water:ice'});
      expect(
        knowledge.objective('archive.question', {'thermal.freeze:water:ice'}),
        isTrue,
      );
      expect(
        knowledge.objective('archive.question', {'thermal.freeze:water:ice'}),
        isFalse,
      );
      expect(
        knowledge.observe(
          'force.displace',
          'blocked',
          'unchanged',
          informative: true,
          practice: false,
        ),
        isTrue,
      );
      expect(
        knowledge.objective('archive.question', {'thermal.freeze:water:ice'}),
        isFalse,
      );
    },
  );

  test('archive has a zero-focus route and a shorter spell-created route', () {
    final dry = archiveSolution(cold: false, focus: 0)!;
    final frozen = archiveSolution(cold: true, focus: 3)!;
    expect(dry, hasLength(6));
    expect(frozen, hasLength(5));
    expect(archiveSolution(cold: false, focus: 0, directOnly: true), isNull);
    expect(
      archiveSolution(cold: true, focus: 3, directOnly: true),
      hasLength(5),
    );
    stdout.writeln(
      'ARCHIVE_REPORT ${reportJson({'dryRoute': dry, 'coldRoute': frozen, 'cases': 4})}',
    );
  });

  test(
    'caster spends on a miss and has a useful resource-exhaustion fallback',
    () {
      final s = Arena()..foes = [Unit(1, const Point(3, 1), 10, caster: true)];
      final dodged = s.step(const Action('move', Point(0, 0)));
      expect(dodged.enemyCasts, 1);
      expect(dodged.foes.single.focus, 4);
      expect(dodged.hp, 6);
      final depleted = s.copy();
      depleted.foes.single.focus = 0;
      final after = depleted.step(const Action('wait'));
      expect(after.foes.single.pos, isNot(const Point(3, 1)));
      expect(after.enemyCasts, 0);
    },
  );

  test('illegal geometry and insufficient focus leave caller state intact', () {
    final s = Arena()..foes = [Unit(1, const Point(3, 1), 10)];
    expect(
      () => s.step(const Action('sear', Point(6, 3))),
      throwsArgumentError,
    );
    s.focus = 0;
    expect(
      () => s.step(const Action('aegis', Point(0, 1))),
      throwsArgumentError,
    );
    expect(s.cycle, 0);
    expect(s.focus, 0);
    expect(s.hp, 6);
  });
}
