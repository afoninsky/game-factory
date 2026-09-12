import 'garden_feedback_native.dart'
    if (dart.library.js_interop) 'garden_feedback_web.dart';

enum GardenSoundCue { start, gather, danger, success, loss }

void playGardenSound(GardenSoundCue cue) => playPlatformGardenSound(cue.name);
