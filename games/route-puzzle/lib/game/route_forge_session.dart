import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'route_forge.dart';

abstract interface class ForgeSeedSource {
  int nextSeed();
}

class SystemForgeSeedSource implements ForgeSeedSource {
  @override
  int nextSeed() => DateTime.now().microsecondsSinceEpoch & 0x7fffffff;
}

abstract interface class ForgeClock {
  DateTime now();
}

class SystemForgeClock implements ForgeClock {
  const SystemForgeClock();

  @override
  DateTime now() => DateTime.now();
}

enum ForgeFeedbackEvent { rotate, placed, solved, rejected, undo }

abstract interface class ForgeFeedback {
  void play(
    ForgeFeedbackEvent event, {
    required bool soundEnabled,
    required bool hapticsEnabled,
  });
}

class SystemForgeFeedback implements ForgeFeedback {
  static const MethodChannel _channel = MethodChannel(
    'games_factory/route_forge_feedback',
  );

  @override
  void play(
    ForgeFeedbackEvent event, {
    required bool soundEnabled,
    required bool hapticsEnabled,
  }) {
    if (!soundEnabled && !hapticsEnabled) {
      return;
    }
    unawaited(
      _play(event, soundEnabled: soundEnabled, hapticsEnabled: hapticsEnabled),
    );
  }

  Future<void> _play(
    ForgeFeedbackEvent event, {
    required bool soundEnabled,
    required bool hapticsEnabled,
  }) async {
    try {
      await _channel.invokeMethod<void>('play', <String, Object>{
        'event': event.name,
        'soundEnabled': soundEnabled,
        'hapticsEnabled': hapticsEnabled,
      });
    } on MissingPluginException {
      // Android is the prototype target; desktop/web remain build surfaces.
    } on PlatformException {
      // Feedback failure must never block a puzzle transition.
    }
  }
}

class SilentForgeFeedback implements ForgeFeedback {
  const SilentForgeFeedback();

  @override
  void play(
    ForgeFeedbackEvent event, {
    required bool soundEnabled,
    required bool hapticsEnabled,
  }) {}
}

class SavedRouteForgeSession {
  const SavedRouteForgeSession({
    required this.run,
    required this.tutorialSeen,
    required this.tutorialIntroDismissed,
    required this.soundEnabled,
    required this.hapticsEnabled,
    required this.difficulty,
    required this.puzzlesSolved,
    required this.bestElapsedByDifficulty,
    required this.elapsed,
  });

  static const int version = 3;

  final RouteForgeSnapshot run;
  final bool tutorialSeen;
  final bool tutorialIntroDismissed;
  final bool soundEnabled;
  final bool hapticsEnabled;
  final ForgeDifficulty difficulty;
  final int puzzlesSolved;
  final Map<ForgeDifficulty, Duration> bestElapsedByDifficulty;
  final Duration elapsed;

  String encode() => jsonEncode(<String, Object?>{
    'version': version,
    'run': run.toJson(),
    'tutorialSeen': tutorialSeen,
    'tutorialIntroDismissed': tutorialIntroDismissed,
    'soundEnabled': soundEnabled,
    'hapticsEnabled': hapticsEnabled,
    'difficulty': difficulty.name,
    'puzzlesSolved': puzzlesSolved,
    'bestElapsedMilliseconds': <String, int>{
      for (final entry in bestElapsedByDifficulty.entries)
        entry.key.name: entry.value.inMilliseconds,
    },
    'elapsedMilliseconds': elapsed.inMilliseconds,
  });

