import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../input/semantic_input.dart';

abstract interface class PresentationPlatform {
  Future<String?> readPreferences();
  Future<void> writePreferences(String value);
  PadSnapshot? readPad();
  Future<bool> enableSound();
  void sound(String cue, double gain);
  void dispose();
}

class SilentPlatform implements PresentationPlatform {
  @override
  Future<String?> readPreferences() async => null;
  @override
  Future<void> writePreferences(String value) async {}
  @override
  PadSnapshot? readPad() => null;
  @override
  Future<bool> enableSound() async => false;
  @override
  void sound(String cue, double gain) {}
  @override
  void dispose() {}
}

class AtlasPreferences extends ChangeNotifier {
  AtlasPreferences(this.platform);
  final PresentationPlatform platform;
  bool _disposed = false;

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  double volume = .55;
  bool muted = false,
      reducedMotion = false,
      confirmMovement = false,
      leftHanded = false,
      onboardingSeen = false,
      soundReady = false;
  String glyphs = 'Auto';
  String? notice;

  Future<void> load() async {
    try {
      final raw = await platform.readPreferences();
      if (raw == null) return;
      final j = jsonDecode(raw) as Map<String, dynamic>;
      if (j['version'] != 1) throw const FormatException();
      volume = ((j['volume'] as num?)?.toDouble() ?? .55).clamp(0, 1);
      muted = j['muted'] as bool? ?? false;
      reducedMotion = j['reducedMotion'] as bool? ?? false;
      confirmMovement = j['confirmMovement'] as bool? ?? false;
      leftHanded = j['leftHanded'] as bool? ?? false;
      onboardingSeen =
          j['onboardingRevision'] == 3 && j['onboardingSeen'] == true;
      final savedGlyphs = j['glyphs'];
      if (['Auto', 'Xbox', 'PlayStation', 'Positions'].contains(savedGlyphs)) {
        glyphs = savedGlyphs as String;
      }
    } catch (_) {
      notice = 'Settings could not be restored. Your study is unaffected.';
    }
    _notify();
  }

  Future<void> save() async {
    _notify();
    try {
      await platform.writePreferences(
        jsonEncode({
          'version': 1,
          'volume': volume,
          'muted': muted,
          'reducedMotion': reducedMotion,
          'confirmMovement': confirmMovement,
          'leftHanded': leftHanded,
          'onboardingSeen': onboardingSeen,
          'onboardingRevision': 3,
          'glyphs': glyphs,
        }),
      );
      notice = null;
    } catch (_) {
      notice = 'These settings apply for this visit; storage is unavailable.';
    }
    _notify();
  }

  Future<void> activateSound() async {
    try {
      soundReady = await platform.enableSound();
    } catch (_) {
      soundReady = false;
    }
    _notify();
  }

  void cue(String name) {
    if (!muted && soundReady && volume > 0) {
      try {
        platform.sound(name, volume * (name == 'ui' ? .55 : .8));
      } catch (_) {
        soundReady = false;
      }
    }
  }
}
