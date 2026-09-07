import 'package:flutter/material.dart';

import 'location_framework/conservatory_screen.dart';
import 'location_framework/grid_study_screen.dart';
import 'platform/campaign_save_store.dart';
import 'platform/device_presentation.dart';
import 'platform/presentation.dart';
import 'platform/save_store.dart';
import 'session.dart';
import 'ui/atlas_theme.dart';
import 'ui/campaign_screen.dart';
import 'ui/lab_screen.dart';
import 'ui/main_menu.dart';

class ArcaneFrontierApp extends StatelessWidget {
  const ArcaneFrontierApp({
    super.key,
    this.store,
    this.campaignStore,
    this.platform,
  });
  final SaveStore? store;
  final SaveStore? campaignStore;
  final PresentationPlatform? platform;

  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    title: 'Arcane Frontier · Field Atlas',
    theme: atlasTheme(),
    routes: {
      '/conservatory-study': (_) => const ConservatoryStudyScreen(),
      '/art-study': (_) => Theme(
        data: ThemeData(
          useMaterial3: true,
          visualDensity: VisualDensity.standard,
          materialTapTargetSize: MaterialTapTargetSize.padded,
          fontFamily: 'SourceSans3',
          colorScheme: ColorScheme.fromSeed(
            seedColor: const Color(0xff315640),
            surface: const Color(0xffedf0df),
          ),
          textTheme: const TextTheme(
            bodyMedium: TextStyle(fontSize: 16, color: Color(0xff2c4334)),
            labelLarge: TextStyle(fontSize: 16),
          ),
          filledButtonTheme: FilledButtonThemeData(
            style: FilledButton.styleFrom(minimumSize: const Size(48, 48)),
          ),
          iconButtonTheme: IconButtonThemeData(
            style: IconButton.styleFrom(minimumSize: const Size(48, 48)),
          ),
        ),
        child: const GridStudyScreen(),
      ),
    },
    home: Builder(
      builder: (context) => MainMenu(
        onBegin: () => _openCampaign(context, beginRequested: true),
        onContinue: () => _openCampaign(context, beginRequested: false),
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

  void _openCampaign(BuildContext context, {required bool beginRequested}) {
    Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => CampaignScreen(
          store: campaignStore ?? const CampaignSaveStore(),
          platform:
              platform ??
              (campaignStore == null ? DevicePresentation() : SilentPlatform()),
          beginRequested: beginRequested,
        ),
      ),
    );
  }
}