  static SavedRouteForgeSession? tryDecode(String? encoded) {
    if (encoded == null || encoded.isEmpty) {
      return null;
    }
    try {
      final value = jsonDecode(encoded);
      if (value is! Map<String, Object?> ||
          (value['version'] != 1 &&
              value['version'] != 2 &&
              value['version'] != version)) {
        return null;
      }
      final puzzlesSolved = value['puzzlesSolved'];
      final elapsedMilliseconds = value['elapsedMilliseconds'] ?? 0;
      final bestElapsedMilliseconds = value['bestElapsedMilliseconds'];
      if (puzzlesSolved is! int ||
          puzzlesSolved < 0 ||
          elapsedMilliseconds is! int ||
          elapsedMilliseconds < 0 ||
          (bestElapsedMilliseconds != null &&
              bestElapsedMilliseconds is! Map)) {
        return null;
      }
      final bestElapsedByDifficulty = <ForgeDifficulty, Duration>{};
      if (bestElapsedMilliseconds case final Map bestValues) {
        for (final difficulty in ForgeDifficulty.values) {
          final milliseconds = bestValues[difficulty.name];
          if (milliseconds == null) {
            continue;
          }
          if (milliseconds is! int || milliseconds < 0) {
            return null;
          }
          bestElapsedByDifficulty[difficulty] = Duration(
            milliseconds: milliseconds,
          );
        }
      }
      return SavedRouteForgeSession(
        run: RouteForgeSnapshot.fromJson(value['run']),
        tutorialSeen: value['tutorialSeen'] as bool? ?? false,
        tutorialIntroDismissed:
            value['tutorialIntroDismissed'] as bool? ??
            (value['tutorialSeen'] as bool? ?? false),
        soundEnabled: value['soundEnabled'] as bool? ?? true,
        hapticsEnabled: value['hapticsEnabled'] as bool? ?? true,
        difficulty: ForgeDifficulty.values.byName(
          value['difficulty'] as String? ?? ForgeDifficulty.easy.name,
        ),
        puzzlesSolved: puzzlesSolved,
        bestElapsedByDifficulty: bestElapsedByDifficulty,
        elapsed: Duration(milliseconds: elapsedMilliseconds),
      );
    } on Object {
      return null;
    }
  }
}

class RouteForgeSession extends ChangeNotifier {
  RouteForgeSession._({
    required this._engine,
    required this._seedSource,
    required this._feedback,
    required this._tutorialSeen,
    required this._tutorialIntroDismissed,
    required this._soundEnabled,
    required this._hapticsEnabled,
    required this._difficulty,
    required this._puzzlesSolved,
    required Map<ForgeDifficulty, Duration> bestElapsedByDifficulty,
    required this._clock,
    required Duration elapsed,
  }) : _isPaused = !_tutorialIntroDismissed,
       _bestElapsedByDifficulty = Map<ForgeDifficulty, Duration>.from(
         bestElapsedByDifficulty,
       ),
       _elapsed = elapsed {
    _lastNotifiedSecond = elapsed.inSeconds;
    if (_tutorialIntroDismissed && !_engine.isSolved) {
      _timerStartedAt = _clock.now();
    }
  }

  factory RouteForgeSession.restore({
    required ForgeSeedSource seedSource,
    required ForgeFeedback feedback,
    ForgeClock clock = const SystemForgeClock(),
    String? encoded,
  }) {
    final saved = SavedRouteForgeSession.tryDecode(encoded);
    return RouteForgeSession._(
      engine: saved == null
          ? RouteForgeEngine(RoutePuzzle.tutorial())
          : RouteForgeEngine.fromSnapshot(saved.run),
      seedSource: seedSource,
      feedback: feedback,
      tutorialSeen: saved?.tutorialSeen ?? false,
      tutorialIntroDismissed: saved?.tutorialIntroDismissed ?? false,
      soundEnabled: saved?.soundEnabled ?? true,
      hapticsEnabled: saved?.hapticsEnabled ?? true,
      difficulty: saved?.difficulty ?? ForgeDifficulty.easy,
      puzzlesSolved: saved?.puzzlesSolved ?? 0,
      bestElapsedByDifficulty:
          saved?.bestElapsedByDifficulty ?? <ForgeDifficulty, Duration>{},
      clock: clock,
      elapsed: saved?.elapsed ?? Duration.zero,
    );
  }

  RouteForgeEngine _engine;
  final ForgeSeedSource _seedSource;
  final ForgeFeedback _feedback;
  bool _tutorialSeen;
  bool _tutorialIntroDismissed;
  bool _soundEnabled;
  bool _hapticsEnabled;
  ForgeDifficulty _difficulty;
  int _puzzlesSolved;
  final Map<ForgeDifficulty, Duration> _bestElapsedByDifficulty;
  final ForgeClock _clock;
  Duration _elapsed;
  DateTime? _timerStartedAt;
  int _lastNotifiedSecond = 0;
  bool _isPaused;
  PlacementFailure _lastPlacementFailure = PlacementFailure.none;

  RouteForgeEngine get engine => _engine;
  bool get tutorialSeen => _tutorialSeen;
  bool get tutorialIntroDismissed => _tutorialIntroDismissed;
  bool get soundEnabled => _soundEnabled;
  bool get hapticsEnabled => _hapticsEnabled;
  ForgeDifficulty get difficulty => _difficulty;
  int get puzzlesSolved => _puzzlesSolved;
  Duration? bestElapsedFor(ForgeDifficulty difficulty) =>
      _bestElapsedByDifficulty[difficulty];

