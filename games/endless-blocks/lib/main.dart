import 'package:flutter/material.dart';

import 'game/signal_loom_session.dart';
import 'ui/loom_theme.dart';
import 'ui/signal_loom_screen.dart';

void main() {
  runApp(const EndlessBlocksApp());
}

class EndlessBlocksApp extends StatelessWidget {
  const EndlessBlocksApp({
    super.key,
    this.seedSource,
    this.feedback,
    this.initialSession,
  });

  final RunSeedSource? seedSource;
  final LoomFeedback? feedback;
  final String? initialSession;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      restorationScopeId: 'endless-blocks',
      debugShowCheckedModeBanner: false,
      title: 'Signal Loom',
      theme: buildLoomTheme(),
      home: SignalLoomScreen(
        seedSource: seedSource ?? SystemRunSeedSource(),
        feedback: feedback ?? SystemLoomFeedback(),
        initialSession: initialSession,
      ),
    );
  }
}
