import 'package:cascade_dispatch/platform/dispatch_platform.dart';

class MemoryPlatform extends DispatchPlatform {
  String? value;
  bool failRead = false;
  bool failWrite = false;
  final List<String> events = [];
  final List<({bool sound, bool music, bool active})> configurations = [];
  @override
  Future<void> configureAudio({
    required bool sound,
    required bool music,
    required bool active,
  }) async {
    configurations.add((sound: sound, music: music, active: active));
  }

  @override
  Future<String?> read() async {
    if (failRead) {
      throw StateError('Unavailable storage');
    }
    return value;
  }

  @override
  Future<void> write(String value) async {
    if (failWrite) {
      throw StateError('Storage full');
    }
    this.value = value;
  }

  @override
  Future<void> feedback(
    String event, {
    required bool sound,
    required bool haptics,
  }) async {
    events.add(event);
  }
}
