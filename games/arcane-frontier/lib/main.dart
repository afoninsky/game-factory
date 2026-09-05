import 'package:flame/game.dart';
import 'package:flutter/material.dart';

void main() {
  runApp(const ArcaneFrontierApp());
}

class ArcaneFrontierApp extends StatelessWidget {
  const ArcaneFrontierApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Arcane Frontier',
      home: const ArcaneFrontierPrototype(),
    );
  }
}

class ArcaneFrontierPrototype extends StatefulWidget {
  const ArcaneFrontierPrototype({super.key});

  @override
  State<ArcaneFrontierPrototype> createState() =>
      _ArcaneFrontierPrototypeState();
}

class _ArcaneFrontierPrototypeState extends State<ArcaneFrontierPrototype> {
  final ArcaneFrontierPrototypeGame game = ArcaneFrontierPrototypeGame();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Semantics(
        label: 'Arcane Frontier game ready',
        container: true,
        child: Stack(
          fit: StackFit.expand,
          children: <Widget>[
            GameWidget<ArcaneFrontierPrototypeGame>(game: game),
            const Center(child: Text('Prototype ready')),
          ],
        ),
      ),
    );
  }
}

class ArcaneFrontierPrototypeGame extends FlameGame {}
