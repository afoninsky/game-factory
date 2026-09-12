import 'dart:convert';

import 'package:flutter/foundation.dart';

import 'garden_rules.dart';

final class GardenSession extends ChangeNotifier {
  GardenSession({int seed = 20260911})
    : _seed = seed,
      _rules = GardenRules(XorShiftRandom(seed)) {
    _state = _rules.create(seed);
  }

  late GardenState _state;
  late GardenRules _rules;
  int _seed;
  Duration _elapsed = Duration.zero;
  bool _active = true;
  int _localBest = 0;
  GardenState? _outlookState;
  GardenOutlook? _cachedOutlook;

  GardenState get state => _state;
  GardenRules get rules => _rules;
  Duration get elapsed => _elapsed;
  bool get active => _active;
  int get localBest => _localBest;
  bool get canBurn => _active && _state.isActive && !_state.burnUsedThisStep;
  double get stepProgress =>
      _elapsed.inMicroseconds / growthStepDuration.inMicroseconds;
  double get secondsUntilGrowth =>
      (growthStepDuration.inMicroseconds - _elapsed.inMicroseconds) /
      Duration.microsecondsPerSecond;
  GardenOutlook get outlook {
    if (!identical(_outlookState, state)) {
      _outlookState = state;
      _cachedOutlook = rules.outlook(state);
    }
    return _cachedOutlook!;
  }

  Set<GardenPosition> preview(GardenPosition position) =>
      rules.connectedLiveCells(state, position);

  int previewPoints(GardenPosition position) =>
      rules.previewPoints(state, position);

  GardenHarvestPreview previewHarvest(GardenPosition position) =>
      rules.previewHarvest(state, position);

  bool burn(GardenPosition position) {
    if (!canBurn) return false;
    final next = rules.burn(state, position);
    if (identical(next, state)) return false;
    _state = next;
    notifyListeners();
    return true;
  }

  void elapse(Duration duration) {
    if (!_active || !_state.isActive || duration <= Duration.zero) return;
    final previousCountdownSlice = _elapsed.inMilliseconds ~/ 100;
    _elapsed += duration;
    var changed = false;
    while (_elapsed >= growthStepDuration && _state.isActive) {
      _elapsed -= growthStepDuration;
      _state = rules.advance(_state);
      changed = true;
    }
    if (!_state.isActive) {
      _localBest = _state.score > _localBest ? _state.score : _localBest;
    }
    final countdownSlice = _elapsed.inMilliseconds ~/ 100;
    if (changed || countdownSlice != previousCountdownSlice) notifyListeners();
  }

  void setActive(bool active) {
    if (_active == active) return;
    _active = active;
    notifyListeners();
  }

  void restart({int? seed}) {
    _localBest = _state.score > _localBest ? _state.score : _localBest;
    _seed = seed ?? _seed + 1;
    _rules = GardenRules(XorShiftRandom(_seed));
    _state = _rules.create(_seed);
    _elapsed = Duration.zero;
    _active = true;
    notifyListeners();
  }

  String snapshot() => jsonEncode(<String, Object?>{
    'schemaVersion': 1,
    'seed': _seed,
    'randomState': (_rules.random as XorShiftRandom).state,
    'elapsedMicroseconds': _elapsed.inMicroseconds,
    'localBest': _localBest,
    'state': <String, Object?>{
      'cells': _state.cells.map((cell) => cell.name).toList(),
      'flowerKinds': _state.flowerKinds.map((kind) => kind?.name).toList(),
      'step': _state.step,
      'score': _state.score,
      'bestBurn': _state.bestBurn,
      'outcome': _state.outcome.name,
      'forecast': _state.forecast == null
          ? null
          : <String, Object?>{
              'source': _positionToJson(_state.forecast!.source),
              'target': _positionToJson(_state.forecast!.target),
              'dormantRootSource': _state.forecast!.dormantRootSource,
            },
      'burnUsedThisStep': _state.burnUsedThisStep,
      'revision': _state.revision,
    },
  });

