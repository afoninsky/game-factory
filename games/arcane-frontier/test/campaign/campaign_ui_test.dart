import 'package:arcane_frontier/app.dart';
import 'package:arcane_frontier/platform/presentation.dart';
import 'package:arcane_frontier/session.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<void> pumpFrames(WidgetTester tester, [int count = 8]) async {
    for (var frame = 0; frame < count; frame += 1) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  testWidgets(
    'phone Begin, expedition, persisted Continue, and training stay distinct',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(360, 800);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      final campaign = MemorySaveStore();
      final training = MemorySaveStore();
      await tester.pumpWidget(
        ArcaneFrontierApp(
          campaignStore: campaign,
          store: training,
          platform: SilentPlatform(),
        ),
      );
      await tester.pump(const Duration(milliseconds: 64));
      expect(find.text('Begin'), findsOneWidget);
      expect(find.text('Continue'), findsOneWidget);
      expect(find.text('Training'), findsOneWidget);
      expect(find.text('Coming later'), findsNothing);

      await tester.tap(find.bySemanticsLabel('Begin a new expedition'));
      await pumpFrames(tester);
      final begin = find.byKey(const ValueKey('campaign-begin'));
      await tester.ensureVisible(begin);
      await tester.tap(begin);
      await pumpFrames(tester, 3);
      expect(find.text('Field refuge'), findsWidgets);
      expect(campaign.value, isNotNull);
      expect(training.value, isNull);
      expect(tester.takeException(), isNull);

      final depart = find.byKey(const ValueKey('depart-glasshouse'));
      await tester.scrollUntilVisible(
        depart,
        120,
        scrollable: find.descendant(
          of: find.byKey(const ValueKey('campaign-controls')),
          matching: find.byType(Scrollable),
        ),
      );
      await tester.tap(depart);
      await tester.pump(const Duration(milliseconds: 32));
      expect(find.byKey(const ValueKey('campaign-preview')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('campaign-commit')));
      await pumpFrames(tester);
      expect(find.text('BURIED GLASSHOUSE'), findsWidgets);
      expect(find.byKey(const ValueKey('glasshouse-scene')), findsOneWidget);
      expect(find.byKey(const ValueKey('campaign-channel')), findsOneWidget);
      expect(find.byKey(const ValueKey('campaign-wait')), findsOneWidget);
      expect(
        tester.getSize(find.byKey(const ValueKey('campaign-channel'))).height,
        greaterThanOrEqualTo(48),
      );
      expect(
        tester.getSize(find.byKey(const ValueKey('campaign-wait'))).height,
        greaterThanOrEqualTo(48),
      );
      expect(tester.takeException(), isNull);

      await tester.binding.handlePopRoute();
      await pumpFrames(tester);
      await tester.tap(find.bySemanticsLabel('Continue the saved expedition'));
      await pumpFrames(tester);
      expect(find.text('BURIED GLASSHOUSE'), findsWidgets);
      expect(training.value, isNull);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'common phone with 200% text exposes semantic controls without overflow',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(412, 915);
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final campaign = MemorySaveStore();
      await tester.pumpWidget(
        ArcaneFrontierApp(
          campaignStore: campaign,
          store: MemorySaveStore(),
          platform: SilentPlatform(),
        ),
      );
      await tester.pump(const Duration(milliseconds: 64));
      await tester.tap(find.bySemanticsLabel('Begin a new expedition'));
      await pumpFrames(tester);
      final begin = find.byKey(const ValueKey('campaign-begin'));
      await tester.ensureVisible(begin);
      await tester.tap(begin);
      await pumpFrames(tester, 3);
      expect(find.byTooltip('Journal and grimoire'), findsOneWidget);
      expect(find.byTooltip('Presentation settings'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
