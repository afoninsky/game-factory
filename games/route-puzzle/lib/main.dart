import 'package:flutter/material.dart';

import 'game/route_forge_session.dart';
import 'platform/privacy_policy_launcher.dart';
import 'ui/route_forge_screen.dart';
import 'ui/route_forge_theme.dart';

void main() {
  runApp(const RouteForgeApp());
}

class RouteForgeApp extends StatelessWidget {
  const RouteForgeApp({
    super.key,
    this.seedSource,
    this.feedback,
    this.initialSession,
    this.privacyPolicyLauncher,
  });

  final ForgeSeedSource? seedSource;
  final ForgeFeedback? feedback;
  final String? initialSession;
  final PrivacyPolicyLauncher? privacyPolicyLauncher;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      restorationScopeId: 'route-forge',
      debugShowCheckedModeBanner: false,
      title: 'Route Forge',
      theme: buildForgeTheme(),
      home: RouteForgeScreen(
        seedSource: seedSource ?? SystemForgeSeedSource(),
        feedback: feedback ?? SystemForgeFeedback(),
        initialSession: initialSession,
        privacyPolicyLauncher:
            privacyPolicyLauncher ?? const SystemPrivacyPolicyLauncher(),
      ),
    );
  }
}
