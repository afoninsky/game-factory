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
        fontFamily: 'Nunito',
        scaffoldBackgroundColor: DispatchTheme.paper,
        colorScheme: ColorScheme.fromSeed(
          seedColor: DispatchTheme.ink,
          primary: DispatchTheme.ink,
          surface: DispatchTheme.paper,
        ),
        textTheme: ThemeData.light().textTheme.apply(
          fontFamily: 'Nunito',
          bodyColor: DispatchTheme.ink,
          displayColor: DispatchTheme.ink,
        ),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            backgroundColor: DispatchTheme.accent,
            foregroundColor: DispatchTheme.paper,
            elevation: 0,
            minimumSize: const Size(48, 54),
            textStyle: const TextStyle(
              fontFamily: 'Nunito',
              fontSize: 17,
              fontWeight: FontWeight.w900,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
              side: const BorderSide(color: DispatchTheme.ink, width: 2),
            ),
          ),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
            minimumSize: const Size(48, 54),
            textStyle: const TextStyle(
              fontFamily: 'Nunito',
              fontSize: 17,
              fontWeight: FontWeight.w900,
            ),
            side: const BorderSide(color: DispatchTheme.line),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
            ),
          ),
        ),
      ),
      home: DispatchScreen(session: session),
    );
  }
}
