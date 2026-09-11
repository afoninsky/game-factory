import 'dart:collection';

const int gardenRows = 7;
const int gardenColumns = 6;
const int seasonSteps = 30;
const int breachForecastGraceSteps = 5;
const Duration growthStepDuration = Duration(seconds: 2);

enum CellStage { empty, young, mature, ash }

enum FlowerKind { pink, coral, purple, blue, yellow }

enum SeasonOutcome { active, breach, complete }

final class GardenPosition {
  const GardenPosition(this.row, this.column);

  final int row;
  final int column;

  int get index => row * gardenColumns + column;

  bool get isOuterRing =>
      row == 0 ||
      row == gardenRows - 1 ||
      column == 0 ||
      column == gardenColumns - 1;

  Iterable<GardenPosition> get neighbours sync* {
    if (row > 0) yield GardenPosition(row - 1, column);
    if (column + 1 < gardenColumns) {
      yield GardenPosition(row, column + 1);
    }
    if (row + 1 < gardenRows) yield GardenPosition(row + 1, column);
    if (column > 0) yield GardenPosition(row, column - 1);
  }

  @override
  bool operator ==(Object other) =>
      other is GardenPosition && row == other.row && column == other.column;

  @override
  int get hashCode => Object.hash(row, column);

  @override
  String toString() => '($row, $column)';
}

final Set<GardenPosition> rootBeds = <GardenPosition>{
  const GardenPosition(2, 2),
  const GardenPosition(4, 3),
};

final class GrowthForecast {
  const GrowthForecast({
    required this.source,
    required this.target,
    this.dormantRootSource = false,
  });

  final GardenPosition source;
  final GardenPosition target;
  final bool dormantRootSource;
}

final class BurnResult {
  const BurnResult({
    required this.cells,
    required this.matureCount,
    required this.points,
  });

  final Set<GardenPosition> cells;
  final int matureCount;
  final int points;
}

/// The facts a player needs to choose between waiting and pruning.
///
/// This is derived without consuming randomness, so presenting the next
/// growth never changes the deterministic season.
final class GardenOutlook {
  const GardenOutlook({
    required this.currentPrunePoints,
    required this.waitPrunePoints,
    required this.budsOpening,
    required this.waitCausesBreach,
    required this.rescuePoints,
  });

  final int currentPrunePoints;
  final int waitPrunePoints;
  final int budsOpening;
  final bool waitCausesBreach;
  final int rescuePoints;

  int get potentialGain => waitPrunePoints - currentPrunePoints;
}

final class GardenState {
  GardenState({
    required List<CellStage> cells,
    required List<FlowerKind?> flowerKinds,
    required this.seed,
    this.step = 0,
    this.score = 0,
    this.bestBurn = 0,
    this.outcome = SeasonOutcome.active,
    this.forecast,
    this.lastBurn,
    this.revision = 0,
  }) : assert(cells.length == flowerKinds.length),
       assert(
         Iterable<int>.generate(cells.length).every(
           (index) =>
               (cells[index] == CellStage.young ||
                   cells[index] == CellStage.mature) ==
               (flowerKinds[index] != null),
         ),
       ),
       cells = UnmodifiableListView<CellStage>(cells),
       flowerKinds = UnmodifiableListView<FlowerKind?>(flowerKinds);

  final UnmodifiableListView<CellStage> cells;
  final UnmodifiableListView<FlowerKind?> flowerKinds;
  final int seed;
  final int step;
  final int score;
  final int bestBurn;
  final SeasonOutcome outcome;
  final GrowthForecast? forecast;
  final BurnResult? lastBurn;
  final int revision;

  CellStage stageAt(GardenPosition position) => cells[position.index];

  FlowerKind? flowerKindAt(GardenPosition position) =>
      flowerKinds[position.index];

  bool get isActive => outcome == SeasonOutcome.active;

  int get ashCount => cells.where((cell) => cell == CellStage.ash).length;

  int get stepsRemaining => seasonSteps - step;
}

abstract interface class GardenRandom {
  int nextInt(int max);
}

final class XorShiftRandom implements GardenRandom {
  XorShiftRandom(int seed) : _state = seed == 0 ? 0x6d2b79f5 : seed;

  int _state;

  @override
  int nextInt(int max) {
    if (max <= 0) throw ArgumentError.value(max, 'max');
    var value = _state;
    value ^= value << 13;
    value ^= value >> 17;
    value ^= value << 5;
    _state = value & 0x7fffffff;
    return _state % max;
  }
}

final class GardenRules {
  GardenRules(this.random);

  final GardenRandom random;

