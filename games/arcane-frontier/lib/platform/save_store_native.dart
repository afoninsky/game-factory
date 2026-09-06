import 'package:flutter/services.dart';

import '../session.dart';

class DeviceSaveStore implements SaveStore {
  const DeviceSaveStore();
  static const _channel = MethodChannel('arcane_frontier/save');
  @override
  Future<String?> read() => _channel.invokeMethod<String>('read');
  @override
  Future<void> write(String value) =>
      _channel.invokeMethod<void>('write', value);
}
