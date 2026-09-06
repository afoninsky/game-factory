import 'dart:convert';
import 'dart:js_interop';

import '../input/semantic_input.dart';
import 'presentation.dart';

@JS('atlasBridge.preferences')
external JSString? _preferences();
@JS('atlasBridge.setPreferences')
external void _setPreferences(JSString value);
@JS('atlasBridge.pad')
external JSString? _pad();
@JS('atlasBridge.enableSound')
external JSPromise<JSBoolean> _enableSound();
@JS('atlasBridge.sound')
external void _sound(JSString name, JSNumber gain);

class DevicePresentation implements PresentationPlatform {
  @override
  Future<String?> readPreferences() async => _preferences()?.toDart;
  @override
  Future<void> writePreferences(String value) async =>
      _setPreferences(value.toJS);
  @override
  PadSnapshot? readPad() {
    try {
      final raw = _pad()?.toDart;
      return raw == null
          ? null
          : PadSnapshot.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<bool> enableSound() async => (await _enableSound().toDart).toDart;
  @override
  void sound(String cue, double gain) => _sound(cue.toJS, gain.toJS);
  @override
  void dispose() {}
}
