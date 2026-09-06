import 'package:flame/game.dart';
import 'package:flutter/material.dart';

void main() {
  runApp(const CascadeDispatchApp());
}

class CascadeDispatchApp extends StatelessWidget {
  const CascadeDispatchApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Cascade Dispatch',
      home: const CascadeDispatchPrototype(),
    );
  }
}

class CascadeDispatchPrototype extends StatefulWidget {
  const CascadeDispatchPrototype({super.key});

  @override
  State<CascadeDispatchPrototype> createState() =>
      _CascadeDispatchPrototypeState();
}

class _CascadeDispatchPrototypeState extends State<CascadeDispatchPrototype> {
  final CascadeDispatchPrototypeGame game = CascadeDispatchPrototypeGame();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Semantics(
        label: 'Cascade Dispatch game ready',
        container: true,
        child: Stack(
          fit: StackFit.expand,
          children: <Widget>[
            GameWidget<CascadeDispatchPrototypeGame>(game: game),
            const Center(child: Text('Prototype ready')),
          ],
        ),
      ),
    );
  }
}

class CascadeDispatchPrototypeGame extends FlameGame {}
