import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vault_expedition/main.dart';
import 'package:vault_expedition/platform/game_services.dart';

Future<void> frames(WidgetTester tester, [int count = 6]) async {
  for (var i = 0; i < count; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

Future<void> start(WidgetTester tester) async {
  await tester.tap(find.text('Begin expedition'));
  await frames(tester);
  await tester.ensureVisible(find.text('Return'));
  await tester.tap(find.text('Return'));
  await frames(tester);
}

void main() {
  testWidgets(
    'first expedition teaches, controls advance once, pause protects turns, cold launch resumes',
    (tester) async {
      tester.view.physicalSize = const Size(420, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final services = MemoryGameServices();
      await tester.pumpWidget(
        VaultExpeditionApp(services: services, initialSeed: 42),
      );
      await frames(tester);
      expect(find.text('KNELLBURROW'), findsOneWidget);
      await start(tester);
      expect(find.text('T0'), findsOneWidget);
      await tester.tap(find.text('Guard'));
      await frames(tester);
      expect(find.text('T1'), findsOneWidget);
      await tester.sendKeyDownEvent(LogicalKeyboardKey.space);
      await frames(tester);
      expect(find.text('T2'), findsOneWidget);
      await tester.sendKeyRepeatEvent(LogicalKeyboardKey.space);
      await frames(tester);
      expect(find.text('T2'), findsOneWidget);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.space);
      await tester.tap(find.byTooltip('Pause expedition'));
      await frames(tester);
      expect(find.text('The chamber waits.'), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await frames(tester);
      await tester.tap(find.text('Resume expedition'));
      await frames(tester);
      expect(find.text('T2'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      await frames(tester);
      await tester.pumpWidget(VaultExpeditionApp(services: services));
      await frames(tester);
      expect(find.text('Continue · depth 1'), findsOneWidget);
      await tester.tap(find.text('Continue · depth 1'));
      await frames(tester);
      expect(find.text('T2'), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await frames(tester);
      expect(find.text('T3'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  for (final size in [const Size(320, 568), const Size(800, 360)]) {
    testWidgets('phone layout and enlarged text fit $size', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        VaultExpeditionApp(services: MemoryGameServices(), initialSeed: 1),
      );
      await frames(tester);
      await tester.ensureVisible(find.text('Begin expedition'));
      await start(tester);
      expect(tester.takeException(), isNull);
      await tester.ensureVisible(find.text('Guard'));
      await tester.tap(find.text('Guard'));
      await frames(tester);
      expect(find.text('T1'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('backgrounding returns to pause and does not advance time', (
    tester,
  ) async {
    await tester.pumpWidget(
      VaultExpeditionApp(services: MemoryGameServices(), initialSeed: 1),
    );
    await frames(tester);
    await start(tester);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await frames(tester);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await frames(tester);
    expect(find.text('The chamber waits.'), findsOneWidget);
    await tester.tap(find.text('Resume expedition'));
    await frames(tester);
    expect(find.text('T0'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets('touch movement hands keyboard direction back to gameplay', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(420, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final services = MemoryGameServices();
    await tester.pumpWidget(
      VaultExpeditionApp(services: services, initialSeed: 1),
    );
    await frames(tester);
    await start(tester);
    for (final label in [
      'Move south',
      'Move south',
      'Move east',
      'Move east',
    ]) {
      await tester.tap(
        find.byWidgetPredicate(
          (w) => w is Semantics && w.properties.label == label,
        ),
      );
      await frames(tester);
    }
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    await frames(tester);
    final saved = jsonDecode((await services.load())!) as Map<String, dynamic>;
    expect(saved['run']['turn'], 5);
    expect(saved['run']['player']['position'], {'x': 2, 'y': 3});
    expect(saved['run']['player']['hp'], 18);
  });

  testWidgets('valid JSON with impossible saved position recovers safely', (
    tester,
  ) async {
    final services = MemoryGameServices();
    await tester.pumpWidget(
      VaultExpeditionApp(services: services, initialSeed: 1),
    );
    await frames(tester);
    await start(tester);
    await tester.pumpWidget(const SizedBox());
    await frames(tester);
    final saved = jsonDecode((await services.load())!) as Map<String, dynamic>;
    saved['run']['player']['position'] = {'x': -999, 'y': 999};
    await services.save(jsonEncode(saved));
    await tester.pumpWidget(VaultExpeditionApp(services: services));
    await frames(tester);
    expect(
      find.textContaining('previous chart could not be restored'),
      findsOneWidget,
    );
    expect(find.text('Continue · depth 1'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('corrupt save recovers with an honest notice and fresh run', (
    tester,
  ) async {
    final services = MemoryGameServices();
    await services.save('{broken');
    await tester.pumpWidget(
      VaultExpeditionApp(services: services, initialSeed: 1),
    );
    await frames(tester);
    expect(
      find.textContaining('previous chart could not be restored'),
      findsOneWidget,
    );
    await tester.ensureVisible(find.text('Begin expedition'));
    await start(tester);
    expect(find.text('T0'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
