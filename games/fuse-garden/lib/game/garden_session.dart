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

  bool burn(GardenPosition position) {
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
}
