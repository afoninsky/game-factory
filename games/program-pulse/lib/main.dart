import 'package:flutter/material.dart';

import 'game/one_flip_ahead_session.dart';
import 'ui/one_flip_ahead_screen.dart';
import 'ui/one_flip_ahead_theme.dart';

void main() {
  runApp(const OneFlipAheadApp());
}

class OneFlipAheadApp extends StatelessWidget {
  const OneFlipAheadApp({
    super.key,
    this.session,
    this.playbackInterval = const Duration(milliseconds: 620),
  });

  final OneFlipAheadSession? session;
  final Duration playbackInterval;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'One Flip Ahead',
      theme: buildOneFlipAheadTheme(),
      home: OneFlipAheadScreen(
        session: session,
        playbackInterval: playbackInterval,
      ),
    );
  }
}
