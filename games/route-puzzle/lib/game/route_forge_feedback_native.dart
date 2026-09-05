import 'dart:async';

import 'package:flutter/services.dart';

const MethodChannel _channel = MethodChannel(
  'games_factory/route_forge_feedback',
);

void play(
  String event, {
  required bool soundEnabled,
  required bool hapticsEnabled,
}) {
  unawaited(
    _invoke(event, soundEnabled: soundEnabled, hapticsEnabled: hapticsEnabled),
  );
}

Future<void> _invoke(
  String event, {
  required bool soundEnabled,
  required bool hapticsEnabled,
}) async {
  try {
    await _channel.invokeMethod<void>('play', <String, Object>{
      'event': event,
      'soundEnabled': soundEnabled,
      'hapticsEnabled': hapticsEnabled,
    });
  } on MissingPluginException {
    // Optional platform feedback never blocks a puzzle transition.
  } on PlatformException {
    // Optional platform feedback never blocks a puzzle transition.
  }
}
