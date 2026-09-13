import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'game/one_flip_ahead_session.dart';
import 'platform/one_flip_ahead_platform.dart';
import 'ui/one_flip_ahead_screen.dart';
import 'ui/one_flip_ahead_theme.dart';

void main() => startOneFlipAhead();

@visibleForTesting
void startOneFlipAhead({
  VoidCallback? mountApp,
  Future<void> Function()? configureSystemUi,
}) {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      systemNavigationBarColor: Colors.transparent,
      systemNavigationBarContrastEnforced: false,
      statusBarIconBrightness: Brightness.dark,
      systemNavigationBarIconBrightness: Brightness.dark,
    ),
  );
  (mountApp ?? () => runApp(const OneFlipAheadApp()))();
  unawaited(
    _configureSystemUi(
      configureSystemUi ??
          () => SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge),
    ),
  );
}

Future<void> _configureSystemUi(Future<void> Function() configure) async {
  try {
    await configure();
  } on MissingPluginException {
    // System chrome is optional; the first game surface must still render.
  } on PlatformException {
    // OEM system-UI failures must not leave the application on its splash.
  }
}

class OneFlipAheadApp extends StatelessWidget {
  const OneFlipAheadApp({
    super.key,
    this.session,
    this.cycleInterval,
    this.platform = const SystemOneFlipAheadPlatform(),
  });

  final OneFlipAheadSession? session;
  final Duration? cycleInterval;
  final OneFlipAheadPlatform platform;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'One Flip Ahead',
      theme: buildOneFlipAheadTheme(),
      home: OneFlipAheadScreen(
        session: session,
        cycleInterval: cycleInterval,
        platform: platform,
      ),
    );
  }
}
