import 'dart:collection';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import 'one_flip_ahead_mode.dart';
import 'one_flip_ahead_puzzles.dart';
import 'one_flip_ahead_rules.dart';

abstract interface class OneFlipAheadSeedSource {
  int nextSeed();
}

final class IncrementingSeedSource implements OneFlipAheadSeedSource {
  IncrementingSeedSource([int? initialSeed])
    : _next = initialSeed ?? DateTime.now().millisecondsSinceEpoch;

  int _next;

  @override
  int nextSeed() => _next++;
}

typedef OneFlipAheadNow = DateTime Function();

final class PulseDebugEvent {
  PulseDebugEvent({
    required this.type,
    required this.at,
    required Map<String, Object?> values,
  }) : values = Map<String, Object?>.unmodifiable(values);

  final String type;
  final DateTime at;
  final Map<String, Object?> values;
}

/// Deterministic state shared by automatic and bell-driven service.
final class OneFlipAheadSession extends ChangeNotifier {
  OneFlipAheadSession({
    OneFlipAheadSeedSource? seedSource,
    OneFlipAheadPuzzleFactory puzzleFactory = const OneFlipAheadPuzzleFactory(),
    this._rules = const OneFlipAheadRules(),
    OneFlipAheadNow? now,
    PulseDifficulty initialDifficulty = PulseDifficulty.tutorial,
    PulseDifficulty preferredDifficulty = PulseDifficulty.easy,
    this._mode = OneFlipAheadMode.step,
    int? initialSeed,
    int? initialMenuSeed,
  }) : _seedSource = seedSource ?? IncrementingSeedSource(),
       _puzzleFactory = puzzleFactory,
       _now = now ?? DateTime.now,
       _menuSeed =
           initialMenuSeed ??
           (now ?? DateTime.now)().microsecondsSinceEpoch & 0x7FFFFFFF,
       _preferredDifficulty = _playableDifficulty(preferredDifficulty),
       _level = puzzleFactory.generate(initialDifficulty, initialSeed ?? 101),
       _platesRemaining = _plateCount(preferredDifficulty) {
    _minimumSteps = _certifiedMinimumSteps();
    _roundStartedAt = _now();
    _recordLoaded();
  }

  final OneFlipAheadSeedSource _seedSource;
  final OneFlipAheadPuzzleFactory _puzzleFactory;
  final OneFlipAheadRules _rules;
  final OneFlipAheadNow _now;
  final List<FlipCommand> _commands = <FlipCommand>[];
  final List<PulseDebugEvent> _debugEvents = <PulseDebugEvent>[];
  final Set<String> _creditedPulseIds = <String>{};

  late OneFlipAheadLevel _level;
  late DateTime _roundStartedAt;
  PulseRunResult? _forecast;
  PulseRunResult? _result;
  PulseRunResult? _stepResult;
  int _visibleBeat = 0;
  bool _isPlaying = false;
  bool _isPlaybackPaused = false;
  OneFlipAheadMode _mode;
  PulseDifficulty _preferredDifficulty;
  int _menuSeed;
  int _kitchenSerial = 0;
  int _platesRemaining;
  int _score = 0;
  int _streak = 0;
  int _mealsDelivered = 0;
  int _kitchensCleared = 0;
  int _lastDeliveryCount = 0;
  int _stepsThisKitchen = 0;
  int _switchChangesThisKitchen = 0;
  int _lastEfficiencyBonus = 0;
  int _arcadeDeliveries = 0;
  bool _plateBrokenThisKitchen = false;
  late int _minimumSteps;

  OneFlipAheadLevel get level => _level;
  UnmodifiableListView<FlipCommand> get commands =>
      UnmodifiableListView<FlipCommand>(_commands);
  UnmodifiableListView<PulseDebugEvent> get debugEvents =>
      UnmodifiableListView<PulseDebugEvent>(_debugEvents);
  PulseRunResult? get result => _result;
  int get visibleBeat => _visibleBeat;
  int get nextBeat => _visibleBeat + 1;
  bool get isPlaying => _isPlaying;
  bool get isPlaybackPaused => _isPlaybackPaused;
  OneFlipAheadMode get mode => _mode;
  PulseDifficulty get preferredDifficulty => _preferredDifficulty;
  int get menuSeed => _menuSeed;
  int get kitchenSerial => _kitchenSerial;
  int get platesRemaining => _platesRemaining;
  int get maximumPlates => _plateCount(_preferredDifficulty);
  int get score => _score;
  int get streak => _streak;
  int get mealsDelivered => _mealsDelivered;
  int get kitchensCleared => _kitchensCleared;
  int get lastDeliveryCount => _lastDeliveryCount;
  int get stepsThisKitchen => _stepsThisKitchen;
  int get switchChangesThisKitchen => _switchChangesThisKitchen;
  int get lastEfficiencyBonus => _lastEfficiencyBonus;
  int get arcadeDeliveries => _arcadeDeliveries;
  bool get isGameOver => _platesRemaining == 0;
  bool get canAdvance =>
      !_isPlaying &&
      !_isPlaybackPaused &&
      !isGameOver &&
      _result == null &&
      nextBeat <= _level.puzzle.horizon;
  bool get canRotate => canAdvance && interactiveSwitchIds.isNotEmpty;

