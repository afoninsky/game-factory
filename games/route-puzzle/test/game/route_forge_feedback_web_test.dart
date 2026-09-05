@TestOn('browser')
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:route_puzzle/game/route_forge_session.dart';

void main() {
  test('web feedback accepts every shared gameplay event', () {
    final feedback = SystemForgeFeedback();
    for (final event in ForgeFeedbackEvent.values) {
      feedback.play(event, soundEnabled: true, hapticsEnabled: false);
    }
  });

  test('web feedback keeps sound and haptics independently configurable', () {
    final feedback = SystemForgeFeedback();
    feedback.play(
      ForgeFeedbackEvent.placed,
      soundEnabled: false,
      hapticsEnabled: true,
    );
  });
}