  String bestElapsedLabelFor(ForgeDifficulty difficulty) {
    final best = bestElapsedFor(difficulty);
    return best == null ? '—' : _formatElapsed(best);
  }

  Duration get elapsed {
    final startedAt = _timerStartedAt;
    if (startedAt == null) {
      return _elapsed;
    }
    final active = _clock.now().difference(startedAt);
    return _elapsed + (active.isNegative ? Duration.zero : active);
  }

  String get elapsedLabel => _formatElapsed(elapsed);

  String _formatElapsed(Duration duration) {
    final totalSeconds = duration.inSeconds;
    final hours = totalSeconds ~/ 3600;
    final minutes = (totalSeconds % 3600) ~/ 60;
    final seconds = totalSeconds % 60;
    final minuteLabel = minutes.toString().padLeft(2, '0');
    final secondLabel = seconds.toString().padLeft(2, '0');
    return hours == 0
        ? '$minuteLabel:$secondLabel'
        : '$hours:$minuteLabel:$secondLabel';
  }

  bool get isPaused => _isPaused;
  bool get acceptsGameplayInput =>
      _tutorialIntroDismissed && !_isPaused && !_engine.isSolved;
  bool get awaitingTutorialFinish => !_tutorialSeen && _engine.isSolved;

  String get prompt {
    if (_engine.isSolved) {
      return 'Route complete — the signal joined both knots.';
    }
    if (_engine.isBudgetExhausted) {
      return 'Route incomplete. Undo a piece or start a new labyrinth.';
    }
    final rejectionPrompt = switch (_lastPlacementFailure) {
      PlacementFailure.none => null,
      PlacementFailure.noSelectedPiece => 'Choose a route piece first.',
      PlacementFailure.unavailablePiece =>
        'That route piece is no longer available.',
      PlacementFailure.occupied => 'That cell already holds a route piece.',
      PlacementFailure.terminal =>
        'The amber knots are fixed. Place between them.',
      PlacementFailure.outsideBoard =>
        'Place the route piece inside the board.',
      PlacementFailure.budgetSpent =>
        'No pieces remain. Undo one or start a new labyrinth.',
      PlacementFailure.crossesBarrier =>
        'That piece points through a wall. Rotate it or choose another cell.',
      PlacementFailure.connectorConflict =>
        'That connector conflicts with its neighbour. Rotate or move it.',
    };
    if (rejectionPrompt != null) {
      return rejectionPrompt;
    }
    if (_engine.selectedToken == null) {
      return _tutorialSeen
          ? 'Choose a route piece. Every placement spends the budget.'
          : 'Choose the straight piece. The corner leads into a dead branch.';
    }
    return 'Rotate if needed, then tap a cell between the amber knots.';
  }

  void beginTutorial() {
    if (_tutorialIntroDismissed) {
      return;
    }
    _tutorialIntroDismissed = true;
    _isPaused = false;
    _resetTimer(start: true);
    notifyListeners();
  }

  void finishTutorial() {
    if (!awaitingTutorialFinish) {
      return;
    }
    _tutorialSeen = true;
    _difficulty = ForgeDifficulty.easy;
    _isPaused = false;
    _loadGeneratedPuzzle();
  }

  void replayTutorial() {
    if (!awaitingTutorialFinish) {
      return;
    }
    _engine.restart();
    _tutorialIntroDismissed = false;
    _isPaused = true;
    _lastPlacementFailure = PlacementFailure.none;
    _resetTimer(start: false);
    notifyListeners();
  }

  void selectToken(int? index) {
    if (!acceptsGameplayInput || !_engine.selectToken(index)) {
      return;
    }
    _lastPlacementFailure = PlacementFailure.none;
    notifyListeners();
  }

  void rotateSelected() {
    if (!acceptsGameplayInput || !_engine.rotateSelected()) {
      return;
    }
    _lastPlacementFailure = PlacementFailure.none;
    _feedback.play(
      ForgeFeedbackEvent.rotate,
      soundEnabled: _soundEnabled,
      hapticsEnabled: _hapticsEnabled,
    );
    notifyListeners();
  }