  GardenState create(int seed) {
    final cells = List<CellStage>.filled(
      gardenRows * gardenColumns,
      CellStage.empty,
    );
    final flowerKinds = List<FlowerKind?>.filled(cells.length, null);
    for (final root in rootBeds) {
      cells[root.index] = CellStage.mature;
      flowerKinds[root.index] = _initialFlowerKind(seed, root);
    }
    for (final position in const <GardenPosition>[
      GardenPosition(2, 1),
      GardenPosition(2, 3),
      GardenPosition(3, 3),
      GardenPosition(4, 2),
      GardenPosition(4, 4),
    ]) {
      cells[position.index] = CellStage.young;
      flowerKinds[position.index] = _initialFlowerKind(seed, position);
    }
    final state = GardenState(
      cells: cells,
      flowerKinds: flowerKinds,
      seed: seed,
    );
    return _withForecast(state);
  }

  Set<GardenPosition> connectedLiveCells(
    GardenState state,
    GardenPosition origin,
  ) {
    if (!_isLive(state.stageAt(origin))) return const <GardenPosition>{};
    final found = <GardenPosition>{origin};
    final pending = Queue<GardenPosition>()..add(origin);
    while (pending.isNotEmpty) {
      final position = pending.removeFirst();
      for (final neighbour in position.neighbours) {
        if (_isLive(state.stageAt(neighbour)) && found.add(neighbour)) {
          pending.add(neighbour);
        }
      }
    }
    return found;
  }

  int previewPoints(GardenState state, GardenPosition origin) {
    if (state.stageAt(origin) != CellStage.mature) return 0;
    final mature = connectedLiveCells(
      state,
      origin,
    ).where((cell) => state.stageAt(cell) == CellStage.mature).length;
    return mature * mature;
  }

  GardenOutlook outlook(GardenState state) {
    final forecast = state.forecast;
    final sourceSurvived = _forecastSourceSurvives(state, forecast);
    final waitCausesBreach =
        sourceSurvived && forecast != null && forecast.target.isOuterRing;
    final cells = List<CellStage>.of(state.cells);
    final flowerKinds = List<FlowerKind?>.of(state.flowerKinds);
    final budsOpening = cells.where((stage) => stage == CellStage.young).length;

    for (var index = 0; index < cells.length; index++) {
      if (cells[index] == CellStage.young) cells[index] = CellStage.mature;
    }
    if (sourceSurvived &&
        forecast != null &&
        !forecast.target.isOuterRing &&
        cells[forecast.target.index] == CellStage.empty) {
      cells[forecast.target.index] = CellStage.young;
      flowerKinds[forecast.target.index] =
          state.flowerKindAt(forecast.source) ??
          _initialFlowerKind(state.seed, forecast.source);
    }

    final nextStep = state.step + 1;
    if (nextStep % 3 == 0) {
      for (final root in rootBeds) {
        if (cells[root.index] == CellStage.empty) {
          cells[root.index] = CellStage.young;
          flowerKinds[root.index] = _initialFlowerKind(state.seed, root);
        }
      }
    }
    final projected = GardenState(
      cells: cells,
      flowerKinds: flowerKinds,
      seed: state.seed,
      step: nextStep,
      score: state.score,
      bestBurn: state.bestBurn,
      outcome: waitCausesBreach ? SeasonOutcome.breach : SeasonOutcome.active,
      revision: state.revision,
    );

    return GardenOutlook(
      currentPrunePoints: _bestPrunePoints(state),
      waitPrunePoints: _bestPrunePoints(projected),
      budsOpening: budsOpening,
      waitCausesBreach: waitCausesBreach,
      rescuePoints: forecast == null
          ? 0
          : previewPoints(state, forecast.source),
    );
  }

  GardenState burn(GardenState state, GardenPosition origin) {
    if (!state.isActive || state.stageAt(origin) != CellStage.mature) {
      return state;
    }
    final component = connectedLiveCells(state, origin);
    final matureCount = component
        .where((cell) => state.stageAt(cell) == CellStage.mature)
        .length;
    final points = matureCount * matureCount;
    final cells = List<CellStage>.of(state.cells);
    final flowerKinds = List<FlowerKind?>.of(state.flowerKinds);
    for (final position in component) {
      final stage = state.stageAt(position);
      cells[position.index] =
          rootBeds.contains(position) || stage == CellStage.young
          ? CellStage.empty
          : CellStage.ash;
      flowerKinds[position.index] = null;
    }
    return GardenState(
      cells: cells,
      flowerKinds: flowerKinds,
      seed: state.seed,
      step: state.step,
      score: state.score + points,
      bestBurn: points > state.bestBurn ? points : state.bestBurn,
      outcome: state.outcome,
      forecast: state.forecast,
      lastBurn: BurnResult(
        cells: Set<GardenPosition>.unmodifiable(component),
        matureCount: matureCount,
        points: points,
      ),
      revision: state.revision + 1,
    );
  }

