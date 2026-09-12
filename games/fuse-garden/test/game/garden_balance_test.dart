import 'package:flutter_test/flutter_test.dart';
import 'package:fuse_garden/game/garden_rules.dart';

void main() {
  test('reading score, routes, and forecast beats one-note policies', () {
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

    final wait = evaluate(seeds, TestPolicy.wait);
    final immediate = evaluate(seeds, TestPolicy.immediate);
    final forecastOnly = evaluate(seeds, TestPolicy.forecastOnly);
    final stateAware = evaluate(seeds, TestPolicy.stateAware);

    expect(wait.completed, 0);
    expect(wait.breached, seeds.length);
    expect(immediate.completed, 0);
    expect(stateAware.completed, greaterThan(forecastOnly.completed));
    expect(stateAware.completed, greaterThanOrEqualTo(10));
    expect(
      wait.activeStepsWithoutForecast +
          immediate.activeStepsWithoutForecast +
          forecastOnly.activeStepsWithoutForecast +
          stateAware.activeStepsWithoutForecast,
      0,
    );
  });
}

enum TestPolicy { wait, immediate, forecastOnly, stateAware }

final class PolicyMetrics {
  const PolicyMetrics({
    required this.completed,
    required this.breached,
    required this.choked,
    required this.shortfall,
    required this.averageScore,
    required this.averageSteps,
    required this.averageActions,
    required this.activeStepsWithoutForecast,
  });

  final int completed;
  final int breached;
  final int choked;
  final int shortfall;
  final double averageScore;
  final double averageSteps;
  final double averageActions;
  final int activeStepsWithoutForecast;
}

PolicyMetrics evaluate(List<int> seeds, TestPolicy policy) {
  var completed = 0;
  var breached = 0;
  var choked = 0;
  var shortfall = 0;
  var score = 0;
  var steps = 0;
  var actions = 0;
  var activeStepsWithoutForecast = 0;
  for (final seed in seeds) {
    final result = _play(seed, policy);
    completed += result.state.outcome == SeasonOutcome.complete ? 1 : 0;
    breached += result.state.outcome == SeasonOutcome.breach ? 1 : 0;
    choked += result.state.outcome == SeasonOutcome.choked ? 1 : 0;
    shortfall += result.state.outcome == SeasonOutcome.shortfall ? 1 : 0;
    score += result.state.score;
    steps += result.state.step;
    actions += result.actions;
    activeStepsWithoutForecast += result.activeStepsWithoutForecast;
  }
  return PolicyMetrics(
    completed: completed,
    breached: breached,
    choked: choked,
    shortfall: shortfall,
    averageScore: score / seeds.length,
    averageSteps: steps / seeds.length,
    averageActions: actions / seeds.length,
    activeStepsWithoutForecast: activeStepsWithoutForecast,
  );
}

final class _PlayResult {
  const _PlayResult(this.state, this.actions, this.activeStepsWithoutForecast);

  final GardenState state;
  final int actions;
  final int activeStepsWithoutForecast;
}

_PlayResult _play(int seed, TestPolicy policy) {
  final rules = GardenRules(XorShiftRandom(seed));
  var state = rules.create(seed);
  var actions = 0;
  var activeStepsWithoutForecast = 0;
  while (state.isActive) {
    if (state.forecast == null) activeStepsWithoutForecast++;
    GardenPosition? choice;
    switch (policy) {
      case TestPolicy.wait:
        break;
      case TestPolicy.immediate:
        choice = _bestGather(rules, state);
        break;
      case TestPolicy.forecastOnly:
        if (state.forecast?.target.isOuterRing == true) {
          choice = state.forecast!.source;
        }
        break;
      case TestPolicy.stateAware:
        final outlook = rules.outlook(state);
        if (outlook.waitEndsRun) {
          choice = outlook.rescuePosition;
        } else {
          final best = _bestGather(rules, state);
          if (best != null && rules.previewPoints(state, best) >= 49) {
            choice = best;
          }
        }
        break;
    }
    if (choice != null) {
      final gathered = rules.burn(state, choice);
      if (!identical(gathered, state)) actions++;
      state = gathered;
    }
    state = rules.advance(state);
  }
  return _PlayResult(state, actions, activeStepsWithoutForecast);
}

GardenPosition? _bestGather(GardenRules rules, GardenState state) {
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
  return best;
}
