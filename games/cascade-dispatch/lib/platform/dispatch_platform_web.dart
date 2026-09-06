import 'dart:js_interop';

@JS('localStorage.getItem')
external JSString? _read(JSString key);
@JS('localStorage.setItem')
external void _write(JSString key, JSString value);

class DispatchPlatform {
  Future<String?> read() async => _read('cascade-dispatch-v1'.toJS)?.toDart;
  Future<void> write(String value) async =>
      _write('cascade-dispatch-v1'.toJS, value.toJS);
  Future<void> feedback(
    String event, {
    required bool sound,
    required bool haptics,
  }) async {}
}
