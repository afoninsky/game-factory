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
      final level = factory.generate(difficulty, 42);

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
  });

  test('seed parity varies routing while keeping its proof', () {
    final even = factory.generate(PulseDifficulty.easy, 12);
    final odd = factory.generate(PulseDifficulty.easy, 13);
    final evenB = even.puzzle.nodes['B']! as SwitchNode;
    final oddB = odd.puzzle.nodes['B']! as SwitchNode;

    expect(evenB.initialState, isNot(oddB.initialState));
    expect(
      even.puzzle.pulses.first.targetExitId,
      isNot(odd.puzzle.pulses.first.targetExitId),
    );
    expect(rules.run(even.puzzle, even.certifiedSolution).succeeded, isTrue);
    expect(rules.run(odd.puzzle, odd.certifiedSolution).succeeded, isTrue);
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
}
