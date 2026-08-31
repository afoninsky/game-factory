import 'package:flame/game.dart';
import 'package:flutter/material.dart';

import 'game/endless_blocks_game.dart';

void main() {
  runApp(const EndlessBlocksApp());
}

class EndlessBlocksApp extends StatelessWidget {
  const EndlessBlocksApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Endless Blocks Prototype',
      theme: ThemeData(
        brightness: Brightness.dark,
        colorSchemeSeed: const Color(0xFF7C8CFF),
      ),
      home: Scaffold(
        body: SafeArea(
          child: GameWidget<EndlessBlocksGame>.controlled(
            gameFactory: EndlessBlocksGame.new,
            initialActiveOverlays: const [
              EndlessBlocksGame.prototypeStatusOverlay,
            ],
            overlayBuilderMap: {
              EndlessBlocksGame.prototypeStatusOverlay: _buildPrototypeStatus,
            },
          ),
        ),
      ),
    );
  }
}

Widget _buildPrototypeStatus(BuildContext context, EndlessBlocksGame game) {
  return Center(
    child: Semantics(
      excludeSemantics: true,
      label: 'Endless Blocks prototype scaffold is ready',
      child: const Text(
        'Endless Blocks\nprototype scaffold',
        textAlign: TextAlign.center,
      ),
    ),
  );
}
