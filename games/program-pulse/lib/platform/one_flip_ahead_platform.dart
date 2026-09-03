import 'dart:async';

import 'package:flutter/services.dart';

import '../game/one_flip_ahead_mode.dart';
import '../game/one_flip_ahead_puzzles.dart';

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

  static const MethodChannel _channel = MethodChannel(
    'games_factory/one_flip_ahead',
  );

  @override
  Future<OneFlipAheadPreferences> loadPreferences() async {
    try {
      final values = await _channel.invokeMapMethod<Object?, Object?>(
        'loadPreferences',
      );
      return OneFlipAheadPreferences.fromMap(values);
    } on MissingPluginException {
      return const OneFlipAheadPreferences();
    } on PlatformException {
      return const OneFlipAheadPreferences();
    }
  }

  @override
  Future<void> savePreferences(OneFlipAheadPreferences preferences) =>
      _invoke('savePreferences', preferences.toMap());

  @override
  Future<List<int>> recordScore({
    required int score,
    required OneFlipAheadMode mode,
    required PulseDifficulty difficulty,
  }) async {
    try {
      final scores = await _channel.invokeListMethod<int>(
        'recordScore',
        <String, Object>{
          'score': score,
          'mode': mode.name,
          'difficulty': difficulty.name,
        },
      );
      return List<int>.unmodifiable(scores ?? <int>[score]);
    } on MissingPluginException {
      return <int>[score];
    } on PlatformException {
      return <int>[score];
    }
  }

  @override
  Future<void> startMusic({required bool enabled, required double intensity}) =>
      _invoke('startMusic', <String, Object>{
        'enabled': enabled,
        'intensity': intensity.clamp(0, 1),
      });

  @override
  Future<void> setMusic({required bool enabled, required double intensity}) =>
      _invoke('setMusic', <String, Object>{
        'enabled': enabled,
        'intensity': intensity.clamp(0, 1),
      });

  @override
  Future<void> pauseMusic() => _invoke('pauseMusic');

  @override
  Future<void> resumeMusic() => _invoke('resumeMusic');

  @override
  Future<void> stopMusic() => _invoke('stopMusic');

  @override
  void play(
    KitchenFeedbackEvent event, {
    required bool soundEnabled,
    required bool hapticsEnabled,
    int variation = 0,
  }) {
    if (!soundEnabled && !hapticsEnabled) return;
    unawaited(
      _invoke('play', <String, Object>{
        'event': event.name,
        'soundEnabled': soundEnabled,
        'hapticsEnabled': hapticsEnabled,
        'variation': variation,
      }),
    );
  }

  Future<void> _invoke(String method, [Map<String, Object>? arguments]) async {
    try {
      await _channel.invokeMethod<void>(method, arguments);
    } on MissingPluginException {
      // Android owns production feedback; tests and other targets stay silent.
    } on PlatformException {
      // Feedback and preference failures never block deterministic gameplay.
    }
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
