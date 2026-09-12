import 'dart:collection';

const int gardenRows = 7;
const int gardenColumns = 6;
const int seasonSteps = 18;
const int seasonTargetScore = 100;
const int breachForecastGraceSteps = 5;
const Duration growthStepDuration = Duration(seconds: 2);

enum CellStage { empty, young, mature, ash }

enum FlowerKind { pink, coral, purple, blue, yellow }

enum SeasonOutcome { active, breach, choked, shortfall, complete }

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

final class GardenHarvestPreview {
  const GardenHarvestPreview({
    required this.points,
    required this.matureCount,
    required this.youngCleared,
    required this.ashCreated,
    required this.growthRoutesAfterStep,
    required this.outcomeAfterStep,
  });

  final int points;
  final int matureCount;
  final int youngCleared;
  final int ashCreated;
  final int growthRoutesAfterStep;
  final SeasonOutcome outcomeAfterStep;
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
    required this.forecastWillPlant,
    required this.rootsSprouting,
    required this.waitCausesBreach,
    required this.waitCausesChoke,
    required this.waitCausesShortfall,
    required this.rescuePoints,
    required this.rescuePosition,
    required this.rescueKind,
    required this.growthRoutesNow,
    required this.growthRoutesAfterWait,
  });

  final int currentPrunePoints;
  final int waitPrunePoints;
  final int budsOpening;
  final bool forecastWillPlant;
  final int rootsSprouting;
  final bool waitCausesBreach;
  final bool waitCausesChoke;
  final bool waitCausesShortfall;
  final int rescuePoints;
  final GardenPosition? rescuePosition;
  final FlowerKind? rescueKind;
  final int growthRoutesNow;
  final int growthRoutesAfterWait;

  int get potentialGain => waitPrunePoints - currentPrunePoints;
  bool get waitEndsRun =>
      waitCausesBreach || waitCausesChoke || waitCausesShortfall;
}

final class _StepProjection {
  const _StepProjection({
    required this.cells,
    required this.flowerKinds,
    required this.step,
    required this.outcome,
    required this.budsOpening,
    required this.forecastWillPlant,
    required this.rootsSprouting,
  });

  final List<CellStage> cells;
  final List<FlowerKind?> flowerKinds;
  final int step;
  final SeasonOutcome outcome;
  final int budsOpening;
  final bool forecastWillPlant;
  final int rootsSprouting;
}

final class _RescueOption {
  const _RescueOption(this.position, this.kind, this.points);

  final GardenPosition position;
  final FlowerKind kind;
  final int points;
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
    this.burnUsedThisStep = false,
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
  final bool burnUsedThisStep;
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

  XorShiftRandom.fromState(int state)
    : _state = state == 0 ? 0x6d2b79f5 : state;

  int _state;

