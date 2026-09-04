import 'package:casual_skill_test/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('launches into an accessible one-action game', (tester) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(const ShardswayApp());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));

    expect(find.text('SHARDSWAY'), findsOneWidget);
    expect(find.text('BEGIN'), findsOneWidget);
    expect(
      find.bySemanticsLabel(RegExp('^Shardsway game ready')),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const Key('begin-button')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));

    expect(find.byKey(const Key('score-value')), findsOneWidget);
    expect(find.byTooltip('Pause'), findsOneWidget);
    expect(find.text('HOLD TO CATCH  ·  RELEASE TO BANK'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('Halo control')), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('pauses and resumes without settling the live Flame loop', (
    tester,
  ) async {
    await tester.pumpWidget(const ShardswayApp());
    await tester.pump();
    await tester.tap(find.byKey(const Key('begin-button')));
    await tester.pump(const Duration(milliseconds: 16));

    await tester.tap(find.byKey(const Key('pause-button')));
    await tester.pump();
    expect(find.text('PAUSED'), findsOneWidget);
    expect(find.text('RESUME'), findsOneWidget);

    await tester.tap(find.text('RESUME'));
    await tester.pump(const Duration(milliseconds: 16));
    expect(find.text('PAUSED'), findsNothing);
    expect(find.byKey(const Key('score-value')), findsOneWidget);
  });

  testWidgets('fits a compact phone viewport at enlarged text scale', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
      tester.platformDispatcher.clearTextScaleFactorTestValue();
    });

    await tester.pumpWidget(const ShardswayApp());
    await tester.pump();
    expect(tester.takeException(), isNull);

    await tester.tap(find.byKey(const Key('begin-button')));
    await tester.pump(const Duration(milliseconds: 16));
    expect(tester.takeException(), isNull);
    expect(find.byKey(const Key('pause-button')), findsOneWidget);
  });
}
