import 'package:endless_blocks/game/signal_loom_session.dart';

class FixedSeedSource implements RunSeedSource {
  FixedSeedSource([this._next = 1]);

  int _next;

  @override
  int nextSeed() => _next++;
}
