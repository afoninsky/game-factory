import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:cascade_dispatch/game/dispatch_session.dart';
import 'package:cascade_dispatch/game/dispatch_rules.dart';

import '../fake_platform.dart';

void main() {
  test('audio, onboarding and lifecycle survive a cold restore', () async {
    final platform = MemoryPlatform();
    final s = DispatchSession(platform: platform);
    await s.load();
    expect(platform.configurations.last.active, isFalse);
    s.startPlaying();
    expect(platform.configurations.last.active, isTrue);
    for (final id in [0, 1, 4]) {
      s.remove(id);
    }
    s.setSound(false);
    s.setMusic(false);
    s.setHaptics(false);
    s.setActive(false);
    expect(platform.configurations.last, (
      sound: false,
      music: false,
      active: false,
    ));
    await s.persist();
    s.dispose();
    final restored = DispatchSession(platform: platform);
    await restored.load();
    expect(restored.welcomed, isTrue);
    expect(restored.onboardingDone, isTrue);
    expect(restored.music, isFalse);
    expect(restored.actions, [0, 1, 4]);
    expect(restored.tutorialParcel, isNull);
    restored.dispose();
  });
  test('older prototype saves resume without replaying the welcome', () async {
    final platform = MemoryPlatform();
    final s = DispatchSession(platform: platform);
    await s.load();
    s.remove(0);
    s.remove(1);
    final old = jsonDecode(s.encode()) as Map<String, dynamic>;
    old.remove('music');
    old.remove('welcomed');
    old.remove('onboardingDone');
    platform.value = jsonEncode(old);
    s.dispose();
    final restored = DispatchSession(platform: platform);
    await restored.load();
    expect(restored.actions, [0, 1]);
    expect(restored.state.tray, [1]);
    expect(restored.welcomed, isTrue);
    expect(restored.onboardingDone, isTrue);
    expect(restored.music, isTrue);
    restored.dispose();
  });
  test('legacy empty first-shift save is still a returning player', () async {
    final platform = MemoryPlatform()
      ..value = jsonEncode({
        'version': 1,
        'generator': DispatchGenerator.version,
        'shift': 0,
        'completed': 1,
        'undos': 0,
        'actions': <int>[],
        'sound': false,
        'haptics': false,
      });
    final s = DispatchSession(platform: platform);
    await s.load();
    expect(s.storageNotice, isNull);
    expect(s.welcomed, isTrue);
    expect(s.onboardingDone, isTrue);
    expect(s.completed, 1);
    s.dispose();
  });
  test(
    'hold, cascade, undo and restart restore complete causal state',
    () async {
      final s = DispatchSession(platform: MemoryPlatform());
      await s.load();
      s.remove(0);
      s.remove(1);
      expect(s.state.tray, [1]);
      expect(s.state.delivered, 1);
      s.remove(4);
      expect(s.state.delivered, 3);
      expect(s.state.tray, isEmpty);
      s.undo();
      expect(s.state.tray, [1]);
      expect(s.state.delivered, 1);
      expect(s.state.removed & (1 << 4), 0);
      s.restart();
      expect(s.actions, isEmpty);
      expect(s.state.removed, 0);
      expect(s.state.delivered, 0);
      expect(s.undos, 0);
      s.dispose();
    },
  );
  test(
    'jam recovery remains available and repeated input does not alter state',
    () async {
      final s = DispatchSession(platform: MemoryPlatform());
      await s.load();
      s.remove(1);
      s.remove(2);
      s.remove(7);
      expect(s.status, DispatchStatus.jammed);
      final before = s.encode();
      s.remove(0);
      expect(s.encode(), before);
      s.undo();
      expect(s.status, DispatchStatus.playing);
      s.remove(0);
      expect(s.state.delivered, 1);
      s.dispose();
    },
  );
  test(
    'cold load reconstructs board, tray, undo history and preferences',
    () async {
      final platform = MemoryPlatform();
      final s = DispatchSession(platform: platform);
      await s.load();
      s.remove(0);
      s.remove(1);
      s.setSound(false);
      s.setHaptics(false);
      await s.persist();
      final encoded = s.encode();
      s.dispose();
      final restored = DispatchSession(platform: platform);
      await restored.load();
      expect(restored.encode(), encoded);
      expect(restored.canUndo, isTrue);
      restored.undo();
      expect(restored.state.tray, isEmpty);
      expect(restored.state.delivered, 1);
      expect(restored.sound, isFalse);
      restored.dispose();
    },
  );
  test(
    'clear, undo, clear, restart and cold load cannot farm completed shifts',
    () async {
      final platform = MemoryPlatform();
      final s = DispatchSession(platform: platform);
      await s.load();
      final path = solve(s.puzzle)!;
      for (final id in path) {
        s.remove(id);
      }
      expect(s.completed, 1);
      s.undo();
      s.remove(path.last);
      expect(s.completed, 1);
      s.restart();
      for (final id in path) {
        s.remove(id);
      }
      expect(s.completed, 1);
      await s.persist();
      s.dispose();
      final restored = DispatchSession(platform: platform);
      await restored.load();
      expect(restored.status, DispatchStatus.cleared);
      expect(restored.completed, 1);
      restored.next();
      expect(restored.shift, 1);
      expect(restored.completed, 1);
      expect(restored.status, DispatchStatus.playing);
      expect(restored.canUndo, isFalse);
      restored.dispose();
    },
  );
  test(
    'background blocks actions, resumes same state, and queues durable writes',
    () async {
      final platform = MemoryPlatform();
      final s = DispatchSession(platform: platform);
      await s.load();
      s.remove(0);
      s.setActive(false);
      final before = s.encode();
      s.remove(1);
      s.undo();
      s.restart();
      expect(s.encode(), before);
      s.setActive(true);
      s.remove(1);
      await s.persist();
      expect(platform.value, s.encode());
      expect(s.state.tray, [1]);
      s.dispose();
    },
  );
  test(
    'corrupt saves and unavailable storage retain a playable fallback',
    () async {
      for (final value in [
        'not json',
        '{"version":99}',
        '{"version":1,"shift":-1}',
      ]) {
        final platform = MemoryPlatform()..value = value;
        final s = DispatchSession(platform: platform);
        await s.load();
        expect(s.ready, isTrue);
        expect(s.storageNotice, isNotNull);
        s.remove(0);
        expect(s.state.delivered, 1);
        s.dispose();
      }
      final platform = MemoryPlatform()
        ..failRead = true
        ..failWrite = true;
      final s = DispatchSession(platform: platform);
      await s.load();
      s.remove(0);
      await s.persist();
      expect(s.state.delivered, 1);
      expect(s.storageNotice, isNotNull);
      platform.failWrite = false;
      await s.persist();
      expect(s.storageNotice, isNull);
      s.dispose();
    },
  );
}
