import 'package:flame/game.dart';
import 'package:flutter/material.dart';

void main() {
  runApp(const FuseGardenApp());
}

class FuseGardenApp extends StatelessWidget {
  const FuseGardenApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Fuse Garden',
      home: const FuseGardenPrototype(),
    );
  }
}

class FuseGardenPrototype extends StatefulWidget {
  const FuseGardenPrototype({super.key});

  @override
  State<FuseGardenPrototype> createState() => _FuseGardenPrototypeState();
}

class _FuseGardenPrototypeState extends State<FuseGardenPrototype> {
  final FuseGardenPrototypeGame game = FuseGardenPrototypeGame();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Semantics(
        label: 'Fuse Garden game ready',
        container: true,
        child: Stack(
          fit: StackFit.expand,
          children: <Widget>[
            GameWidget<FuseGardenPrototypeGame>(game: game),
            const Center(child: Text('Prototype ready')),
          ],
        ),
      ),
    );
  }
}

class FuseGardenPrototypeGame extends FlameGame {}