  PlacementResult placeSelected(ForgeCell cell) {
    if (!acceptsGameplayInput) {
      return PlacementResult(
        accepted: false,
        solved: _engine.isSolved,
        budgetExhausted: _engine.isBudgetExhausted,
        failure: PlacementFailure.noSelectedPiece,
      );
    }
    final result = _engine.placeSelected(cell);
    _lastPlacementFailure = result.failure;
    _feedback.play(
      result.accepted
          ? result.solved
                ? ForgeFeedbackEvent.solved
                : ForgeFeedbackEvent.placed
          : ForgeFeedbackEvent.rejected,
      soundEnabled: _soundEnabled,
      hapticsEnabled: _hapticsEnabled,
    );
    if (result.solved) {
      _stopTimer();
      if (_tutorialSeen) {
        _puzzlesSolved += 1;
        final previous = _bestElapsedByDifficulty[_difficulty];
        if (previous == null || elapsed < previous) {
          _bestElapsedByDifficulty[_difficulty] = elapsed;
        }
      }
    }
    notifyListeners();
    return result;
  }

  void undo() {
    if (_isPaused || !_engine.undo()) {
      return;
    }
    _lastPlacementFailure = PlacementFailure.none;
    _feedback.play(
      ForgeFeedbackEvent.undo,
      soundEnabled: _soundEnabled,
      hapticsEnabled: _hapticsEnabled,
    );
    notifyListeners();
  }

  void restartPuzzle() {
    if (_tutorialSeen) {
      _loadGeneratedPuzzle();
      return;
    }
    _engine.restart();
    _lastPlacementFailure = PlacementFailure.none;
    _isPaused = false;
    _resetTimer(start: true);
    notifyListeners();
  }

  void replayPuzzle() {
    if (!_tutorialSeen || !_engine.isSolved) {
      return;
    }
    _engine.restart();
    _lastPlacementFailure = PlacementFailure.none;
    _isPaused = false;
    _resetTimer(start: true);
    notifyListeners();
  }

  void nextPuzzle() {
    if (!_tutorialSeen || !_engine.isSolved) {
      return;
    }
    _loadGeneratedPuzzle();
  }

  void setDifficulty(ForgeDifficulty value) {
    if (_difficulty == value) {
      return;
    }
    final remainPaused = _isPaused;
    _difficulty = value;
    if (_tutorialSeen) {
      _loadGeneratedPuzzle(paused: remainPaused);
    } else {
      notifyListeners();
    }
  }

  void pause() {
    if (_isPaused || _engine.isSolved) {
      return;
    }
    _stopTimer();
    _isPaused = true;
    notifyListeners();
  }

  void resume() {
    if (!_isPaused || !_tutorialIntroDismissed || _engine.isSolved) {
      return;
    }
    _isPaused = false;
    _startTimer();
    notifyListeners();
  }

  void tick() {
    if (_timerStartedAt == null) {
      return;
    }
    final currentSecond = elapsed.inSeconds;
    if (currentSecond == _lastNotifiedSecond) {
      return;
    }
    _lastNotifiedSecond = currentSecond;
    notifyListeners();
  }

  void setSoundEnabled(bool value) {
    if (_soundEnabled == value) {
      return;
    }
    _soundEnabled = value;
    notifyListeners();
  }

  void setHapticsEnabled(bool value) {
    if (_hapticsEnabled == value) {
      return;
    }
    _hapticsEnabled = value;
    notifyListeners();
  }

  String encode() => SavedRouteForgeSession(
    run: _engine.snapshot(),
    tutorialSeen: _tutorialSeen,
    tutorialIntroDismissed: _tutorialIntroDismissed,
    soundEnabled: _soundEnabled,
    hapticsEnabled: _hapticsEnabled,
    difficulty: _difficulty,
    puzzlesSolved: _puzzlesSolved,
    bestElapsedByDifficulty: _bestElapsedByDifficulty,
    elapsed: elapsed,
  ).encode();

  void _loadGeneratedPuzzle({bool paused = false}) {
    _stopTimer();
    _engine = RouteForgeEngine(
      RouteForgeGenerator.generate(
        seed: _seedSource.nextSeed(),
        difficulty: _difficulty,
      ),
    );
    _lastPlacementFailure = PlacementFailure.none;
    _isPaused = paused;
    _resetTimer(start: !paused);
    notifyListeners();
  }

  void _startTimer() {
    _timerStartedAt ??= _clock.now();
  }

  void _stopTimer() {
    final startedAt = _timerStartedAt;
    if (startedAt == null) {
      return;
    }
    final active = _clock.now().difference(startedAt);
    if (!active.isNegative) {
      _elapsed += active;
    }
    _timerStartedAt = null;
    _lastNotifiedSecond = _elapsed.inSeconds;
  }

  void _resetTimer({required bool start}) {
    _elapsed = Duration.zero;
    _timerStartedAt = start ? _clock.now() : null;
    _lastNotifiedSecond = 0;
  }
}
