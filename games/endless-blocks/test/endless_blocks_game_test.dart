import 'dart:ui';

import 'package:endless_blocks/game/endless_blocks_game.dart';
import 'package:flame_test/flame_test.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWithGame<EndlessBlocksGame>(
    'loads the Flame scaffold with the prototype background',
    EndlessBlocksGame.new,
    (game) async {
      expect(game.isLoaded, isTrue);
      expect(game.backgroundColor(), const Color(0xFF101426));
    },
  );
}
