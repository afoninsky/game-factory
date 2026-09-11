import 'package:flutter/services.dart';

import 'garden_storage_stub.dart';
export 'garden_storage_stub.dart' show GardenStorage;

GardenStorage createGardenStorage() => const NativeGardenStorage();

final class NativeGardenStorage implements GardenStorage {
  const NativeGardenStorage();

  static const MethodChannel _channel = MethodChannel(
    'com.polarthread.fuse_garden/storage',
  );

  @override
  Future<String?> read() => _channel.invokeMethod<String>('read');

  @override
  Future<void> write(String value) =>
      _channel.invokeMethod<void>('write', value);

  @override
  Future<void> clear() => _channel.invokeMethod<void>('clear');
}
