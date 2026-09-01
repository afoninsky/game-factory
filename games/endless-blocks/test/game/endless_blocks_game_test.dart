import 'package:endless_blocks/game/endless_blocks_game.dart';
import 'package:endless_blocks/game/signal_loom_session.dart';
import 'package:endless_blocks/ui/loom_theme.dart';
import 'package:flame_test/flame_test.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fakes.dart';

void main() {
  late SignalLoomSession session;

  testWithGame<EndlessBlocksGame>(
    'loads the Flame surface and accepts a deterministic placement',
    () {
      session = SignalLoomSession.restore(
        seedSource: FixedSeedSource(7),
        feedback: const SilentLoomFeedback(),
      )..markTutorialSeen();
      return EndlessBlocksGame(session: session);
    },
    (game) async {
      expect(game.isLoaded, isTrue);
      expect(game.backgroundColor(), LoomColors.night);

      game.selectPiece(0);
      final result = game.placeSelectedAt(0, 0);

      expect(result.placed, isTrue);
      expect(session.engine.moves, 1);
      expect(session.engine.score, greaterThan(0));
    },
  );
}
