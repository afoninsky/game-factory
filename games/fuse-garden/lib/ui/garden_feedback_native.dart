import 'dart:async';

import 'package:flutter/services.dart';

const MethodChannel _channel = MethodChannel(
  'com.polarthread.fuse_garden/feedback',
);

void playPlatformGardenSound(String cue) {
  unawaited(
    _channel
        .invokeMethod<void>('play', cue)
        .onError<MissingPluginException>((_, _) => null)
        .onError<PlatformException>((_, _) => null),
  );
}
