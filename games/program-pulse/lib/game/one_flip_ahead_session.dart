import 'dart:collection';

import 'package:flutter/foundation.dart';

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

final class OneFlipAheadSession extends ChangeNotifier {
  OneFlipAheadSession({
    OneFlipAheadSeedSource? seedSource,
    OneFlipAheadPuzzleFactory puzzleFactory = const OneFlipAheadPuzzleFactory(),
    this._rules = const OneFlipAheadRules(),
    OneFlipAheadNow? now,
    PulseDifficulty initialDifficulty = PulseDifficulty.tutorial,
    int? initialSeed,
  }) : _seedSource = seedSource ?? IncrementingSeedSource(),
       _puzzleFactory = puzzleFactory,
       _now = now ?? DateTime.now,
       _level = puzzleFactory.generate(initialDifficulty, initialSeed ?? 101) {
    _planningStartedAt = _now();
    _record('network_loaded', <String, Object?>{
      'difficulty': _level.difficultyLabel,
      'seed': _level.seed,
      'requestedSeed': _level.requestedSeed,
      'usedFallback': _level.usedFallback,
    });
  }

  final OneFlipAheadSeedSource _seedSource;
  final OneFlipAheadPuzzleFactory _puzzleFactory;
  final OneFlipAheadRules _rules;
  final OneFlipAheadNow _now;
  final List<FlipCommand> _commands = <FlipCommand>[];
  final List<PulseDebugEvent> _debugEvents = <PulseDebugEvent>[];

  late OneFlipAheadLevel _level;
  late DateTime _planningStartedAt;
  PulseRunResult? _result;
  int _visibleBeat = 0;
  bool _isPlaying = false;
  bool _isPlaybackPaused = false;

  OneFlipAheadLevel get level => _level;
  UnmodifiableListView<FlipCommand> get commands =>
      UnmodifiableListView<FlipCommand>(_commands);
  UnmodifiableListView<PulseDebugEvent> get debugEvents =>
      UnmodifiableListView<PulseDebugEvent>(_debugEvents);
  PulseRunResult? get result => _result;
  int get visibleBeat => _visibleBeat;
  bool get isPlaying => _isPlaying;
  bool get isPlaybackPaused => _isPlaybackPaused;
  bool get canEdit => !_isPlaying && !_isPlaybackPaused && _result == null;
  int get commandsRemaining => _level.puzzle.commandBudget - _commands.length;

  BeatSnapshot? get visibleSnapshot {
    final result = _result;
    if (result == null || _visibleBeat == 0) {
      return null;
    }
    return result.snapshotAt(_visibleBeat);
  }

  bool hasCommand(String switchId, int beat) =>
      _commands.contains(FlipCommand(switchId: switchId, beat: beat));

  void toggleCommand(String switchId, int beat) {
    if (!canEdit) {
      return;
    }
    final command = FlipCommand(switchId: switchId, beat: beat);
    if (_commands.remove(command)) {
      _record('command_removed', <String, Object?>{
        'switch': switchId,
        'beat': beat,
      });
    } else {
      if (_commands.length >= _level.puzzle.commandBudget) {
        _record('command_rejected_budget', <String, Object?>{
          'switch': switchId,
          'beat': beat,
        });
        notifyListeners();
        return;
      }
      _commands.add(command);
      _sortCommands();
      _record('command_added', <String, Object?>{
        'switch': switchId,
        'beat': beat,
      });
    }
    notifyListeners();
  }

  void runPlan() {
    if (_isPlaying || _isPlaybackPaused) {
      return;
    }
    _result = _rules.run(_level.puzzle, _commands);
    _visibleBeat = 0;
    _isPlaying = true;
    _isPlaybackPaused = false;
    _record('run_started', <String, Object?>{
      'plan': _planFingerprint(),
      'commands': _commands.length,
      'planningMilliseconds': _now()
          .difference(_planningStartedAt)
          .inMilliseconds,
    });
    notifyListeners();
  }

