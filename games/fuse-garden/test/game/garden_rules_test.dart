import 'package:flutter_test/flutter_test.dart';
import 'package:fuse_garden/game/garden_rules.dart';

void main() {
  group('GardenRules', () {
    test('starts from two rooted mature buds with one visible forecast', () {
      final state = GardenRules(XorShiftRandom(7)).create(7);

      expect(state.stageAt(const GardenPosition(2, 2)), CellStage.mature);
      expect(state.stageAt(const GardenPosition(4, 3)), CellStage.mature);
      expect(state.flowerKindAt(const GardenPosition(2, 2)), isNotNull);
      expect(state.forecast, isNotNull);
      expect(state.step, 0);
      expect(state.score, 0);
    });

    test('only a mature tap burns and scores once', () {
      final rules = GardenRules(XorShiftRandom(7));
      final start = rules.create(7);

      expect(
        identical(rules.burn(start, const GardenPosition(2, 1)), start),
        isTrue,
      );

      final burned = rules.burn(start, const GardenPosition(2, 2));
      expect(burned.score, 1);
      expect(burned.bestBurn, 1);
      expect(burned.lastBurn?.matureCount, 1);
      expect(burned.stageAt(const GardenPosition(2, 2)), CellStage.empty);
      expect(burned.stageAt(const GardenPosition(4, 3)), CellStage.mature);
      expect(burned.stageAt(const GardenPosition(2, 1)), CellStage.empty);
    });

    test('accepts at most one burn between automatic steps', () {
      final rules = GardenRules(XorShiftRandom(11));
      final first = const GardenPosition(2, 2);
      final second = const GardenPosition(4, 3);
      final state = fixture(<GardenPosition, CellStage>{
        first: CellStage.mature,
        second: CellStage.mature,
      });

      final burned = rules.burn(state, first);
      expect(burned.burnUsedThisStep, isTrue);
      expect(identical(rules.burn(burned, second), burned), isTrue);

      final advanced = rules.advance(burned);
      expect(advanced.burnUsedThisStep, isFalse);
      expect(identical(rules.burn(advanced, second), advanced), isFalse);
    });

    test('mature non-root growth becomes ash while young growth clears', () {
      final rules = GardenRules(XorShiftRandom(1));
      final state = fixture(<GardenPosition, CellStage>{
        GardenPosition(3, 2): CellStage.mature,
        GardenPosition(3, 3): CellStage.young,
        GardenPosition(4, 3): CellStage.mature,
      });

      final burned = rules.burn(state, const GardenPosition(3, 2));

      expect(burned.score, 4);
      expect(burned.stageAt(const GardenPosition(3, 2)), CellStage.ash);
      expect(burned.flowerKindAt(const GardenPosition(3, 2)), isNull);
      expect(burned.stageAt(const GardenPosition(3, 3)), CellStage.empty);
      expect(burned.flowerKindAt(const GardenPosition(3, 3)), isNull);
      expect(burned.stageAt(const GardenPosition(4, 3)), CellStage.empty);
    });

    test('burning the forecast source cancels exactly that growth', () {
      final rules = GardenRules(XorShiftRandom(2));
      final source = const GardenPosition(2, 2);
      final target = const GardenPosition(1, 2);
      final state = fixture(<GardenPosition, CellStage>{
        source: CellStage.mature,
      }, forecast: GrowthForecast(source: source, target: target));

      final advanced = rules.advance(rules.burn(state, source));

      expect(advanced.stageAt(target), CellStage.empty);
      expect(advanced.step, 1);
    });

    test(
      'outlook reports canceled growth and scheduled root sprouts exactly',
      () {
        final rules = GardenRules(XorShiftRandom(2));
        final source = const GardenPosition(2, 2);
        final target = const GardenPosition(1, 2);
        final state = fixture(<GardenPosition, CellStage>{
          source: CellStage.mature,
        }, forecast: GrowthForecast(source: source, target: target));

        final canceled = rules.outlook(rules.burn(state, source));
        expect(canceled.budsOpening, 0);
        expect(canceled.forecastWillPlant, isFalse);
        expect(canceled.rootsSprouting, 0);

        final rootStep = fixture(<GardenPosition, CellStage>{}, step: 2);
        final sprouting = rules.outlook(rootStep);
        expect(sprouting.budsOpening, 0);
        expect(sprouting.forecastWillPlant, isFalse);
        expect(sprouting.rootsSprouting, rootBeds.length);
      },
    );

    test(
      'a safe forecast matures survivors before adding its young target',
      () {
        final rules = GardenRules(XorShiftRandom(3));
        final source = const GardenPosition(2, 2);
        final young = const GardenPosition(2, 3);
        final target = const GardenPosition(1, 2);
        final state = fixture(
          <GardenPosition, CellStage>{
            source: CellStage.mature,
            young: CellStage.young,
          },
          flowerKinds: <GardenPosition, FlowerKind>{
            source: FlowerKind.blue,
            young: FlowerKind.purple,
          },
          forecast: GrowthForecast(source: source, target: target),
        );

        final advanced = rules.advance(state);

        expect(advanced.stageAt(young), CellStage.mature);
        expect(advanced.flowerKindAt(young), FlowerKind.purple);
        expect(advanced.stageAt(target), CellStage.young);
        expect(advanced.flowerKindAt(target), FlowerKind.blue);
      },
    );

    test('an uncancelled outer-ring target ends in breach', () {
      final rules = GardenRules(XorShiftRandom(4));
      final source = const GardenPosition(1, 2);
      final target = const GardenPosition(0, 2);
      final state = fixture(<GardenPosition, CellStage>{
        source: CellStage.mature,
      }, forecast: GrowthForecast(source: source, target: target));

      final advanced = rules.advance(state);

      expect(advanced.outcome, SeasonOutcome.breach);
      expect(advanced.stageAt(target), CellStage.empty);
    });

    test('the first five forecasts keep onboarding growth inside the ring', () {
      final rules = GardenRules(XorShiftRandom(73));
      var state = rules.create(73);

      while (state.step < breachForecastGraceSteps) {
        expect(state.forecast, isNotNull);
        expect(state.forecast!.target.isOuterRing, isFalse);
        state = rules.advance(state);
      }
    });

    test('empty roots sprout every third completed step', () {
      final rules = GardenRules(XorShiftRandom(5));
      final root = const GardenPosition(2, 2);
      final state = fixture(
        <GardenPosition, CellStage>{},
        step: 2,
        forecast: const GrowthForecast(
          source: GardenPosition(4, 3),
          target: GardenPosition(4, 4),
        ),
      );

      final advanced = rules.advance(state);

      expect(advanced.step, 3);
      expect(advanced.stageAt(root), CellStage.young);
      expect(advanced.flowerKindAt(root), isNotNull);
      expect(advanced.stageAt(const GardenPosition(4, 3)), CellStage.young);
    });

    test('no legal adjacent edge ends the run as choked', () {
      final rules = GardenRules(XorShiftRandom(5));
      final source = const GardenPosition(3, 2);
      final state = fixture(<GardenPosition, CellStage>{
        source: CellStage.mature,
        GardenPosition(2, 2): CellStage.ash,
        GardenPosition(3, 1): CellStage.ash,
        GardenPosition(3, 3): CellStage.ash,
        GardenPosition(4, 2): CellStage.ash,
      });

      final advanced = rules.advance(state);

      expect(advanced.outcome, SeasonOutcome.choked);
      expect(advanced.forecast, isNull);
      expect(
        advanced.cells.where((stage) => stage == CellStage.young),
        isEmpty,
      );
    });

    test('the final growth completes only after reaching the target', () {
      final rules = GardenRules(XorShiftRandom(6));
      final state = fixture(
        <GardenPosition, CellStage>{GardenPosition(2, 2): CellStage.mature},
        step: seasonSteps - 1,
        score: seasonTargetScore,
        forecast: const GrowthForecast(
          source: GardenPosition(2, 2),
          target: GardenPosition(2, 3),
        ),
      );

      expect(rules.advance(state).outcome, SeasonOutcome.complete);

      final short = fixture(
        <GardenPosition, CellStage>{GardenPosition(2, 2): CellStage.mature},
        step: seasonSteps - 1,
        score: seasonTargetScore - 1,
        forecast: const GrowthForecast(
          source: GardenPosition(2, 2),
          target: GardenPosition(2, 3),
        ),
      );
      expect(rules.advance(short).outcome, SeasonOutcome.shortfall);
    });

    test('same seed and policy produce the same season', () {
      GardenState play(int seed) {
        final rules = GardenRules(XorShiftRandom(seed));
        var state = rules.create(seed);
        while (state.isActive) {
          final forecast = state.forecast;
          if (forecast != null && forecast.target.isOuterRing) {
            final component = rules.connectedLiveCells(state, forecast.source);
            final mature = component.where(
              (cell) => state.stageAt(cell) == CellStage.mature,
            );
            if (mature.isNotEmpty) state = rules.burn(state, mature.first);
          }
          state = rules.advance(state);
        }
        return state;
      }

      final first = play(1337);
      final second = play(1337);
      expect(second.outcome, first.outcome);
      expect(second.step, first.step);
      expect(second.score, first.score);
      expect(second.cells, orderedEquals(first.cells));
      expect(second.flowerKinds, orderedEquals(first.flowerKinds));
    });

    test('opposite forecast states prefer opposite player actions', () {
      final rules = GardenRules(XorShiftRandom(9));
      final imminent = fixture(
        <GardenPosition, CellStage>{
          GardenPosition(1, 2): CellStage.mature,
          GardenPosition(2, 2): CellStage.mature,
          GardenPosition(4, 3): CellStage.mature,
        },
        flowerKinds: <GardenPosition, FlowerKind>{
          GardenPosition(1, 2): FlowerKind.coral,
          GardenPosition(2, 2): FlowerKind.coral,
          GardenPosition(4, 3): FlowerKind.blue,
        },
        forecast: const GrowthForecast(
          source: GardenPosition(1, 2),
          target: GardenPosition(0, 2),
        ),
      );
      final safeMerger = fixture(
        <GardenPosition, CellStage>{
          GardenPosition(2, 2): CellStage.mature,
          GardenPosition(2, 3): CellStage.young,
        },
        forecast: const GrowthForecast(
          source: GardenPosition(2, 3),
          target: GardenPosition(3, 3),
        ),
      );

      expect(rules.advance(imminent).outcome, SeasonOutcome.breach);
      expect(
        rules.advance(rules.burn(imminent, const GardenPosition(1, 2))).outcome,
        SeasonOutcome.active,
      );
      expect(rules.previewPoints(safeMerger, const GardenPosition(2, 2)), 1);
      final waited = rules.advance(safeMerger);
      expect(rules.previewPoints(waited, const GardenPosition(2, 2)), 4);
    });

    test('safe outlook exposes the exact reward for waiting one growth', () {
      final rules = GardenRules(XorShiftRandom(9));
      final state = fixture(
        <GardenPosition, CellStage>{
          GardenPosition(2, 2): CellStage.mature,
          GardenPosition(2, 3): CellStage.young,
        },
        forecast: const GrowthForecast(
          source: GardenPosition(2, 3),
          target: GardenPosition(3, 3),
        ),
      );

      final outlook = rules.outlook(state);

      expect(outlook.waitCausesBreach, isFalse);
      expect(outlook.budsOpening, 1);
      expect(outlook.currentPrunePoints, 1);
      expect(outlook.waitPrunePoints, 4);
      expect(outlook.potentialGain, 3);
    });

    test('danger outlook exposes both failure and the rescue value', () {
      final rules = GardenRules(XorShiftRandom(9));
      final state = fixture(
        <GardenPosition, CellStage>{
          GardenPosition(1, 2): CellStage.mature,
          GardenPosition(2, 2): CellStage.mature,
          GardenPosition(4, 3): CellStage.mature,
        },
        flowerKinds: <GardenPosition, FlowerKind>{
          GardenPosition(1, 2): FlowerKind.coral,
          GardenPosition(2, 2): FlowerKind.coral,
          GardenPosition(4, 3): FlowerKind.blue,
        },
        forecast: const GrowthForecast(
          source: GardenPosition(1, 2),
          target: GardenPosition(0, 2),
        ),
      );

      final outlook = rules.outlook(state);

      expect(outlook.waitCausesBreach, isTrue);
      expect(outlook.currentPrunePoints, 4);
      expect(outlook.rescuePoints, 4);
      expect(outlook.rescuePosition, const GardenPosition(1, 2));
    });

    test('only touching flowers of the same color gather together', () {
      final rules = GardenRules(XorShiftRandom(12));
      final coral = const GardenPosition(3, 2);
      final coralNeighbour = const GardenPosition(3, 3);
      final blueNeighbour = const GardenPosition(2, 2);
      final state = fixture(
        <GardenPosition, CellStage>{
          coral: CellStage.mature,
          coralNeighbour: CellStage.mature,
          blueNeighbour: CellStage.mature,
        },
        flowerKinds: <GardenPosition, FlowerKind>{
          coral: FlowerKind.coral,
          coralNeighbour: FlowerKind.coral,
          blueNeighbour: FlowerKind.blue,
        },
      );

      expect(rules.connectedLiveCells(state, coral), <GardenPosition>{
        coral,
        coralNeighbour,
      });
      final gathered = rules.burn(state, coral);
      expect(gathered.score, 4);
      expect(gathered.stageAt(coral), CellStage.ash);
      expect(gathered.stageAt(coralNeighbour), CellStage.empty);
      expect(gathered.stageAt(blueNeighbour), CellStage.mature);
      expect(gathered.ashCount, 1);
    });

    test(
      'gathering the wrong color spends the action and cannot stop breach',
      () {
        final rules = GardenRules(XorShiftRandom(13));
        final dangerSource = const GardenPosition(1, 2);
        final wrongColor = const GardenPosition(4, 3);
        final state = fixture(
          <GardenPosition, CellStage>{
            dangerSource: CellStage.mature,
            wrongColor: CellStage.mature,
          },
          flowerKinds: <GardenPosition, FlowerKind>{
            dangerSource: FlowerKind.coral,
            wrongColor: FlowerKind.blue,
          },
          forecast: const GrowthForecast(
            source: GardenPosition(1, 2),
            target: GardenPosition(0, 2),
          ),
        );

        final wrongGather = rules.burn(state, wrongColor);
        expect(wrongGather.burnUsedThisStep, isTrue);
        expect(rules.advance(wrongGather).outcome, SeasonOutcome.breach);
      },
    );

    test('outlook announces a choke instead of allowing a stalled step', () {
      final rules = GardenRules(XorShiftRandom(14));
      final source = const GardenPosition(3, 2);
      final state = fixture(
        <GardenPosition, CellStage>{
          source: CellStage.mature,
          GardenPosition(2, 2): CellStage.ash,
          GardenPosition(3, 3): CellStage.ash,
          GardenPosition(4, 2): CellStage.ash,
        },
        forecast: const GrowthForecast(
          source: GardenPosition(3, 2),
          target: GardenPosition(3, 1),
        ),
      );

      final outlook = rules.outlook(state);
      expect(outlook.waitCausesChoke, isTrue);
      expect(outlook.waitEndsRun, isTrue);
      expect(outlook.growthRoutesAfterWait, 0);
      expect(rules.advance(state).outcome, SeasonOutcome.choked);
    });

    test('reading the outlook does not consume forecast randomness', () {
      final observedRules = GardenRules(XorShiftRandom(73));
      final controlRules = GardenRules(XorShiftRandom(73));
      final observedStart = observedRules.create(73);
      final controlStart = controlRules.create(73);

      for (var read = 0; read < 20; read++) {
        observedRules.outlook(observedStart);
      }
      final observed = observedRules.advance(observedStart);
      final control = controlRules.advance(controlStart);

      expect(observed.forecast?.source, control.forecast?.source);
      expect(observed.forecast?.target, control.forecast?.target);
      expect(
        observed.forecast?.dormantRootSource,
        control.forecast?.dormantRootSource,
      );
    });
  });
}

GardenState fixture(
  Map<GardenPosition, CellStage> occupied, {
  Map<GardenPosition, FlowerKind> flowerKinds = const {},
  int step = 0,
  int score = 0,
  GrowthForecast? forecast,
}) {
  final cells = List<CellStage>.filled(
    gardenRows * gardenColumns,
    CellStage.empty,
  );
  final kinds = List<FlowerKind?>.filled(cells.length, null);
  for (final entry in occupied.entries) {
    cells[entry.key.index] = entry.value;
    if (entry.value == CellStage.young || entry.value == CellStage.mature) {
      kinds[entry.key.index] = flowerKinds[entry.key] ?? FlowerKind.coral;
    }
  }
  return GardenState(
    cells: cells,
    flowerKinds: kinds,
    seed: 1,
    step: step,
    score: score,
    forecast: forecast,
  );
}
