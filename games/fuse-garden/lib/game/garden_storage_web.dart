// ignore_for_file: avoid_web_libraries_in_flutter, deprecated_member_use

import 'dart:html' as html;

import 'garden_storage_stub.dart';
export 'garden_storage_stub.dart' show GardenStorage;

GardenStorage createGardenStorage() => const WebGardenStorage();

final class WebGardenStorage implements GardenStorage {
  const WebGardenStorage();

  static const String _key = 'fuse-garden-session-v1';

  @override
  Future<String?> read() async => html.window.localStorage[_key];

  @override
  Future<void> write(String value) async {
    html.window.localStorage[_key] = value;
  }

  @override
  Future<void> clear() async {
    html.window.localStorage.remove(_key);
  }
}
