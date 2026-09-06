import '../game/one_flip_ahead_mode.dart';
import '../game/one_flip_ahead_puzzles.dart';
import 'one_flip_ahead_platform_native.dart'
    if (dart.library.js_interop) 'one_flip_ahead_platform_web.dart'
    as backend;

enum KitchenFeedbackEvent {
  ui,
  prep,
  rotate,
  bell,
  move,
  delivery,
  failure,
  success,
}

final class OneFlipAheadPreferences {
  const OneFlipAheadPreferences({
    this.musicEnabled = true,
    this.soundEnabled = true,
    this.hapticsEnabled = true,
    this.difficulty = PulseDifficulty.easy,
    this.mode = OneFlipAheadMode.arcade,
  });

  final bool musicEnabled;
  final bool soundEnabled;
  final bool hapticsEnabled;
  final PulseDifficulty difficulty;
  final OneFlipAheadMode mode;

  OneFlipAheadPreferences copyWith({
    bool? musicEnabled,
    bool? soundEnabled,
    bool? hapticsEnabled,
    PulseDifficulty? difficulty,
    OneFlipAheadMode? mode,
  }) {
    return OneFlipAheadPreferences(
      musicEnabled: musicEnabled ?? this.musicEnabled,
      soundEnabled: soundEnabled ?? this.soundEnabled,
      hapticsEnabled: hapticsEnabled ?? this.hapticsEnabled,
      difficulty: difficulty ?? this.difficulty,
      mode: mode ?? this.mode,
    );
  }

  Map<String, Object> toMap() => <String, Object>{
    'musicEnabled': musicEnabled,
    'soundEnabled': soundEnabled,
    'hapticsEnabled': hapticsEnabled,
    'difficulty': difficulty.name,
    'mode': mode.name,
  };

  static OneFlipAheadPreferences fromMap(Map<Object?, Object?>? values) {
    if (values == null) return const OneFlipAheadPreferences();
    final difficultyName = values['difficulty'];
    final difficulty = PulseDifficulty.values
        .where(
          (value) =>
              value != PulseDifficulty.tutorial && value.name == difficultyName,
        )
        .firstOrNull;
    final modeName = values['mode'];
    final mode = OneFlipAheadMode.values
        .where((value) => value.name == modeName)
        .firstOrNull;
    return OneFlipAheadPreferences(
      musicEnabled: values['musicEnabled'] as bool? ?? true,
      soundEnabled: values['soundEnabled'] as bool? ?? true,
      hapticsEnabled: values['hapticsEnabled'] as bool? ?? true,
      difficulty: difficulty ?? PulseDifficulty.easy,
      mode: mode ?? OneFlipAheadMode.arcade,
    );
  }
}

abstract interface class OneFlipAheadPlatform {
  Future<OneFlipAheadPreferences> loadPreferences();

  Future<void> savePreferences(OneFlipAheadPreferences preferences);

  /// Records a completed shift and returns the descending local top five.
  Future<List<int>> recordScore({
    required int score,
    required OneFlipAheadMode mode,
    required PulseDifficulty difficulty,
  });

  Future<void> startMusic({required bool enabled, required double intensity});

  Future<void> setMusic({required bool enabled, required double intensity});

  Future<void> pauseMusic();

  Future<void> resumeMusic();

  Future<void> stopMusic();

  void play(
    KitchenFeedbackEvent event, {
    required bool soundEnabled,
    required bool hapticsEnabled,
    int variation = 0,
  });
}

final class SystemOneFlipAheadPlatform implements OneFlipAheadPlatform {
  const SystemOneFlipAheadPlatform();

  @override
  Future<OneFlipAheadPreferences> loadPreferences() async {
    final values = await backend.loadPreferences();
    return OneFlipAheadPreferences.fromMap(values);
  }

  @override
  Future<void> savePreferences(OneFlipAheadPreferences preferences) =>
      backend.savePreferences(preferences.toMap());

  @override
  Future<List<int>> recordScore({
    required int score,
    required OneFlipAheadMode mode,
    required PulseDifficulty difficulty,
  }) async {
    final scores = await backend.recordScore(
      score: score,
      mode: mode.name,
      difficulty: difficulty.name,
    );
    return List<int>.unmodifiable(scores ?? <int>[score]);
  }

  @override
  Future<void> startMusic({required bool enabled, required double intensity}) =>
      backend.startMusic(
        enabled: enabled,
        intensity: intensity.clamp(0, 1).toDouble(),
      );

  @override
  Future<void> setMusic({required bool enabled, required double intensity}) =>
      backend.setMusic(
        enabled: enabled,
        intensity: intensity.clamp(0, 1).toDouble(),
      );

  @override
  Future<void> pauseMusic() => backend.pauseMusic();

  @override
  Future<void> resumeMusic() => backend.resumeMusic();

  @override
  Future<void> stopMusic() => backend.stopMusic();

  @override
  void play(
    KitchenFeedbackEvent event, {
    required bool soundEnabled,
    required bool hapticsEnabled,
    int variation = 0,
  }) {
    if (!soundEnabled && !hapticsEnabled) return;
    backend.play(
      event.name,
      soundEnabled: soundEnabled,
      hapticsEnabled: hapticsEnabled,
      variation: variation,
    );
  }
}

final class SilentOneFlipAheadPlatform implements OneFlipAheadPlatform {
  const SilentOneFlipAheadPlatform({
    this.preferences = const OneFlipAheadPreferences(),
  });

  final OneFlipAheadPreferences preferences;

  @override
  Future<OneFlipAheadPreferences> loadPreferences() async => preferences;

  @override
  Future<void> savePreferences(OneFlipAheadPreferences preferences) async {}

  @override
  Future<List<int>> recordScore({
    required int score,
    required OneFlipAheadMode mode,
    required PulseDifficulty difficulty,
  }) async => <int>[score];

  @override
  Future<void> startMusic({
    required bool enabled,
    required double intensity,
  }) async {}

  @override
  Future<void> setMusic({
    required bool enabled,
    required double intensity,
  }) async {}

  @override
  Future<void> pauseMusic() async {}

  @override
  Future<void> resumeMusic() async {}

  @override
  Future<void> stopMusic() async {}

  @override
  void play(
    KitchenFeedbackEvent event, {
    required bool soundEnabled,
    required bool hapticsEnabled,
    int variation = 0,
  }) {}
}
