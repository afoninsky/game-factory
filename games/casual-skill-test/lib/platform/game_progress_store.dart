import 'package:flutter/services.dart';

final class GameProgress {
  const GameProgress({
    this.bestScore = 0,
    this.runNumber = 0,
    this.tutorialComplete = false,
  });

  factory GameProgress.fromPlatform(Object? value) {
    if (value is! Map<Object?, Object?>) return const GameProgress();
    return GameProgress(
      bestScore: _sanitizeCounter(value['bestScore']),
      runNumber: _sanitizeCounter(value['runNumber']),
      tutorialComplete: value['tutorialComplete'] == true,
    );
  }

  final int bestScore;
  final int runNumber;
  final bool tutorialComplete;

  Map<String, Object> toPlatform() => <String, Object>{
    'bestScore': _sanitizeCounter(bestScore),
    'runNumber': _sanitizeCounter(runNumber),
    'tutorialComplete': tutorialComplete,
  };
}

abstract interface class GameProgressStore {
  Future<GameProgress> load();

  Future<void> save(GameProgress progress);
}

final class PlatformGameProgressStore implements GameProgressStore {
  const PlatformGameProgressStore();

  static const MethodChannel _channel = MethodChannel(
    'games_factory/shardsway_progress',
  );

  @override
  Future<GameProgress> load() async {
    try {
      return GameProgress.fromPlatform(await _channel.invokeMethod('load'));
    } on MissingPluginException {
      return const GameProgress();
    } on PlatformException {
      return const GameProgress();
    }
  }

  @override
  Future<void> save(GameProgress progress) async {
    try {
      await _channel.invokeMethod<void>('save', progress.toPlatform());
    } on MissingPluginException {
      // Browser preview and unsupported platforms retain restoration state only.
    } on PlatformException {
      // Persistence failure must never interrupt an active run.
    }
  }
}

int _sanitizeCounter(Object? value) {
  if (value is! int || value < 0 || value > 1000000000) return 0;
  return value;
}
