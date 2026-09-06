import 'dart:async';

import 'package:flutter/services.dart';

const MethodChannel _channel = MethodChannel('games_factory/one_flip_ahead');

Future<Map<Object?, Object?>?> loadPreferences() async {
  try {
    return await _channel.invokeMapMethod<Object?, Object?>('loadPreferences');
  } on MissingPluginException {
    return null;
  } on PlatformException {
    return null;
  }
}

Future<void> savePreferences(Map<String, Object> preferences) =>
    _invoke('savePreferences', preferences);

Future<List<int>?> recordScore({
  required int score,
  required String mode,
  required String difficulty,
}) async {
  try {
    return await _channel.invokeListMethod<int>('recordScore', <String, Object>{
      'score': score,
      'mode': mode,
      'difficulty': difficulty,
    });
  } on MissingPluginException {
    return null;
  } on PlatformException {
    return null;
  }
}

Future<void> startMusic({required bool enabled, required double intensity}) =>
    _invoke('startMusic', <String, Object>{
      'enabled': enabled,
      'intensity': intensity,
    });

Future<void> setMusic({required bool enabled, required double intensity}) =>
    _invoke('setMusic', <String, Object>{
      'enabled': enabled,
      'intensity': intensity,
    });

Future<void> pauseMusic() => _invoke('pauseMusic');

Future<void> resumeMusic() => _invoke('resumeMusic');

Future<void> stopMusic() => _invoke('stopMusic');

void play(
  String event, {
  required bool soundEnabled,
  required bool hapticsEnabled,
  required int variation,
}) {
  unawaited(
    _invoke('play', <String, Object>{
      'event': event,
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
    // Optional platform feedback never blocks deterministic gameplay.
  } on PlatformException {
    // Optional platform feedback never blocks deterministic gameplay.
  }
}
