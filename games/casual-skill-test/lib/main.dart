import 'package:flame/game.dart';
import 'package:flutter/material.dart';

void main() {
  runApp(const CasualSkillTestApp());
}

class CasualSkillTestApp extends StatelessWidget {
  const CasualSkillTestApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Shardsway',
      home: const CasualSkillTestPrototype(),
    );
  }
}

class CasualSkillTestPrototype extends StatefulWidget {
  const CasualSkillTestPrototype({super.key});

  @override
  State<CasualSkillTestPrototype> createState() =>
      _CasualSkillTestPrototypeState();
}

class _CasualSkillTestPrototypeState extends State<CasualSkillTestPrototype> {
  final CasualSkillTestPrototypeGame game = CasualSkillTestPrototypeGame();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Semantics(
        label: 'Shardsway game ready',
        container: true,
        child: Stack(
          fit: StackFit.expand,
          children: <Widget>[
            GameWidget<CasualSkillTestPrototypeGame>(game: game),
            const Center(child: Text('Prototype ready')),
          ],
        ),
      ),
    );
  }
}

class CasualSkillTestPrototypeGame extends FlameGame {}
