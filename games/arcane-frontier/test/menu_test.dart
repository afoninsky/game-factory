import 'dart:ui' show DisplayFeature, DisplayFeatureType, DisplayFeatureState;

import 'package:arcane_frontier/ui/atlas_theme.dart';
import 'package:arcane_frontier/ui/main_menu.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'menu keeps Test active and campaign/settings disabled at adaptive sizes',
    (tester) async {
      var opens = 0;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      for (final size in [
        const Size(320, 568),
        const Size(800, 360),
        const Size(720, 720),
        const Size(1280, 800),
      ]) {
        for (final scale in [1.0, 2.0]) {
          tester.view.physicalSize = size;
          tester.platformDispatcher.textScaleFactorTestValue = scale;
          await tester.pumpWidget(
            MaterialApp(
              theme: atlasTheme(),
              home: MainMenu(onTest: () => opens++),
            ),
          );
          await tester.pump(const Duration(milliseconds: 32));
          final play = find
              .ancestor(
                of: find.text('Play'),
                matching: find.byWidgetPredicate((w) => w is ButtonStyleButton),
              )
              .first;
          final settings = find
              .ancestor(
                of: find.text('Settings'),
                matching: find.byWidgetPredicate((w) => w is ButtonStyleButton),
              )
              .first;
          final test = find
              .ancestor(
                of: find.text('Test'),
                matching: find.byWidgetPredicate((w) => w is ButtonStyleButton),
              )
              .first;
          expect(tester.widget<ButtonStyleButton>(play).onPressed, isNull);
          expect(tester.widget<ButtonStyleButton>(settings).onPressed, isNull);
          expect(tester.widget<ButtonStyleButton>(test).onPressed, isNotNull);
          await tester.ensureVisible(test);
          final rect = tester.getRect(test);
          expect(rect.width, greaterThanOrEqualTo(48));
          expect(rect.height, greaterThanOrEqualTo(48));
          await tester.tap(test);
          expect(
            tester.takeException(),
            isNull,
            reason: '$size at $scale text scale',
          );
        }
      }
      expect(opens, 8);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  for (final vertical in [true, false]) {
    testWidgets(
      'menu controls avoid a ${vertical ? 'vertical' : 'horizontal'} hinge at both text scales',
      (tester) async {
        final size = vertical ? const Size(720, 720) : const Size(800, 720);
        final hinge = vertical
            ? const Rect.fromLTWH(354, 0, 12, 720)
            : const Rect.fromLTWH(0, 354, 800, 12);
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = size;
        tester.view.displayFeatures = [
          DisplayFeature(
            bounds: hinge,
            type: DisplayFeatureType.hinge,
            state: DisplayFeatureState.postureFlat,
          ),
        ];
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDisplayFeatures);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        var opens = 0;
        for (final scale in [1.0, 2.0]) {
          tester.platformDispatcher.textScaleFactorTestValue = scale;
          await tester.pumpWidget(
            MaterialApp(
              theme: atlasTheme(),
              home: MainMenu(onTest: () => opens++),
            ),
          );
          await tester.pump(const Duration(milliseconds: 32));
          final test = find
              .ancestor(
                of: find.text('Test'),
                matching: find.byWidgetPredicate((w) => w is ButtonStyleButton),
              )
              .first;
          await tester.ensureVisible(test);
          final button = tester.getRect(test);
          final pane = tester.getRect(find.byType(SingleChildScrollView));
          expect(pane.overlaps(hinge), isFalse);
          expect(button.overlaps(hinge), isFalse);
          expect(pane.intersect(button), button);
          expect(tester.getRect(find.byType(Image)), Offset.zero & size);
          await tester.tap(test);
          expect(tester.takeException(), isNull, reason: '$size at $scale');
          await tester.pumpWidget(const SizedBox.shrink());
        }
        expect(opens, 2);
      },
    );
  }
}
