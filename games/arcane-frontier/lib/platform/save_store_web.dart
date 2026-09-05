import 'dart:js_interop';

import '../session.dart';

@JS('localStorage')
external BrowserStorage get _storage;

extension type BrowserStorage._(JSObject _) implements JSObject {
  external String? getItem(String key);
  external void setItem(String key, String value);
}

class DeviceSaveStore implements SaveStore {
  const DeviceSaveStore();
  static const _key = 'arcane_frontier.p0.v1';
  @override
  Future<String?> read() async => _storage.getItem(_key);
  @override
  Future<void> write(String value) async => _storage.setItem(_key, value);
}
