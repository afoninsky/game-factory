import 'package:flutter/material.dart';

import 'ui/garden_screen.dart';
import 'ui/garden_theme.dart';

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
      theme: GardenTheme.data(),
      home: const GardenScreen(),
    );
  }
}