  BeatSnapshot? get visibleSnapshot {
    if (_visibleBeat == 0) return null;
    return _forecast?.snapshotAt(_visibleBeat);
  }

  Set<String> get deliveredPulseIds =>
      visibleSnapshot?.deliveredPulseIds ?? const <String>{};

  Set<String> get activePulseIds {
    if (_visibleBeat == 0) return const <String>{};
    return visibleSnapshot?.pulsePositions.keys.toSet() ?? const <String>{};
  }

  Set<String> get highlightedTargetExitIds => _level.puzzle.pulses
      .where((pulse) => activePulseIds.contains(pulse.id))
      .map((pulse) => pulse.targetExitId)
      .toSet();

  Set<String> get decisionSwitchIds {
    // The first tutorial meal demonstrates the unchanged route. The second
    // meal introduces the turntable only after that cause/effect is visible.
    if (_level.difficulty == PulseDifficulty.tutorial && _visibleBeat < 2) {
      return const <String>{};
    }
    final snapshot = visibleSnapshot;
    if (snapshot == null) return const <String>{};
    return snapshot.pulsePositions.values
        .where((nodeId) => _level.puzzle.nodes[nodeId] is SwitchNode)
        .toSet();
  }

  Set<String> get interactiveSwitchIds => switch (_mode) {
    OneFlipAheadMode.arcade =>
      _level.puzzle.switches.map((node) => node.id).toSet(),
    OneFlipAheadMode.step => decisionSwitchIds,
  };

  Map<String, SwitchState> get displayedSwitchStates {
    final states = <String, SwitchState>{
      for (final node in _level.puzzle.switches)
        node.id: visibleSnapshot?.switchStates[node.id] ?? node.initialState,
    };
    for (final command in _commands.where((item) => item.beat == nextBeat)) {
      states[command.switchId] = _opposite(states[command.switchId]!);
    }
    return Map<String, SwitchState>.unmodifiable(states);
  }

  bool hasCommand(String switchId, int beat) =>
      _commands.contains(FlipCommand(switchId: switchId, beat: beat));

  bool get hasPendingTurn =>
      _commands.any((command) => command.beat == nextBeat);

  void toggleTurntable(String switchId) {
    if (!canRotate || !interactiveSwitchIds.contains(switchId)) return;
    final command = FlipCommand(switchId: switchId, beat: nextBeat);
    if (_commands.remove(command)) {
      _record('turn_removed', <String, Object?>{
        'switch': switchId,
        'beat': nextBeat,
      });
    } else {
      _commands.add(command);
      _sortCommands();
      _record('turn_added', <String, Object?>{
        'switch': switchId,
        'beat': nextBeat,
      });
    }
    _switchChangesThisKitchen += 1;
    _refreshForecast();
    notifyListeners();
  }

  void setTurntableState(String switchId, SwitchState state) {
    if (!canRotate || !interactiveSwitchIds.contains(switchId)) return;
    if (displayedSwitchStates[switchId] != state) {
      toggleTurntable(switchId);
    }
  }

  bool startStep() {
    if (!canAdvance) return false;
    _refreshForecast();
    _lastDeliveryCount = 0;
    _visibleBeat = nextBeat;
    _stepResult = _forecast?.resultBeat == _visibleBeat ? _forecast : null;
    _stepsThisKitchen += 1;
    _isPlaying = true;
    _isPlaybackPaused = false;
    _record('movement_started', <String, Object?>{
      'beat': _visibleBeat,
      'moves': visibleSnapshot?.moves.length ?? 0,
    });
    notifyListeners();
    return true;
  }

