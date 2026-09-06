import 'package:flutter/services.dart';

class DispatchPlatform {
  static const _channel = MethodChannel('games_factory/cascade_dispatch');
  Future<String?> read() => _channel.invokeMethod<String>('read');
  Future<void> write(String value) =>
      _channel.invokeMethod<void>('write', value);
  Future<void> feedback(
    String event, {
    required bool sound,
    required bool haptics,
  }) async {
    try {
      await _channel.invokeMethod<void>('feedback', <String, Object>{
        'event': event,
        'sound': sound,
        'haptics': haptics,
      });
    } on MissingPluginException {
      // Desktop and tests may have no adapter. Rules never depend on feedback.
    } on PlatformException {
      // Optional device feedback cannot reject an already accepted move.
    }
  }
}
