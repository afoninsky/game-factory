import 'package:flutter_test/flutter_test.dart';
import 'package:fuse_garden/game/garden_rules.dart';

void main() {
  test('forecast reading outscores monotonous burn and hoard policies', () {
    const seeds = <int>[
      7,
      19,
      41,
      73,
      101,
      211,
      997,
      1337,
      2026,
      8080,
      9999,
      12001,
    ];

    final immediate = evaluate(seeds, TestPolicy.immediate);
    final forecastAware = evaluate(seeds, TestPolicy.forecastAware);
    final hoard = evaluate(seeds, TestPolicy.hoard);

    expect(forecastAware.completed, greaterThanOrEqualTo(immediate.completed));
    expect(forecastAware.averageScore, greaterThan(immediate.averageScore));
    expect(
      forecastAware.averageSteps,
      greaterThanOrEqualTo(immediate.averageSteps),
    );
    expect(forecastAware.completed, greaterThan(hoard.completed));
  });
}

enum TestPolicy { immediate, forecastAware, hoard }

final class PolicyMetrics {
  const PolicyMetrics({
    required this.completed,
    required this.averageScore,
    required this.averageSteps,
  });

  final int completed;
  final double averageScore;
  final double averageSteps;
}

PolicyMetrics evaluate(List<int> seeds, TestPolicy policy) {
  var completed = 0;
  var score = 0;
  var steps = 0;
  for (final seed in seeds) {
    final result = play(seed, policy);
    if (result.outcome == SeasonOutcome.complete) completed++;
    score += result.score;
    steps += result.step;
  }
  return PolicyMetrics(
    completed: completed,
    averageScore: score / seeds.length,
    averageSteps: steps / seeds.length,
  );
}

GardenState play(int seed, TestPolicy policy) {
  final rules = GardenRules(XorShiftRandom(seed));
  var state = rules.create(seed);
  while (state.isActive) {
    GardenPosition? best;
    var bestPoints = 0;
    for (var row = 0; row < gardenRows; row++) {
      for (var column = 0; column < gardenColumns; column++) {
        final position = GardenPosition(row, column);
        final points = rules.previewPoints(state, position);
        if (points > bestPoints) {
          best = position;
          bestPoints = points;
        }
      }
    }
    final forecast = state.forecast;
    if (policy == TestPolicy.forecastAware &&
        forecast != null &&
        forecast.target.isOuterRing) {
      final sourceComponent = rules.connectedLiveCells(state, forecast.source);
      final matureSource = sourceComponent.where(
        (cell) => state.stageAt(cell) == CellStage.mature,
      );
      if (matureSource.isNotEmpty) {
        state = rules.burn(state, matureSource.first);
      }
    } else {
      final threshold = switch (policy) {
        TestPolicy.immediate => 1,
        TestPolicy.forecastAware => 9,
        TestPolicy.hoard => 36,
      };
      if (best != null && bestPoints >= threshold) {
        state = rules.burn(state, best);
      }
    }
    state = rules.advance(state);
  }
  return state;
}
