import 'dart:async';
import 'dart:convert';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';

const _preferencesKey = 'one_flip_ahead.preferences.v1';
const _scoreKeyPrefix = 'one_flip_ahead.topScores';
const _audioRoot = 'assets/android/app/src/main/res/raw';
const _audioFiles = <String, String>{
  'music_base': 'kitchen_music_base.wav',
  'music_percussion': 'kitchen_music_percussion.wav',
  'ui': 'kitchen_ui.wav',
  'prep': 'kitchen_prep.wav',
  'rotate': 'kitchen_rotate.wav',
  'bell': 'kitchen_bell.wav',
  'move': 'kitchen_move.wav',
  'delivery': 'kitchen_delivery.wav',
  'failure': 'kitchen_failure.wav',
  'success': 'kitchen_success.wav',
};

@JS('Audio')
external JSFunction get _audioConstructor;

@JS('window.localStorage')
external JSObject get _localStorageObject;

@JS('navigator.vibrate')
external void _vibrate(int duration);

extension type _Audio._(JSObject _) implements JSObject {
  external bool get loop;
  external set loop(bool value);
  external bool get paused;
  external num get currentTime;
  external set currentTime(num value);
  external num get playbackRate;
  external set playbackRate(num value);
  external String get preload;
  external set preload(String value);
  external num get volume;
  external set volume(num value);
  external void pause();
  external JSPromise<JSAny?> play();
}

extension type _Storage._(JSObject _) implements JSObject {
  external String? getItem(String key);
  external void setItem(String key, String value);
}

_Storage get _storage => _Storage._(_localStorageObject);

Future<Map<Object?, Object?>?> loadPreferences() async {
  try {
    final encoded = _storage.getItem(_preferencesKey);
    if (encoded == null) return null;
    final decoded = jsonDecode(encoded);
    if (decoded is! Map<String, dynamic>) return null;
    return Map<Object?, Object?>.from(decoded);
  } on Object {
    return null;
  }
}

Future<void> savePreferences(Map<String, Object> preferences) async {
  try {
    _storage.setItem(_preferencesKey, jsonEncode(preferences));
  } on Object {
    // Storage can be unavailable in a restricted or private browser context.
  }
}

Future<List<int>?> recordScore({
  required int score,
  required String mode,
  required String difficulty,
}) async {
  final key = '$_scoreKeyPrefix.$mode.$difficulty';
  try {
    final stored = _storage.getItem(key);
    final scores = <int>[
      if (stored != null)
        ...stored
            .split(',')
            .map(int.tryParse)
            .whereType<int>()
            .where((value) => value >= 0),
      score,
    ]..sort((left, right) => right.compareTo(left));
    final topScores = List<int>.unmodifiable(scores.take(5));
    _storage.setItem(key, topScores.join(','));
    return topScores;
  } on Object {
    return <int>[score];
  }
}

Future<void> startMusic({required bool enabled, required double intensity}) {
  return _WebAudio.instance.startMusic(enabled: enabled, intensity: intensity);
}

Future<void> setMusic({required bool enabled, required double intensity}) {
  return _WebAudio.instance.setMusic(enabled: enabled, intensity: intensity);
}

Future<void> pauseMusic() => _WebAudio.instance.pauseMusic();

Future<void> resumeMusic() => _WebAudio.instance.resumeMusic();

Future<void> stopMusic() => _WebAudio.instance.stopMusic();

void play(
  String event, {
  required bool soundEnabled,
  required bool hapticsEnabled,
  required int variation,
}) {
  _WebAudio.instance.play(
    event,
    soundEnabled: soundEnabled,
    variation: variation,
  );
  if (hapticsEnabled) {
    try {
      _vibrate(event == 'success' || event == 'failure' ? 48 : 18);
    } on Object {
      // The Vibration API is optional and commonly absent on desktop browsers.
    }
  }
}

final class _WebAudio {
  _WebAudio._();

  static final _WebAudio instance = _WebAudio._();

  _Audio? _base;
  _Audio? _percussion;
  Timer? _duckTimer;
  bool _musicRequested = false;
  bool _musicPaused = false;
  double _intensity = 0;

  Future<void> startMusic({
    required bool enabled,
    required double intensity,
  }) async {
    await stopMusic();
    _musicRequested = enabled;
    _musicPaused = false;
    _intensity = intensity.clamp(0, 1);
    if (enabled) _resumeRequestedMusic();
  }

  Future<void> setMusic({
    required bool enabled,
    required double intensity,
  }) async {
    _intensity = intensity.clamp(0, 1);
    _musicRequested = enabled;
    _musicPaused = false;
    if (!enabled) {
      await stopMusic();
      return;
    }
    _resumeRequestedMusic();
  }

  Future<void> pauseMusic() async {
    _musicPaused = true;
    _base?.pause();
    _percussion?.pause();
  }

  Future<void> resumeMusic() async {
    _musicPaused = false;
    _resumeRequestedMusic();
  }

  Future<void> stopMusic() async {
    _duckTimer?.cancel();
    _duckTimer = null;
    _musicRequested = false;
    for (final track in <_Audio?>[_base, _percussion]) {
      track?.pause();
      if (track != null) track.currentTime = 0;
    }
    _base = null;
    _percussion = null;
  }

  void play(
    String event, {
    required bool soundEnabled,
    required int variation,
  }) {
    // A sound request is necessarily downstream of a player/game event. Retry
    // music here so a browser autoplay refusal at game startup recovers on the
    // next valid user gesture instead of permanently silencing the session.
    _resumeRequestedMusic();
    if (soundEnabled) {
      final file = _audioFiles[event];
      if (file != null && !event.startsWith('music_')) {
        final effect = _createAudio(file)
          ..volume = .56
          ..playbackRate = _playbackRate(event, variation);
        _playSafely(effect);
      }
    }
    if (event == 'delivery' || event == 'failure' || event == 'success') {
      _applyMusicMix(ducked: true);
      _duckTimer?.cancel();
      _duckTimer = Timer(const Duration(milliseconds: 360), _applyMusicMix);
    }
  }

  void _resumeRequestedMusic() {
    if (!_musicRequested || _musicPaused) return;
    _base ??= _createMusic('music_base');
    _percussion ??= _createMusic('music_percussion');
    _applyMusicMix();
    _playSafely(_base!);
    _playSafely(_percussion!);
  }

  _Audio _createMusic(String key) {
    final file = _audioFiles[key]!;
    return _createAudio(file)..loop = true;
  }

  _Audio _createAudio(String file) {
    final source = Uri.base.resolve('$_audioRoot/$file').toString();
    final audio = _Audio._(
      _audioConstructor.callAsConstructor<JSObject>(source.toJS),
    );
    audio.preload = 'auto';
    return audio;
  }

  void _applyMusicMix({bool ducked = false}) {
    final base = ducked ? .12 : .30;
    final percussion = (.05 + _intensity * .24) * (ducked ? .35 : 1.0);
    if (_base case final track?) track.volume = base;
    if (_percussion case final track?) track.volume = percussion;
  }

  double _playbackRate(String event, int variation) {
    final rates = event == 'prep'
        ? const <double>[.92, 1, 1.08, 1.15]
        : const <double>[.97, 1, 1.03];
    return rates[variation % rates.length];
  }

  void _playSafely(_Audio audio) {
    unawaited(audio.play().toDart.then<void>((_) {}, onError: (_) {}));
  }
}
