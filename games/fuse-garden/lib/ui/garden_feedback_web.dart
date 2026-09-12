import 'dart:js_interop';

@JS('fuseGardenPlayCue')
external void _playCue(JSString cue);

void playPlatformGardenSound(String cue) => _playCue(cue.toJS);