  GardenState advance(GardenState state) {
    if (!state.isActive) return state;
    final cells = List<CellStage>.of(state.cells);
    final flowerKinds = List<FlowerKind?>.of(state.flowerKinds);
    final forecast = state.forecast;
    final sourceSurvived = _forecastSourceSurvives(state, forecast);

    for (var index = 0; index < cells.length; index++) {
      if (cells[index] == CellStage.young) cells[index] = CellStage.mature;
    }

    var outcome = SeasonOutcome.active;
    if (sourceSurvived && forecast != null && forecast.target.isOuterRing) {
      outcome = SeasonOutcome.breach;
    } else if (sourceSurvived &&
        forecast != null &&
        cells[forecast.target.index] == CellStage.empty) {
      cells[forecast.target.index] = CellStage.young;
      flowerKinds[forecast.target.index] =
          state.flowerKindAt(forecast.source) ??
          _initialFlowerKind(state.seed, forecast.source);
    }

    final nextStep = state.step + 1;
    if (nextStep % 3 == 0) {
      for (final root in rootBeds) {
        if (cells[root.index] == CellStage.empty) {
          cells[root.index] = CellStage.young;
          flowerKinds[root.index] = _initialFlowerKind(state.seed, root);
        }
      }
    }
    if (outcome == SeasonOutcome.active && nextStep >= seasonSteps) {
      outcome = SeasonOutcome.complete;
    }

    final advanced = GardenState(
      cells: cells,
      flowerKinds: flowerKinds,
      seed: state.seed,
      step: nextStep,
      score: state.score,
      bestBurn: state.bestBurn,
      outcome: outcome,
      lastBurn: state.lastBurn,
      revision: state.revision + 1,
    );
    return outcome == SeasonOutcome.active ? _withForecast(advanced) : advanced;
  }

  GardenState _withForecast(GardenState state) {
    final candidates = <GrowthForecast>[];
    final sources = <GardenPosition>[];
    for (var row = 0; row < gardenRows; row++) {
      for (var column = 0; column < gardenColumns; column++) {
        final position = GardenPosition(row, column);
        if (state.stageAt(position) == CellStage.mature) sources.add(position);
      }
    }
    if (sources.isEmpty) {
      sources.addAll(
        rootBeds.where((root) => state.stageAt(root) == CellStage.empty),
      );
    }
    for (final source in sources) {
      for (final target in source.neighbours) {
        if (state.stageAt(target) == CellStage.empty &&
            !rootBeds.contains(target)) {
          candidates.add(
            GrowthForecast(
              source: source,
              target: target,
              dormantRootSource: state.stageAt(source) == CellStage.empty,
            ),
          );
        }
      }
    }
    final safeCandidates = state.step < breachForecastGraceSteps
        ? candidates
              .where((candidate) => !candidate.target.isOuterRing)
              .toList()
        : const <GrowthForecast>[];
    final selectable = state.step < breachForecastGraceSteps
        ? safeCandidates
        : candidates;
    if (selectable.isEmpty) {
      final emptyBeds = <GardenPosition>[];
      for (var row = 0; row < gardenRows; row++) {
        for (var column = 0; column < gardenColumns; column++) {
          final position = GardenPosition(row, column);
          if (state.stageAt(position) == CellStage.empty &&
              !rootBeds.contains(position) &&
              (state.step >= breachForecastGraceSteps ||
                  !position.isOuterRing)) {
            emptyBeds.add(position);
          }
        }
      }
      if (emptyBeds.isNotEmpty) {
        final roots = rootBeds.toList();
        final source = roots[random.nextInt(roots.length)];
        final target = emptyBeds[random.nextInt(emptyBeds.length)];
        selectable.add(
          GrowthForecast(
            source: source,
            target: target,
            dormantRootSource:
                state.stageAt(source) == CellStage.empty && !target.isOuterRing,
          ),
        );
      }
    }
    return GardenState(
      cells: state.cells,
      flowerKinds: state.flowerKinds,
      seed: state.seed,
      step: state.step,
      score: state.score,
      bestBurn: state.bestBurn,
      outcome: state.outcome,
      forecast: selectable.isEmpty
          ? null
          : selectable[random.nextInt(selectable.length)],
      lastBurn: state.lastBurn,
      revision: state.revision,
    );
  }

  static bool _isLive(CellStage stage) =>
      stage == CellStage.young || stage == CellStage.mature;

  bool _forecastSourceSurvives(GardenState state, GrowthForecast? forecast) =>
      forecast != null &&
      (state.stageAt(forecast.source) == CellStage.mature ||
          (forecast.dormantRootSource &&
              rootBeds.contains(forecast.source) &&
              state.stageAt(forecast.source) == CellStage.empty));

  int _bestPrunePoints(GardenState state) {
    var best = 0;
    for (var row = 0; row < gardenRows; row++) {
      for (var column = 0; column < gardenColumns; column++) {
        final points = previewPoints(state, GardenPosition(row, column));
        if (points > best) best = points;
      }
    }
    return best;
  }

  static FlowerKind _initialFlowerKind(int seed, GardenPosition position) =>
      FlowerKind.values[(seed + position.index) % FlowerKind.values.length];
}