  void completeStep() {
    if (!_isPlaying) return;
    _isPlaying = false;
    _isPlaybackPaused = false;
    _result = _stepResult;
    _lastEfficiencyBonus = 0;
    final newlyDelivered = deliveredPulseIds.difference(_creditedPulseIds);
    _lastDeliveryCount = newlyDelivered.length;
    // A deadline may follow a delivery in the same beat. Recovery rewinds that
    // beat, but cannot turn an already credited dish into another opportunity.
    _creditedPulseIds.addAll(newlyDelivered);
    if (_lastDeliveryCount > 0) {
      for (var index = 0; index < _lastDeliveryCount; index += 1) {
        _score += _mode == OneFlipAheadMode.arcade ? 100 : 100 + _streak * 25;
        _streak += 1;
        _mealsDelivered += 1;
        if (_mode == OneFlipAheadMode.arcade &&
            _level.difficulty != PulseDifficulty.tutorial) {
          _arcadeDeliveries += 1;
        }
      }
      _record('meals_delivered', <String, Object?>{
        'count': _lastDeliveryCount,
        'score': _score,
        'streak': _streak,
      });
    }
    final failure = _result?.failure;
    _record('movement_finished', <String, Object?>{
      'beat': _visibleBeat,
      'succeeded': _result?.succeeded,
      'reason': failure?.kind.name,
      'node': failure?.nodeId,
    });
    if (failure != null) {
      _streak = 0;
      if (_level.difficulty == PulseDifficulty.tutorial) {
        _record('tutorial_retry', <String, Object?>{
          'reason': failure.kind.name,
        });
      } else {
        _plateBrokenThisKitchen = true;
        _platesRemaining = (_platesRemaining - 1)
            .clamp(0, maximumPlates)
            .toInt();
        _record('plate_broken', <String, Object?>{
          'remaining': _platesRemaining,
          'reason': failure.kind.name,
        });
      }
    } else if (_result?.succeeded ?? false) {
      if (_level.difficulty != PulseDifficulty.tutorial) {
        _kitchensCleared += 1;
        if (_mode == OneFlipAheadMode.arcade) {
          if (!_plateBrokenThisKitchen) _score += 200;
        } else {
          _lastEfficiencyBonus = _calculateEfficiencyBonus();
          _score += _lastEfficiencyBonus;
        }
      }
      _record('kitchen_completed', <String, Object?>{
        'commands': _result!.commandsUsed,
        'optimal': _result!.optimalProgram,
        'steps': _stepsThisKitchen,
        'switchChanges': _switchChangesThisKitchen,
        'efficiencyBonus': _lastEfficiencyBonus,
        'milliseconds': _now().difference(_roundStartedAt).inMilliseconds,
      });
    }
    notifyListeners();
  }

  /// Restores only the failed decision beat after its meal leaves via the
  /// trash animation. Earlier deliveries and shift progress remain intact.
  void recoverFailure() {
    final failed = _result;
    if (failed?.failure == null || isGameOver) return;
    final failedBeat = failed!.resultBeat;
    _commands.removeWhere((command) => command.beat >= failedBeat);
    _visibleBeat = failedBeat - 1;
    _result = null;
    _stepResult = null;
    _isPlaying = false;
    _isPlaybackPaused = false;
    _refreshForecast();
    _record('failure_recovered', <String, Object?>{
      'failedBeat': failedBeat,
      'visibleBeat': _visibleBeat,
    });
    notifyListeners();
  }

  void pausePlayback() {
    if (!_isPlaying) return;
    _isPlaying = false;
    _isPlaybackPaused = true;
    _record('playback_paused', <String, Object?>{'beat': _visibleBeat});
    notifyListeners();
  }

  bool resumePlayback() {
    if (!_isPlaybackPaused || _forecast == null) return false;
    _isPlaybackPaused = false;
    _isPlaying = true;
    _record('playback_resumed', <String, Object?>{'beat': _visibleBeat});
    notifyListeners();
    return true;
  }

  void chooseDifficulty(PulseDifficulty difficulty) {
    if (_isPlaying || _isPlaybackPaused) return;
    _preferredDifficulty = _playableDifficulty(difficulty);
    _resetShift();
    _load(_preferredDifficulty, _seedSource.nextSeed());
  }

  void setMode(OneFlipAheadMode mode) {
    if (_isPlaying || _isPlaybackPaused || _visibleBeat != 0) return;
    _mode = mode;
    notifyListeners();
  }