  /// Restores one completed atomic state and deliberately leaves it paused.
  ///
  /// Invalid or incompatible input returns false without changing this session,
  /// allowing callers to clear the corrupt save and keep the fresh garden.
  bool restore(String encoded) {
    try {
      final decoded = jsonDecode(encoded);
      if (decoded is! Map<String, dynamic> || decoded['schemaVersion'] != 1) {
        return false;
      }
      final seed = _readNonNegativeInt(decoded, 'seed');
      final randomState = _readNonNegativeInt(decoded, 'randomState');
      final elapsedMicroseconds = _readNonNegativeInt(
        decoded,
        'elapsedMicroseconds',
      );
      final localBest = _readNonNegativeInt(decoded, 'localBest');
      if (elapsedMicroseconds >= growthStepDuration.inMicroseconds ||
          randomState == 0) {
        return false;
      }
      final stateJson = decoded['state'];
      if (stateJson is! Map<String, dynamic>) return false;
      final cellNames = stateJson['cells'];
      final flowerNames = stateJson['flowerKinds'];
      if (cellNames is! List ||
          flowerNames is! List ||
          cellNames.length != gardenRows * gardenColumns ||
          flowerNames.length != cellNames.length) {
        return false;
      }
      final cells = cellNames
          .map((name) => CellStage.values.byName(name as String))
          .toList(growable: false);
      final flowerKinds = flowerNames
          .map(
            (name) =>
                name == null ? null : FlowerKind.values.byName(name as String),
          )
          .toList(growable: false);
      for (var index = 0; index < cells.length; index++) {
        final live =
            cells[index] == CellStage.young || cells[index] == CellStage.mature;
        if (live != (flowerKinds[index] != null)) return false;
      }
      final step = _readNonNegativeInt(stateJson, 'step');
      final score = _readNonNegativeInt(stateJson, 'score');
      final bestBurn = _readNonNegativeInt(stateJson, 'bestBurn');
      final revision = _readNonNegativeInt(stateJson, 'revision');
      if (step > seasonSteps) return false;
      final outcome = SeasonOutcome.values.byName(
        stateJson['outcome'] as String,
      );
      final burnUsedThisStep = stateJson['burnUsedThisStep'];
      if (burnUsedThisStep is! bool) return false;
      final forecastJson = stateJson['forecast'];
      GrowthForecast? forecast;
      if (forecastJson != null) {
        if (forecastJson is! Map<String, dynamic>) return false;
        final source = _positionFromJson(forecastJson['source']);
        final target = _positionFromJson(forecastJson['target']);
        final dormantRootSource = forecastJson['dormantRootSource'];
        if (dormantRootSource is! bool ||
            !source.neighbours.contains(target) ||
            cells[target.index] != CellStage.empty ||
            rootBeds.contains(target)) {
          return false;
        }
        forecast = GrowthForecast(
          source: source,
          target: target,
          dormantRootSource: dormantRootSource,
        );
      }
      if (outcome != SeasonOutcome.active && forecast != null) return false;

      final restored = GardenState(
        cells: cells,
        flowerKinds: flowerKinds,
        seed: seed,
        step: step,
        score: score,
        bestBurn: bestBurn,
        outcome: outcome,
        forecast: forecast,
        burnUsedThisStep: burnUsedThisStep,
        revision: revision,
      );
      _seed = seed;
      _rules = GardenRules(XorShiftRandom.fromState(randomState));
      _state = restored;
      _elapsed = Duration(microseconds: elapsedMicroseconds);
      _localBest = localBest < score ? score : localBest;
      _active = false;
      _outlookState = null;
      _cachedOutlook = null;
      notifyListeners();
      return true;
    } on Object {
      return false;
    }
  }

  static int _readNonNegativeInt(Map<String, dynamic> json, String key) {
    final value = json[key];
    if (value is! int || value < 0) throw const FormatException();
    return value;
  }

  static List<int> _positionToJson(GardenPosition position) => <int>[
    position.row,
    position.column,
  ];

  static GardenPosition _positionFromJson(Object? value) {
    if (value is! List ||
        value.length != 2 ||
        value[0] is! int ||
        value[1] is! int) {
      throw const FormatException();
    }
    final position = GardenPosition(value[0] as int, value[1] as int);
    if (position.row < 0 ||
        position.row >= gardenRows ||
        position.column < 0 ||
        position.column >= gardenColumns) {
      throw const FormatException();
    }
    return position;
  }
}
