import 'dart:async';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'game_services.dart';

const _saveKey = 'knellburrow.save.v1';
const _audioRoot = 'assets/android/app/src/main/res/raw';
const _cues = <String, String>{
  'step': 'knell_step.wav',
  'strike': 'knell_strike.wav',
  'pulse': 'knell_pulse.wav',
  'hurt': 'knell_hurt.wav',
  'heal': 'knell_heal.wav',
  'pickup': 'knell_pickup.wav',
  'seal': 'knell_seal.wav',
  'upgrade': 'knell_upgrade.wav',
  'win': 'knell_win.wav',
  'loss': 'knell_loss.wav',
  'ui': 'knell_ui.wav',
  'music_base': 'knell_music_base.wav',
  'music_danger': 'knell_music_danger.wav',
};

@JS('window.localStorage')
external JSObject get _storageObject;
@JS('Audio')
external JSFunction get _audioConstructor;

extension type _Storage._(JSObject _) implements JSObject {
  external String? getItem(String key);
  external void setItem(String key, String value);
}

extension type _Audio._(JSObject _) implements JSObject {
  external bool get loop;
  external set loop(bool value);
  external set playbackRate(num value);
  external void pause();
  external set currentTime(num value);
  external set volume(num value);
  external JSPromise<JSAny?> play();
}

GameServices createGameServices() => _WebGameServices();

final class _WebGameServices implements GameServices {
  final _audio = _WebAudio();

  @override
  Future<String?> load() async {
    try {
      return _Storage._(_storageObject).getItem(_saveKey);
    } on Object {
      return null;
    }
  }

  @override
  Future<bool> save(String data) async {
    try {
      _Storage._(_storageObject).setItem(_saveKey, data);
      return true;
    } on Object {
      return false;
    }
  }

  @override
  Future<void> sound(String cue) async => _audio.sound(cue);
  @override
  Future<void> music(bool enabled, {double intensity = 0}) =>
      _audio.music(enabled, intensity);
  @override
  Future<void> haptic() async {}
  @override
  Future<void> suspend() => _audio.suspend();
  @override
  Future<void> dispose() => _audio.dispose();
}

final class _WebAudio {
  _Audio? _base;
  _Audio? _danger;
  final _effects = <_Audio>[];
  static const _maxEffects = 6;
  bool _requested = false;
  bool _suspended = false;
  bool _ducked = false;
  double _intensity = 0;
  int _variation = 0;
  Timer? _duckTimer;

  Future<void> music(bool enabled, double intensity) async {
    _requested = enabled;
    _intensity = intensity.clamp(0, 1);
    _suspended = false;
    if (!enabled) {
      await _stopMusic();
      return;
    }
    _base ??= _create('music_base', loop: true);
    _danger ??= _create('music_danger', loop: true);
    _mix();
    _play(_base!);
    _play(_danger!);
  }

  Future<void> suspend() async {
    _suspended = true;
    _duckTimer?.cancel();
    _duckTimer = null;
    _ducked = false;
    _base?.pause();
    _danger?.pause();
    for (final effect in _effects) {
      effect.pause();
    }
  }

  Future<void> dispose() async {
    _requested = false;
    _duckTimer?.cancel();
    _duckTimer = null;
    for (final track in [_base, _danger]) {
      track?.pause();
      if (track != null) track.currentTime = 0;
    }
    for (final effect in _effects) {
      effect.pause();
    }
    _effects.clear();
    _base = null;
    _danger = null;
  }

  Future<void> sound(String cue) async {
    if (_suspended) return;
    if (_requested && !_suspended) await music(true, _intensity);
    final file = _cues[cue];
    if (file == null || cue.startsWith('music_')) return;
    if (_effects.length >= _maxEffects) {
      _effects.removeAt(0).pause();
    }
    final effect = _create(cue);
    effect.playbackRate = _playbackRate(cue);
    _effects.add(effect);
    _play(effect);
    if (cue == 'hurt' || cue == 'pulse') {
      _mix(ducked: true);
      _duckTimer?.cancel();
      _duckTimer = Timer(const Duration(milliseconds: 300), () {
        _ducked = false;
        _mix();
      });
    }
  }

  Future<void> _stopMusic() async {
    for (final track in [_base, _danger]) {
      track?.pause();
      if (track != null) track.currentTime = 0;
    }
    _base = null;
    _danger = null;
  }

  _Audio _create(String cue, {bool loop = false}) {
    final source = Uri.base.resolve('$_audioRoot/${_cues[cue]}').toString();
    final audio = _Audio._(
      _audioConstructor.callAsConstructor<JSObject>(source.toJS),
    );
    audio.loop = loop;
    return audio;
  }

  void _mix({bool? ducked}) {
    if (ducked != null) _ducked = ducked;
    final factor = _ducked ? .35 : 1.0;
    _base?.volume = .18 * factor;
    _danger?.volume = (.10 * _intensity) * factor;
  }

  double _playbackRate(String cue) {
    const rates = <double>[.97, 1, 1.03];
    final offset = cue.codeUnitAt(0) + _variation++;
    return rates[offset % rates.length];
  }

  void _play(_Audio audio) {
    unawaited(audio.play().toDart.then<void>((_) {}, onError: (_) {}));
  }
}
