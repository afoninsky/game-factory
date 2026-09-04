import 'package:flutter/material.dart';

import 'ui/shardsway_screen.dart';
import 'ui/shardsway_theme.dart';

void main() {
  runApp(const ShardswayApp());
}

class ShardswayApp extends StatelessWidget {
  const ShardswayApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      restorationScopeId: 'shardsway',
      title: 'Shardsway',
      theme: buildShardswayTheme(),
      home: const ShardswayScreen(),
    );
  }
}