  int get state => _state;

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
    ]) {
      cells[position.index] = CellStage.young;
      flowerKinds[position.index] = _initialFlowerKind(
        seed,
        const GardenPosition(2, 2),
      );
    }
    for (final position in const <GardenPosition>[
      GardenPosition(3, 3),
      GardenPosition(4, 2),
      GardenPosition(4, 4),
    ]) {
      cells[position.index] = CellStage.young;
      flowerKinds[position.index] = _initialFlowerKind(
        seed,
        const GardenPosition(4, 3),
      );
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
    final kind = state.flowerKindAt(origin);
    if (kind == null) return const <GardenPosition>{};
    final found = <GardenPosition>{origin};
    final pending = Queue<GardenPosition>()..add(origin);
    while (pending.isNotEmpty) {
      final position = pending.removeFirst();
      for (final neighbour in position.neighbours) {
        if (_isLive(state.stageAt(neighbour)) &&
            state.flowerKindAt(neighbour) == kind &&
            found.add(neighbour)) {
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

  GardenHarvestPreview previewHarvest(
    GardenState state,
    GardenPosition origin,
  ) {
    final component = connectedLiveCells(state, origin);
    final matureCount = component
        .where((position) => state.stageAt(position) == CellStage.mature)
        .length;
    final youngCleared = component.length - matureCount;
    final ashCreated =
        component.any(
          (position) =>
              state.stageAt(position) == CellStage.mature &&
              !rootBeds.contains(position),
        )
        ? 1
        : 0;
    final burned = burn(state, origin);
    if (identical(burned, state)) {
      return const GardenHarvestPreview(
        points: 0,
        matureCount: 0,
        youngCleared: 0,
        ashCreated: 0,
        growthRoutesAfterStep: 0,
        outcomeAfterStep: SeasonOutcome.active,
      );
    }
    final projection = _projectStep(burned);
    final projected = GardenState(
      cells: projection.cells,
      flowerKinds: projection.flowerKinds,
      seed: state.seed,
      step: projection.step,
      score: burned.score,
      bestBurn: burned.bestBurn,
      outcome: projection.outcome,
      revision: state.revision,
    );
    return GardenHarvestPreview(
      points: matureCount * matureCount,
      matureCount: matureCount,
      youngCleared: youngCleared,
      ashCreated: ashCreated,
      growthRoutesAfterStep: projection.outcome == SeasonOutcome.active
          ? _forecastCandidates(projected).length
          : 0,
      outcomeAfterStep: projection.outcome,
    );
  }

  GardenOutlook outlook(GardenState state) {
    final projection = _projectStep(state);
    final projected = GardenState(
      cells: projection.cells,
      flowerKinds: projection.flowerKinds,
      seed: state.seed,
      step: projection.step,
      score: state.score,
      bestBurn: state.bestBurn,
      outcome: projection.outcome,
      burnUsedThisStep: false,
      revision: state.revision,
    );
    final rescue =
        projection.outcome == SeasonOutcome.breach ||
            projection.outcome == SeasonOutcome.choked ||
            projection.outcome == SeasonOutcome.shortfall
        ? _bestRescue(state)
        : null;

    return GardenOutlook(
      currentPrunePoints: _bestPrunePoints(state),
      waitPrunePoints: _bestPrunePoints(projected),
      budsOpening: projection.budsOpening,
      forecastWillPlant: projection.forecastWillPlant,
      rootsSprouting: projection.rootsSprouting,
      waitCausesBreach: projection.outcome == SeasonOutcome.breach,
      waitCausesChoke: projection.outcome == SeasonOutcome.choked,
      waitCausesShortfall: projection.outcome == SeasonOutcome.shortfall,
      rescuePoints: rescue?.points ?? 0,
      rescuePosition: rescue?.position,
      rescueKind: rescue?.kind,
      growthRoutesNow: _forecastCandidates(state).length,
      growthRoutesAfterWait: projection.outcome == SeasonOutcome.active
          ? _forecastCandidates(projected).length
          : 0,
    );
  }

  GardenState burn(GardenState state, GardenPosition origin) {
    if (!state.isActive ||
        state.burnUsedThisStep ||
        state.stageAt(origin) != CellStage.mature) {
      return state;
    }
    final component = connectedLiveCells(state, origin);
    final matureCount = component
        .where((cell) => state.stageAt(cell) == CellStage.mature)
        .length;
    final points = matureCount * matureCount;
    final cells = List<CellStage>.of(state.cells);
    final flowerKinds = List<FlowerKind?>.of(state.flowerKinds);
    final nonRootMature = component.where(
      (position) =>
          state.stageAt(position) == CellStage.mature &&
          !rootBeds.contains(position),
    );
    final ashPosition = !rootBeds.contains(origin)
        ? origin
        : nonRootMature.isEmpty
        ? null
        : nonRootMature.first;
    for (final position in component) {
      cells[position.index] = position == ashPosition
          ? CellStage.ash
          : CellStage.empty;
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
      burnUsedThisStep: true,
      revision: state.revision + 1,
    );
  }

  GardenState advance(GardenState state) {
    if (!state.isActive) return state;
    final projection = _projectStep(state);
    final outcome = projection.outcome;

    final advanced = GardenState(
      cells: projection.cells,
      flowerKinds: projection.flowerKinds,
      seed: state.seed,
      step: projection.step,
      score: state.score,
      bestBurn: state.bestBurn,
      outcome: outcome,
      lastBurn: state.lastBurn,
      burnUsedThisStep: false,
      revision: state.revision + 1,
    );
    return outcome == SeasonOutcome.active ? _withForecast(advanced) : advanced;
  }

  GardenState _withForecast(GardenState state) {
    final selectable = _forecastCandidates(state);
    if (selectable.isEmpty) {
      return GardenState(
        cells: state.cells,
        flowerKinds: state.flowerKinds,
        seed: state.seed,
        step: state.step,
        score: state.score,
        bestBurn: state.bestBurn,
        outcome: SeasonOutcome.choked,
        lastBurn: state.lastBurn,
        burnUsedThisStep: state.burnUsedThisStep,
        revision: state.revision,
      );
    }
    return GardenState(
      cells: state.cells,
      flowerKinds: state.flowerKinds,
      seed: state.seed,
      step: state.step,
      score: state.score,
      bestBurn: state.bestBurn,
      outcome: state.outcome,
      forecast: selectable[random.nextInt(selectable.length)],
      lastBurn: state.lastBurn,
      burnUsedThisStep: state.burnUsedThisStep,
      revision: state.revision,
    );
  }

  List<GrowthForecast> _forecastCandidates(GardenState state) {
    final candidates = <GrowthForecast>[];
    final sources = <GardenPosition>[];
    for (var row = 0; row < gardenRows; row++) {
      for (var column = 0; column < gardenColumns; column++) {
        final position = GardenPosition(row, column);
        if (state.stageAt(position) == CellStage.mature) sources.add(position);
      }
    }
    for (final source in sources) {
      for (final target in source.neighbours) {
        if (state.stageAt(target) == CellStage.empty &&
            !rootBeds.contains(target)) {
          candidates.add(GrowthForecast(source: source, target: target));
        }
      }
    }
    if (state.step >= breachForecastGraceSteps) return candidates;
    final safe = candidates
        .where((candidate) => !candidate.target.isOuterRing)
        .toList(growable: false);
    return safe.isEmpty ? candidates : safe;
  }

  _StepProjection _projectStep(GardenState state) {
    final cells = List<CellStage>.of(state.cells);
    final flowerKinds = List<FlowerKind?>.of(state.flowerKinds);
    final forecast = state.forecast;
    final sourceSurvived = _forecastSourceSurvives(state, forecast);
    final budsOpening = cells.where((stage) => stage == CellStage.young).length;

    for (var index = 0; index < cells.length; index++) {
      if (cells[index] == CellStage.young) cells[index] = CellStage.mature;
    }

    var outcome = SeasonOutcome.active;
    var forecastWillPlant = false;
    if (sourceSurvived && forecast != null && forecast.target.isOuterRing) {
      outcome = SeasonOutcome.breach;
    } else if (sourceSurvived &&
        forecast != null &&
        cells[forecast.target.index] == CellStage.empty) {
      forecastWillPlant = true;
      cells[forecast.target.index] = CellStage.young;
      flowerKinds[forecast.target.index] =
          state.flowerKindAt(forecast.source) ??
          _initialFlowerKind(state.seed, forecast.source);
    }

    final nextStep = state.step + 1;
    var rootsSprouting = 0;
    if (nextStep % 3 == 0) {
      for (final root in rootBeds) {
        if (cells[root.index] == CellStage.empty) {
          rootsSprouting++;
          cells[root.index] = CellStage.young;
          flowerKinds[root.index] = _initialFlowerKind(state.seed, root);
        }
      }
    }

    if (outcome == SeasonOutcome.active && nextStep >= seasonSteps) {
      outcome = state.score >= seasonTargetScore
          ? SeasonOutcome.complete
          : SeasonOutcome.shortfall;
    } else if (outcome == SeasonOutcome.active) {
      final projected = GardenState(
        cells: cells,
        flowerKinds: flowerKinds,
        seed: state.seed,
        step: nextStep,
        score: state.score,
        bestBurn: state.bestBurn,
        burnUsedThisStep: false,
        revision: state.revision,
      );
      if (_forecastCandidates(projected).isEmpty) {
        outcome = SeasonOutcome.choked;
      }
    }

    return _StepProjection(
      cells: cells,
      flowerKinds: flowerKinds,
      step: nextStep,
      outcome: outcome,
      budsOpening: budsOpening,
      forecastWillPlant: forecastWillPlant,
      rootsSprouting: rootsSprouting,
    );
  }

  _RescueOption? _bestRescue(GardenState state) {
    if (state.burnUsedThisStep) return null;
    _RescueOption? best;
    for (var row = 0; row < gardenRows; row++) {
      for (var column = 0; column < gardenColumns; column++) {
        final position = GardenPosition(row, column);
        if (state.stageAt(position) != CellStage.mature) continue;
        final burned = burn(state, position);
        if (identical(burned, state)) continue;
        final result = _projectStep(burned).outcome;
        if (result == SeasonOutcome.breach ||
            result == SeasonOutcome.choked ||
            result == SeasonOutcome.shortfall) {
          continue;
        }
        final option = _RescueOption(
          position,
          state.flowerKindAt(position)!,
          burned.lastBurn!.points,
        );
        if (best == null || option.points > best.points) best = option;
      }
    }
    return best;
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
