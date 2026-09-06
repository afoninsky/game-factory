import 'package:flutter/services.dart';

import '../session.dart';

class DeviceSaveStore implements SaveStore {
  const DeviceSaveStore({this.training = false});
  final bool training;
  MethodChannel get _channel => MethodChannel(
    training ? 'arcane_frontier/training-save-v2' : 'arcane_frontier/save',
  );
  @override
  Future<String?> read() => _channel.invokeMethod<String>('read');
  @override
  Future<void> write(String value) =>
      _channel.invokeMethod<void>('write', value);
}
