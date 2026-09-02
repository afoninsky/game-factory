import 'package:flame/game.dart';
import 'package:flutter/material.dart';

void main() {
  runApp(const OneFlipAheadApp());
}

class OneFlipAheadApp extends StatelessWidget {
  const OneFlipAheadApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'One Flip Ahead',
      home: const OneFlipAheadPrototype(),
    );
  }
}

class OneFlipAheadPrototype extends StatefulWidget {
  const OneFlipAheadPrototype({super.key});

  @override
  State<OneFlipAheadPrototype> createState() => _OneFlipAheadPrototypeState();
}

class _OneFlipAheadPrototypeState extends State<OneFlipAheadPrototype> {
  final OneFlipAheadPrototypeGame game = OneFlipAheadPrototypeGame();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Semantics(
        label: 'One Flip Ahead game ready',
        container: true,
        child: Stack(
          fit: StackFit.expand,
          children: <Widget>[
            GameWidget<OneFlipAheadPrototypeGame>(game: game),
            const Center(child: Text('Prototype ready')),
          ],
        ),
      ),
    );
  }
}

class OneFlipAheadPrototypeGame extends FlameGame {}
