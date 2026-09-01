import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'signal_loom.dart';

abstract interface class RunSeedSource {
  int nextSeed();
}

class SystemRunSeedSource implements RunSeedSource {
  @override
  int nextSeed() => DateTime.now().microsecondsSinceEpoch & 0x7fffffff;
}

abstract interface class LoomFeedback {
  void onPlacement(
    PlacementResult result, {
    required bool soundEnabled,
    required bool hapticsEnabled,
  });
}

class SystemLoomFeedback implements LoomFeedback {
  @override
  void onPlacement(
    PlacementResult result, {
    required bool soundEnabled,
    required bool hapticsEnabled,
  }) {
    if (soundEnabled) {
      unawaited(SystemSound.play(SystemSoundType.click));
    }
    if (!hapticsEnabled) {
      return;
    }
    if (result.contractCompleted) {
      unawaited(HapticFeedback.mediumImpact());
    } else if (result.clearedLine) {
      unawaited(HapticFeedback.lightImpact());
    } else {
      unawaited(HapticFeedback.selectionClick());
    }
  }
}

class SilentLoomFeedback implements LoomFeedback {
  const SilentLoomFeedback();

  @override
  void onPlacement(
    PlacementResult result, {
    required bool soundEnabled,
    required bool hapticsEnabled,
  }) {}
}

class SignalLoomSession extends ChangeNotifier {
  SignalLoomSession._({
    required this._engine,
    required this._seedSource,
    required this._feedback,
    required bool tutorialSeen,
    required this._soundEnabled,
    required this._hapticsEnabled,
  }) : _tutorialSeen = tutorialSeen,
       _isPaused = !tutorialSeen;

  factory SignalLoomSession.restore({
    required RunSeedSource seedSource,
    required LoomFeedback feedback,
    String? encoded,
  }) {
    final saved = SavedSignalLoomSession.tryDecode(encoded);
    final tutorialSeen =
        saved != null &&
        saved.tutorialSeen &&
        saved.guideVersion >= SavedSignalLoomSession.currentGuideVersion;
    return SignalLoomSession._(
      engine: saved == null
          ? SignalLoomEngine.newGame(seed: seedSource.nextSeed())
          : SignalLoomEngine.fromSnapshot(saved.run),
      seedSource: seedSource,
      feedback: feedback,
      tutorialSeen: tutorialSeen,
      soundEnabled: saved?.soundEnabled ?? true,
      hapticsEnabled: saved?.hapticsEnabled ?? true,
    );
  }

  SignalLoomEngine _engine;
  final RunSeedSource _seedSource;
  final LoomFeedback _feedback;
  bool _tutorialSeen;
  bool _soundEnabled;
  bool _hapticsEnabled;
  bool _isPaused;
  int? _selectedPieceIndex;
  bool _placementRejected = false;

  SignalLoomEngine get engine => _engine;
  bool get tutorialSeen => _tutorialSeen;
  bool get soundEnabled => _soundEnabled;
  bool get hapticsEnabled => _hapticsEnabled;
  bool get isPaused => _isPaused;
  int? get selectedPieceIndex => _selectedPieceIndex;
  bool get placementRejected => _placementRejected;
  bool get acceptsGameplayInput =>
      _tutorialSeen && !_isPaused && !_engine.gameOver;

  String get contractDescription {
    final first = _engine.contractTargets[0];
    final second = _engine.contractTargets[1];
    if (first.row == second.row) {
      return 'Row ${first.row + 1}, knots ${first.column + 1} and ${second.column + 1}';
    }
    return 'Column ${first.column + 1}, knots ${first.row + 1} and ${second.row + 1}';
  }

  void markTutorialSeen() {
    _tutorialSeen = true;
    _isPaused = false;
    notifyListeners();
  }

  void selectPiece(int? index) {
    if (!acceptsGameplayInput) {
      return;
    }
    if (index != null &&
        (index < 0 ||
            index >= _engine.hand.length ||
            _engine.hand[index] == null)) {
      return;
    }
    if (_selectedPieceIndex == index) {
      if (_placementRejected) {
        _placementRejected = false;
        notifyListeners();
      }
      return;
    }
    _selectedPieceIndex = index;
    _placementRejected = false;
    notifyListeners();
  }

  PlacementResult placePiece(int pieceIndex, int row, int column) {
    if (!acceptsGameplayInput) {
      return PlacementResult(placed: false, gameOver: _engine.gameOver);
    }
    final result = _engine.placePiece(pieceIndex, row, column);
    if (!result.placed) {
      _placementRejected = true;
      notifyListeners();
      return result;
    }
    _selectedPieceIndex = null;
    _placementRejected = false;
    _feedback.onPlacement(
      result,
      soundEnabled: _soundEnabled,
      hapticsEnabled: _hapticsEnabled,
    );
    notifyListeners();
    return result;
  }

  PlacementResult placeSelected(int row, int column) {
    final selected = _selectedPieceIndex;
    if (selected == null) {
      return PlacementResult(placed: false, gameOver: _engine.gameOver);
    }
    return placePiece(selected, row, column);
  }

  void pause() {
    if (_isPaused || _engine.gameOver) {
      return;
    }
    _isPaused = true;
    notifyListeners();
  }

  void resume() {
    if (!_isPaused || !_tutorialSeen || _engine.gameOver) {
      return;
    }
    _isPaused = false;
    notifyListeners();
  }

  void restart() {
    final bestScore = _engine.bestScore;
    _engine = SignalLoomEngine.newGame(
      seed: _seedSource.nextSeed(),
      bestScore: bestScore,
    );
    _selectedPieceIndex = null;
    _placementRejected = false;
    _isPaused = false;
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

  String encode() => SavedSignalLoomSession(
    run: _engine.snapshot(),
    tutorialSeen: _tutorialSeen,
    soundEnabled: _soundEnabled,
    hapticsEnabled: _hapticsEnabled,
    guideVersion: SavedSignalLoomSession.currentGuideVersion,
  ).encode();
}
