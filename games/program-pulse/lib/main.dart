import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'game/one_flip_ahead_session.dart';
import 'platform/one_flip_ahead_platform.dart';
import 'ui/one_flip_ahead_screen.dart';
import 'ui/one_flip_ahead_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      systemNavigationBarColor: Colors.transparent,
      systemNavigationBarContrastEnforced: false,
      statusBarIconBrightness: Brightness.dark,
      systemNavigationBarIconBrightness: Brightness.dark,
    ),
  );
  runApp(const OneFlipAheadApp());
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
