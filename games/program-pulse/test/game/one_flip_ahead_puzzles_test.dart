import 'package:flutter_test/flutter_test.dart';
import 'package:one_flip_ahead/game/one_flip_ahead_puzzles.dart';
import 'package:one_flip_ahead/game/one_flip_ahead_rules.dart';

void main() {
  const factory = OneFlipAheadPuzzleFactory();
  const rules = OneFlipAheadRules();

  test('every difficulty is non-trivial and solver-certified', () {
    const expectedMinimum = <PulseDifficulty, int>{
      PulseDifficulty.tutorial: 1,
      PulseDifficulty.easy: 2,
      PulseDifficulty.normal: 2,
      PulseDifficulty.hard: 4,
    };
    for (final difficulty in PulseDifficulty.values) {
      final level = factory.generate(difficulty, 40);

      expect(
        rules.run(level.puzzle, const <FlipCommand>[]).succeeded,
        isFalse,
        reason: difficulty.name,
      );
      expect(
        rules.run(level.puzzle, level.certifiedSolution).succeeded,
        isTrue,
        reason: difficulty.name,
      );
      expect(
        level.puzzle.optimalCommandCount,
        expectedMinimum[difficulty],
        reason: difficulty.name,
      );
    }
  });

  test('same versioned seed reconstructs identical board and plan', () {
    final first = factory.generate(PulseDifficulty.normal, 90210);
    final replay = factory.generate(PulseDifficulty.normal, 90210);

    expect(
      first.puzzle.pulses.map((pulse) => pulse.targetExitId),
      replay.puzzle.pulses.map((pulse) => pulse.targetExitId),
    );
    expect(
      first.puzzle.switches.map((node) => node.initialState),
      replay.puzzle.switches.map((node) => node.initialState),
    );
    expect(first.certifiedSolution, replay.certifiedSolution);
    expect(first.nodePositions, replay.nodePositions);
    expect(first.templateId, replay.templateId);
    expect(first.templateName, replay.templateName);
  });

  test(
    'the shift pool exposes eight named solver-validated route templates',
    () {
      final levels = <OneFlipAheadLevel>[
        factory.generate(PulseDifficulty.tutorial, 101),
        factory.generate(PulseDifficulty.easy, 40),
        factory.generate(PulseDifficulty.easy, 41),
        factory.generate(PulseDifficulty.normal, 40),
        factory.generate(PulseDifficulty.normal, 41),
        factory.generate(PulseDifficulty.hard, 42),
        factory.generate(PulseDifficulty.hard, 43),
        factory.generate(PulseDifficulty.hard, 44),
      ];

      expect(levels.map((level) => level.templateId).toSet(), hasLength(8));
      expect(levels.map((level) => level.templateName).toSet(), hasLength(8));
      for (final level in levels) {
        expect(level.templateName, isNotEmpty);
        expect(
          rules.run(level.puzzle, level.certifiedSolution).succeeded,
          isTrue,
          reason: level.templateId,
        );
        expect(
          () => const OneFlipAheadLevelValidator().validate(level),
          returnsNormally,
          reason: level.templateId,
        );
      }
    },
  );

  test('seed parity varies routing while keeping its proof', () {
    final even = factory.generate(PulseDifficulty.easy, 12);
    final odd = factory.generate(PulseDifficulty.easy, 13);
    final evenB = even.puzzle.nodes['B']! as SwitchNode;
    final oddB = odd.puzzle.nodes['B']! as SwitchNode;
    final evenA = even.puzzle.nodes['A']! as SwitchNode;
    final oddA = odd.puzzle.nodes['A']! as SwitchNode;

    expect(evenB.initialState, isNot(oddB.initialState));
    expect(evenA.initialState, isNot(oddA.initialState));
    expect(
      even.puzzle.pulses.first.targetExitId,
      isNot(odd.puzzle.pulses.first.targetExitId),
    );
    expect(rules.run(even.puzzle, even.certifiedSolution).succeeded, isTrue);
    expect(rules.run(odd.puzzle, odd.certifiedSolution).succeeded, isTrue);
    expect(even.certifiedSolution, hasLength(2));
    expect(odd.certifiedSolution, hasLength(3));
  });

  test('normal and hard retain a deterministic collision witness', () {
    for (final difficulty in <PulseDifficulty>[
      PulseDifficulty.normal,
      PulseDifficulty.hard,
    ]) {
      final level = factory.generate(difficulty, 24);
      final result = rules.run(level.puzzle, level.collisionWitness!);

      expect(result.succeeded, isFalse);
      expect(result.failure?.kind, PulseFailureKind.collision);
      expect(result.failure?.beat, 3);
      expect(result.failure?.pulseIds, <String>['circle-2', 'diamond-3']);
    }
  });

  test('target variants require different minimum programs', () {
    final first = factory.generate(PulseDifficulty.normal, 40);
    final reversed = factory.generate(PulseDifficulty.normal, 42);

    expect(
      first.puzzle.pulses.map((pulse) => pulse.targetExitId),
      isNot(reversed.puzzle.pulses.map((pulse) => pulse.targetExitId)),
    );
    expect(first.certifiedSolution, hasLength(2));
    expect(reversed.certifiedSolution, hasLength(3));
  });

  test('rejected generated candidates recover to a known-good seed', () {
    final guarded = OneFlipAheadPuzzleFactory(
      candidateGate: (difficulty, seed, puzzle) => seed != 13,
    );

    final level = guarded.generate(PulseDifficulty.easy, 13);

    expect(level.requestedSeed, 13);
    expect(level.seed, 200);
    expect(level.usedFallback, isTrue);
    expect(rules.run(level.puzzle, level.certifiedSolution).succeeded, isTrue);
  });

  test('named state-blind policies all lose on the prototype suite', () {
    final suite = <OneFlipAheadLevel>[
      for (final difficulty in PulseDifficulty.values)
        for (final seed in <int>[40, 41, 42, 43])
          factory.generate(difficulty, seed),
    ];

    expect(
      () => const OneFlipAheadPolicyAudit().validateSuite(suite),
      returnsNormally,
    );
    for (final policy in PulseSimplePolicy.values) {
      expect(
        suite.any(
          (level) => !rules
              .run(
                level.puzzle,
                const OneFlipAheadPolicyAudit().planFor(policy, level),
              )
              .succeeded,
        ),
        isTrue,
        reason: policy.name,
      );
    }
  });
}
