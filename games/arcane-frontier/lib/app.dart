import 'package:flutter/material.dart';

import 'platform/device_presentation.dart';
import 'platform/presentation.dart';
import 'platform/save_store.dart';
import 'session.dart';
import 'ui/atlas_theme.dart';
import 'ui/lab_screen.dart';
import 'ui/main_menu.dart';

class ArcaneFrontierApp extends StatelessWidget {
  const ArcaneFrontierApp({super.key, this.store, this.platform});
  final SaveStore? store;
  final PresentationPlatform? platform;

  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    title: 'Arcane Frontier · Field Atlas',
    theme: atlasTheme(),
    home: Builder(
      builder: (context) => MainMenu(
        onTest: () => Navigator.of(context).push<void>(
          MaterialPageRoute(
            builder: (_) => LaboratoryScreen(
              training: true,
              store: store ?? const DeviceSaveStore(training: true),
              platform:
                  platform ??
                  (store == null ? DevicePresentation() : SilentPlatform()),
            ),
          ),
        ),
      ),
    ),
  );
}
