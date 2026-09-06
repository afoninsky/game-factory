import 'dart:convert';
import 'dart:js_interop';

@JS('localStorage.getItem')
external JSString? _read(JSString key);
@JS('localStorage.setItem')
external void _write(JSString key, JSString value);
@JS('cascadeAudio.feedback')
external void _feedback(JSString event, JSBoolean haptics);
@JS('cascadeAudio.configure')
external void _configure(JSString config);

class DispatchPlatform {
  Future<String?> read() async => _read('cascade-dispatch-v1'.toJS)?.toDart;
  Future<void> write(String value) async =>
      _write('cascade-dispatch-v1'.toJS, value.toJS);
  Future<void> configureAudio({
    required bool sound,
    required bool music,
    required bool active,
  }) async {
    _configure(
      jsonEncode({'sound': sound, 'music': music, 'active': active}).toJS,
    );
  }

  Future<void> feedback(
    String event, {
    required bool sound,
    required bool haptics,
  }) async {
    _feedback(event.toJS, haptics.toJS);
  }
}