  void nextNetwork() {
    if (_isPlaying || _isPlaybackPaused) return;
    final difficulty = switch (_level.difficulty) {
      PulseDifficulty.tutorial => _preferredDifficulty,
      PulseDifficulty.easy ||
      PulseDifficulty.normal ||
      PulseDifficulty.hard => _preferredDifficulty,
    };
    _load(difficulty, _seedSource.nextSeed());
  }

  void restartShift({bool includeTutorial = false}) {
    _resetShift();
    _menuSeed = (_menuSeed * 1103515245 + 12345) & 0x7FFFFFFF;
    _kitchenSerial = -1;
    _load(
      includeTutorial ? PulseDifficulty.tutorial : _preferredDifficulty,
      includeTutorial ? 101 : _seedSource.nextSeed(),
    );
  }

  void _refreshForecast() {
    _forecast = _rules.runLive(_level.puzzle, _commands);
  }

  void _load(PulseDifficulty difficulty, int seed) {
    _kitchenSerial += 1;
    _level = _puzzleFactory.generate(difficulty, seed);
    _minimumSteps = _certifiedMinimumSteps();
    _commands.clear();
    _creditedPulseIds.clear();
    _forecast = null;
    _result = null;
    _stepResult = null;
    _visibleBeat = 0;
    _isPlaying = false;
    _isPlaybackPaused = false;
    _lastDeliveryCount = 0;
    _stepsThisKitchen = 0;
    _switchChangesThisKitchen = 0;
    _lastEfficiencyBonus = 0;
    _plateBrokenThisKitchen = false;
    _roundStartedAt = _now();
    _recordLoaded();
    notifyListeners();
  }

  void _recordLoaded() {
    _record('kitchen_loaded', <String, Object?>{
      'difficulty': _level.difficultyLabel,
      'seed': _level.seed,
      'requestedSeed': _level.requestedSeed,
      'usedFallback': _level.usedFallback,
      'menuSeed': _menuSeed,
      'kitchenSerial': _kitchenSerial,
    });
  }

  void _sortCommands() {
    _commands.sort((a, b) {
      final beatOrder = a.beat.compareTo(b.beat);
      return beatOrder != 0 ? beatOrder : a.switchId.compareTo(b.switchId);
    });
  }

  void _resetShift() {
    _platesRemaining = maximumPlates;
    _score = 0;
    _streak = 0;
    _mealsDelivered = 0;
    _kitchensCleared = 0;
    _lastDeliveryCount = 0;
    _stepsThisKitchen = 0;
    _switchChangesThisKitchen = 0;
    _lastEfficiencyBonus = 0;
    _arcadeDeliveries = 0;
    _plateBrokenThisKitchen = false;
  }

  int _certifiedMinimumSteps() =>
      _rules.run(_level.puzzle, _level.certifiedSolution).resultBeat;

  int _calculateEfficiencyBonus() {
    return oneFlipAheadEfficiencyBonus(
      acceptedSteps: _stepsThisKitchen,
      minimumSteps: _minimumSteps,
      switchChanges: _switchChangesThisKitchen,
      minimumSwitchChanges: _level.certifiedSolution.length,
    );
  }

  SwitchState _opposite(SwitchState state) => switch (state) {
    SwitchState.left => SwitchState.right,
    SwitchState.right => SwitchState.left,
  };

  void _record(String type, Map<String, Object?> values) {
    _debugEvents.add(PulseDebugEvent(type: type, at: _now(), values: values));
  }
}

PulseDifficulty _playableDifficulty(PulseDifficulty difficulty) =>
    difficulty == PulseDifficulty.tutorial ? PulseDifficulty.easy : difficulty;

int _plateCount(PulseDifficulty difficulty) => switch (difficulty) {
  PulseDifficulty.tutorial || PulseDifficulty.easy => 5,
  PulseDifficulty.normal || PulseDifficulty.hard => 3,
};

int oneFlipAheadEfficiencyBonus({
  required int acceptedSteps,
  required int minimumSteps,
  required int switchChanges,
  required int minimumSwitchChanges,
}) {
  const maximumBonus = 200;
  final unnecessaryChanges = math.max(0, switchChanges - minimumSwitchChanges);
  final unnecessarySteps = math.max(0, acceptedSteps - minimumSteps);
  return math.max(
    0,
    maximumBonus - unnecessaryChanges * 50 - unnecessarySteps * 25,
  );
}
