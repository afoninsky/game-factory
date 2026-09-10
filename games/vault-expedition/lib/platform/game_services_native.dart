import 'package:flutter/services.dart';

import 'game_services.dart';

const _channel = MethodChannel('games_factory/knellburrow');

GameServices createGameServices() => const _NativeGameServices();

final class _NativeGameServices implements GameServices {
  const _NativeGameServices();

  @override
  Future<String?> load() async {
    try {
      return await _channel.invokeMethod<String>('load');
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }

  @override
  Future<bool> save(String data) async {
    try {
      return await _channel.invokeMethod<bool>('save', data) ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  @override
  Future<void> sound(String cue) => _invoke('sound', cue);

  @override
  Future<void> music(bool enabled, {double intensity = 0}) => _invoke(
    'music',
    <String, Object>{'enabled': enabled, 'intensity': intensity.clamp(0, 1)},
  );

  @override
  Future<void> haptic() => HapticFeedback.selectionClick();

  @override
  Future<void> suspend() => _invoke('suspend');

  @override
  Future<void> dispose() => _invoke('dispose');

  Future<void> _invoke(String method, [Object? arguments]) async {
    try {
      await _channel.invokeMethod<void>(method, arguments);
    } on MissingPluginException {
      // Platform services are optional and never block the game loop.
    } on PlatformException {
      // Storage/audio failure is reported by the operation's return value.
    }
  }
}
