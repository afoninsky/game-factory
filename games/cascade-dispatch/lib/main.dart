import 'package:flutter/material.dart';

import 'ui/dispatch_screen.dart';
import 'ui/dispatch_theme.dart';
import 'game/dispatch_session.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const CascadeDispatchApp());
}

class CascadeDispatchApp extends StatelessWidget {
  const CascadeDispatchApp({super.key, this.session});
  final DispatchSession? session;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Cascade Dispatch',
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: DispatchTheme.paper,
        colorScheme: ColorScheme.fromSeed(
          seedColor: DispatchTheme.ink,
          primary: DispatchTheme.ink,
          surface: DispatchTheme.paper,
        ),
        textTheme: ThemeData.light().textTheme.apply(
          bodyColor: DispatchTheme.ink,
          displayColor: DispatchTheme.ink,
        ),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            minimumSize: const Size(48, 52),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
            minimumSize: const Size(48, 52),
            side: const BorderSide(color: DispatchTheme.line),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
        ),
      ),
      home: DispatchScreen(session: session),
    );
  }
}
