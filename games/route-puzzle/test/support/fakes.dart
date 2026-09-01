import 'package:route_puzzle/game/route_forge_session.dart';

class SequenceSeedSource implements ForgeSeedSource {
  SequenceSeedSource(this._seeds);

  final List<int> _seeds;
  int _index = 0;

  @override
  int nextSeed() {
    final seed = _seeds[_index % _seeds.length];
    _index += 1;
    return seed;
  }
}

class MutableForgeClock implements ForgeClock {
  MutableForgeClock([DateTime? initial])
    : _now = initial ?? DateTime.utc(2026, 8, 31);

  DateTime _now;

  @override
  DateTime now() => _now;

  void advance(Duration duration) {
    _now = _now.add(duration);
  }
}

class RecordingForgeFeedback implements ForgeFeedback {
  final List<ForgeFeedbackEvent> events = <ForgeFeedbackEvent>[];

  @override
  void play(
    ForgeFeedbackEvent event, {
    required bool soundEnabled,
    required bool hapticsEnabled,
  }) {
    events.add(event);
  }
}
