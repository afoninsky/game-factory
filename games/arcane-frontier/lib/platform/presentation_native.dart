import 'package:flutter/services.dart';

import '../input/semantic_input.dart';
import 'presentation.dart';

class DevicePresentation implements PresentationPlatform {
  DevicePresentation() {
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'pad') {
        final arguments = call.arguments;
        _pad = arguments == null
            ? null
            : PadSnapshot.fromJson(Map<String, dynamic>.from(arguments as Map));
      }
    });
  }
  static const _channel = MethodChannel('arcane_frontier/presentation');
  PadSnapshot? _pad;
  @override
  Future<String?> readPreferences() =>
      _channel.invokeMethod<String>('preferences');
  @override
  Future<void> writePreferences(String value) =>
      _channel.invokeMethod<void>('setPreferences', value);
  @override
  PadSnapshot? readPad() => _pad;
  @override
  Future<bool> enableSound() async =>
      await _channel.invokeMethod<bool>('enableSound') ?? false;
  @override
  void sound(String cue, double gain) {
    _channel
        .invokeMethod<void>('sound', {'cue': cue, 'gain': gain})
        .catchError((Object _) {});
  }

  @override
  void dispose() {
    _channel.setMethodCallHandler(null);
  }
}
