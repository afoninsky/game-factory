@TestOn('browser')
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:one_flip_ahead/game/one_flip_ahead_mode.dart';
import 'package:one_flip_ahead/game/one_flip_ahead_puzzles.dart';
import 'package:one_flip_ahead/platform/one_flip_ahead_platform.dart';

void main() {
  const platform = SystemOneFlipAheadPlatform();

  test('web platform persists preferences and scoped scores locally', () async {
    const preferences = OneFlipAheadPreferences(
      musicEnabled: false,
      soundEnabled: true,
      hapticsEnabled: false,
      difficulty: PulseDifficulty.hard,
      mode: OneFlipAheadMode.step,
    );

    await platform.savePreferences(preferences);
    expect((await platform.loadPreferences()).toMap(), preferences.toMap());

    final scores = await platform.recordScore(
      score: 2147483647,
      mode: OneFlipAheadMode.step,
      difficulty: PulseDifficulty.hard,
    );
    expect(scores, isNotEmpty);
    expect(scores.first, 2147483647);
    expect(scores.length, lessThanOrEqualTo(5));
  });

  test('web audio lifecycle accepts music and effect requests', () async {
    await platform.startMusic(enabled: true, intensity: .4);
    platform.play(
      KitchenFeedbackEvent.ui,
      soundEnabled: true,
      hapticsEnabled: false,
    );
    await platform.pauseMusic();
    await platform.resumeMusic();
    await platform.setMusic(enabled: true, intensity: .8);
    await platform.stopMusic();
  });
}