  bool advancePlayback() {
    final result = _result;
    if (!_isPlaying || result == null) {
      return false;
    }
    if (_visibleBeat < result.snapshots.length) {
      _visibleBeat += 1;
    }
    if (_visibleBeat == result.snapshots.length) {
      _isPlaying = false;
      _record('run_finished', <String, Object?>{
        'succeeded': result.succeeded,
        'reason': result.failure?.kind.name,
        'beat': result.resultBeat,
        'commands': result.commandsUsed,
        'optimal': result.optimalProgram,
      });
    }
    notifyListeners();
    return _isPlaying;
  }

  void pausePlayback() {
    if (!_isPlaying) {
      return;
    }
    _isPlaying = false;
    _isPlaybackPaused = true;
    _record('playback_paused', <String, Object?>{'beat': _visibleBeat});
    notifyListeners();
  }

  bool resumePlayback() {
    if (!_isPlaybackPaused || _result == null) {
      return false;
    }
    _isPlaybackPaused = false;
    _isPlaying = true;
    _record('playback_resumed', <String, Object?>{'beat': _visibleBeat});
    notifyListeners();
    return true;
  }

  void scrubTo(int beat) {
    final result = _result;
    if (_isPlaying || _isPlaybackPaused || result == null) {
      return;
    }
    final bounded = beat.clamp(1, result.snapshots.length);
    if (_visibleBeat == bounded) {
      return;
    }
    _visibleBeat = bounded;
    _record('scrubbed', <String, Object?>{'beat': bounded});
    notifyListeners();
  }

  void editPlan() {
    if (_isPlaying || _isPlaybackPaused || _result == null) {
      return;
    }
    _record('edit_plan', <String, Object?>{
      'previousResult': _result!.succeeded ? 'success' : 'failure',
    });
    _result = null;
    _visibleBeat = 0;
    _isPlaybackPaused = false;
    _planningStartedAt = _now();
    notifyListeners();
  }

  void clearPlan() {
    if (_isPlaying || _isPlaybackPaused) {
      return;
    }
    final removed = _commands.length;
    _commands.clear();
    _result = null;
    _visibleBeat = 0;
    _isPlaybackPaused = false;
    _planningStartedAt = _now();
    _record('plan_cleared', <String, Object?>{'commandsRemoved': removed});
    notifyListeners();
  }

  void chooseDifficulty(PulseDifficulty difficulty) {
    if (_isPlaying || _isPlaybackPaused) {
      return;
    }
    _load(difficulty, _seedSource.nextSeed());
  }

  void nextNetwork() {
    if (_isPlaying || _isPlaybackPaused) {
      return;
    }
    final difficulty = _level.difficulty == PulseDifficulty.tutorial
        ? PulseDifficulty.easy
        : _level.difficulty;
    _load(difficulty, _seedSource.nextSeed());
  }

  void _load(PulseDifficulty difficulty, int seed) {
    _level = _puzzleFactory.generate(difficulty, seed);
    _commands.clear();
    _result = null;
    _visibleBeat = 0;
    _isPlaying = false;
    _isPlaybackPaused = false;
    _planningStartedAt = _now();
    _record('network_loaded', <String, Object?>{
      'difficulty': _level.difficultyLabel,
      'seed': _level.seed,
      'requestedSeed': _level.requestedSeed,
      'usedFallback': _level.usedFallback,
    });
    notifyListeners();
  }

  void _sortCommands() {
    _commands.sort((a, b) {
      final beatOrder = a.beat.compareTo(b.beat);
      return beatOrder != 0 ? beatOrder : a.switchId.compareTo(b.switchId);
    });
  }

  String _planFingerprint() => _commands
      .map((command) => '${command.switchId}@${command.beat}')
      .join('|');

  void _record(String type, Map<String, Object?> values) {
    _debugEvents.add(PulseDebugEvent(type: type, at: _now(), values: values));
  }
}
