import 'package:flame/game.dart';
import 'package:flutter/material.dart';

void main() {
  runApp(const ProgramPulseApp());
}

class ProgramPulseApp extends StatelessWidget {
  const ProgramPulseApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Program Pulse',
      home: const ProgramPulsePrototype(),
    );
  }
}

class ProgramPulsePrototype extends StatefulWidget {
  const ProgramPulsePrototype({super.key});

  @override
  State<ProgramPulsePrototype> createState() => _ProgramPulsePrototypeState();
}

class _ProgramPulsePrototypeState extends State<ProgramPulsePrototype> {
  final ProgramPulsePrototypeGame game = ProgramPulsePrototypeGame();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Semantics(
        label: 'Program Pulse game ready',
        container: true,
        child: Stack(
          fit: StackFit.expand,
          children: <Widget>[
            GameWidget<ProgramPulsePrototypeGame>(game: game),
            const Center(child: Text('Prototype ready')),
          ],
        ),
      ),
    );
  }
}

class ProgramPulsePrototypeGame extends FlameGame {}
