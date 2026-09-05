import 'dart:async';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';

const _audioRoot = 'assets/android/app/src/main/res/raw';
const _audioFiles = <String, String>{
  'rotate': 'route_rotate.wav',
  'placed': 'route_placed.wav',
  'solved': 'route_solved.wav',
  'rejected': 'route_rejected.wav',
  'undo': 'route_undo.wav',
};

@JS('Audio')
external JSFunction get _audioConstructor;

@JS('navigator.vibrate')
external void _vibrate(int duration);

extension type _Audio._(JSObject _) implements JSObject {
  external String get preload;
  external set preload(String value);
  external num get volume;
  external set volume(num value);
  external JSPromise<JSAny?> play();
}

void play(
  String event, {
  required bool soundEnabled,
  required bool hapticsEnabled,
}) {
  if (soundEnabled) {
    final file = _audioFiles[event];
    if (file != null) {
      final source = Uri.base.resolve('$_audioRoot/$file').toString();
      final audio =
          _Audio._(_audioConstructor.callAsConstructor<JSObject>(source.toJS))
            ..preload = 'auto'
            ..volume = 1;
      unawaited(audio.play().toDart.then<void>((_) {}, onError: (_) {}));
    }
  }
  if (hapticsEnabled) {
    try {
      _vibrate(event == 'solved' || event == 'rejected' ? 45 : 18);
    } on Object {
      // The Vibration API is optional and commonly absent on desktop browsers.
    }
  }
}
