import 'package:flutter/services.dart';

import 'game_services_native.dart'
    if (dart.library.js_interop) 'game_services_web.dart'
    as backend;

abstract class GameServices {
  Future<String?> load();
  Future<bool> save(String data);
  Future<void> sound(String cue);
  Future<void> music(bool enabled, {double intensity = 0});
  Future<void> haptic();
  Future<void> suspend();
  Future<void> dispose();
}

GameServices createGameServices() => backend.createGameServices();

final class MemoryGameServices implements GameServices {
  String? _data;

  @override
  Future<String?> load() async => _data;

  @override
  Future<bool> save(String data) async {
    _data = data;
    return true;
  }

  @override
  Future<void> sound(String cue) async {}

  @override
  Future<void> music(bool enabled, {double intensity = 0}) async {
    // Memory services intentionally do not produce audio.
  }

  @override
  Future<void> haptic() => HapticFeedback.selectionClick();

  @override
  Future<void> suspend() async {
    // Memory services have no active media to suspend.
  }

  @override
  Future<void> dispose() async {
    // Memory services have no resources to release.
  }
}
