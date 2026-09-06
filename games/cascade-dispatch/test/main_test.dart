import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:cascade_dispatch/main.dart';
import 'package:cascade_dispatch/game/dispatch_session.dart';
import 'package:cascade_dispatch/game/dispatch_rules.dart';

import 'fake_platform.dart';

Future<DispatchSession> showGame(
  WidgetTester tester, {
  Size size = const Size(390, 844),
  double scale = 1,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = scale;
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final session = DispatchSession(platform: MemoryPlatform());
  await session.load();
  await tester.pumpWidget(
    MediaQuery(
      data: MediaQueryData(size: size, textScaler: TextScaler.linear(scale)),
      child: CascadeDispatchApp(session: session),
    ),
  );
  await tester.pump(const Duration(milliseconds: 100));
  addTearDown(session.dispose);
  return session;
}

void main() {
  testWidgets(
    'mobile controls play, jam, recover, clear and start the next shift',
    (tester) async {
      final s = await showGame(tester);
      for (final id in [1, 2, 7]) {
        await tester.tap(find.byKey(Key('parcel-$id')));
        await tester.pump(const Duration(milliseconds: 50));
      }
      expect(find.text('Tray jammed'), findsOneWidget);
      await tester.ensureVisible(find.byKey(const Key('undo')));
      await tester.tap(find.byKey(const Key('undo')));
      await tester.pump();
      expect(s.status, DispatchStatus.playing);
      await tester.tap(find.byKey(const Key('restart')));
      await tester.pump();
      for (final id in solve(s.puzzle)!) {
        await tester.ensureVisible(find.byKey(Key('parcel-$id')));
        await tester.tap(find.byKey(Key('parcel-$id')));
        await tester.pump(const Duration(milliseconds: 50));
      }
      expect(find.text('Dispatch complete!'), findsOneWidget);
      await tester.ensureVisible(find.byKey(const Key('next-shift')));
      await tester.tap(find.byKey(const Key('next-shift')));
      await tester.pump(const Duration(milliseconds: 100));
      expect(s.shift, 1);
      expect(s.puzzle.parcels.length, 12);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
  testWidgets(
    'parcel semantics expose direction, availability and real activation',
    (tester) async {
      final handle = tester.ensureSemantics();
      final s = await showGame(tester);
      final node = tester.getSemantics(find.byKey(const Key('parcel-0')));
      expect(node.getSemanticsData().hasAction(SemanticsAction.tap), isTrue);
      tester.binding.performSemanticsAction(
        SemanticsActionEvent(
          viewId: tester.view.viewId,
          nodeId: node.id,
          type: SemanticsAction.tap,
        ),
      );
      await tester.pump();
      expect(s.state.delivered, 1);
      expect(find.bySemanticsLabel(RegExp('Delivery order:')), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp('Holding tray,')), findsOneWidget);
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      handle.dispose();
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
  testWidgets('compact and landscape layouts preserve accessible controls', (
    tester,
  ) async {
    await showGame(tester, size: const Size(320, 568), scale: 2);
    await tester.ensureVisible(find.byKey(const Key('restart')));
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    await showGame(tester, size: const Size(740, 360));
    await tester.ensureVisible(find.byKey(const Key('restart')));
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
  testWidgets('help and settings are dismissible without changing the puzzle', (
    tester,
  ) async {
    final s = await showGame(tester);
    final before = s.encode();
    await tester.tap(find.byTooltip('How to play'));
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.text('Got it'), findsOneWidget);
    await tester.tap(find.text('Got it'));
    await tester.pump(const Duration(milliseconds: 250));
    await tester.tap(find.byTooltip('Settings'));
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.text('Desk settings'), findsOneWidget);
    await tester.tap(find.text('Done'));
    await tester.pump(const Duration(milliseconds: 250));
    expect(s.encode(), before);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
