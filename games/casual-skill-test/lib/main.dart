import 'package:flutter/material.dart';

import 'platform/game_progress_store.dart';
import 'ui/shardsway_screen.dart';
import 'ui/shardsway_theme.dart';

void main() {
  runApp(const ShardswayApp());
}

class ShardswayApp extends StatelessWidget {
  const ShardswayApp({
    super.key,
    this.progressStore = const PlatformGameProgressStore(),
  });

  final GameProgressStore progressStore;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      restorationScopeId: 'shardsway',
      title: 'Shardsway',
      theme: buildShardswayTheme(),
      home: ShardswayScreen(progressStore: progressStore),
    );
  }
}
