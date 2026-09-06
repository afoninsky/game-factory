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
  bool firstLaunch = false,
  bool phoneInsets = false,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  if (phoneInsets) {
    tester.view.padding = const FakeViewPadding(top: 30, bottom: 24);
    tester.view.viewPadding = const FakeViewPadding(top: 30, bottom: 24);
    addTearDown(tester.view.resetPadding);
    addTearDown(tester.view.resetViewPadding);
  }
  tester.platformDispatcher.textScaleFactorTestValue = scale;
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final session = DispatchSession(platform: MemoryPlatform());
  await session.load();
  if (!firstLaunch) {
    session.startPlaying();
    session.skipTutorial();
  }
  await tester.pumpWidget(CascadeDispatchApp(session: session));
  await tester.pump(const Duration(milliseconds: 100));
  addTearDown(session.dispose);
  return session;
}

void main() {
  testWidgets(
    'first launch teaches a delivery, hold and cascade using real moves',
    (tester) async {
      final s = await showGame(tester, firstLaunch: true);
      expect(find.byKey(const Key('start-playing')), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 350));
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      await tester.tap(find.byKey(const Key('start-playing')));
      await tester.pump(const Duration(milliseconds: 100));
      expect(s.tutorialParcel, 0);
      await tester.tap(find.byKey(const Key('parcel-2')));
      expect(s.actions, isEmpty);
      for (final id in [0, 1, 4]) {
        expect(s.tutorialParcel, id);
        await tester.tap(find.byKey(Key('parcel-$id')));
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(s.onboardingDone, isTrue);
      expect(s.lastDeliveryCount, 2);
      expect(s.lastEvent, 'cascade');
      expect(find.byKey(const Key('skip-tips')), findsNothing);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
  testWidgets('portrait board and thumb controls fit without scrolling', (
    tester,
  ) async {
    for (final size in [const Size(360, 800), const Size(390, 844)]) {
      final s = await showGame(tester, size: size, phoneInsets: true);
      for (var i = 0; i < 4; i++) {
        for (final id in solve(s.puzzle)!) {
          s.remove(id);
        }
        s.next();
      }
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.byType(SingleChildScrollView), findsNothing);
      final yard = tester.getRect(find.byKey(const Key('dispatch-yard')));
      final dock = tester.getRect(find.byKey(const Key('holding-dock')));
      expect(yard.bottom, lessThanOrEqualTo(dock.top));
      expect(dock.bottom, lessThanOrEqualTo(size.height));
      expect(
        tester.getSize(find.byKey(const Key('parcel-0'))).width,
        greaterThanOrEqualTo(48),
      );
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    }
  });
  testWidgets('cancelled and backgrounded touches never dispatch a parcel', (
    tester,
  ) async {
    final s = await showGame(tester);
    final position = tester.getCenter(find.byKey(const Key('parcel-0')));
    final gesture = await tester.startGesture(position);
    await gesture.cancel();
    await tester.pump();
    expect(s.actions, isEmpty);
    final held = await tester.startGesture(position);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await held.up();
    await tester.pump();
    expect(s.actions, isEmpty);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.tap(find.byKey(const Key('parcel-0')));
    await tester.pump();
    expect(s.actions, [0]);
    await tester.pumpWidget(const SizedBox.shrink());
  });
  testWidgets(
    'mobile controls play, jam, recover, clear and start the next shift',
    (tester) async {
      final s = await showGame(tester);
      for (final id in [1, 2, 7]) {
        await tester.tap(find.byKey(Key('parcel-$id')));
        await tester.pump(const Duration(milliseconds: 50));
      }
      expect(find.text('Let’s make room.'), findsOneWidget);
      await tester.ensureVisible(find.byKey(const Key('undo')));
      await tester.tap(find.byKey(const Key('undo')));
      await tester.pump();
      expect(s.status, DispatchStatus.playing);
      await tester.tap(find.byKey(const Key('restart')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('A fresh start?'), findsOneWidget);
      await tester.tap(find.text('Restart'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      for (final id in solve(s.puzzle)!) {
        await tester.ensureVisible(find.byKey(Key('parcel-$id')));
        await tester.tap(find.byKey(Key('parcel-$id')));
        await tester.pump(const Duration(milliseconds: 50));
      }
      expect(find.text('Beautifully\ndispatched!'), findsOneWidget);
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
      await tester.pump(const Duration(milliseconds: 350));
      await expectLater(tester, meetsGuideline(textContrastGuideline));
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
  testWidgets('large-text results preserve all recovery controls', (
    tester,
  ) async {
    final s = await showGame(tester, size: const Size(320, 568), scale: 2);
    for (final id in [1, 2, 7]) {
      s.remove(id);
    }
    await tester.pump(const Duration(milliseconds: 500));
    await tester.ensureVisible(find.byKey(const Key('dispatch-result')));
    expect(tester.takeException(), isNull);
    s.restart();
    for (final id in solve(s.puzzle)!) {
      s.remove(id);
    }
    await tester.pump(const Duration(milliseconds: 500));
    await tester.ensureVisible(find.byKey(const Key('restart')));
    expect(tester.takeException(), isNull);
    await tester.ensureVisible(find.byKey(const Key('next-shift')));
    await tester.tap(find.byKey(const Key('next-shift')));
    await tester.pump();
    expect(s.shift, 1);
    await tester.pumpWidget(const SizedBox.shrink());
  });
  testWidgets('help and settings are dismissible without changing the puzzle', (
    tester,
  ) async {
    final s = await showGame(tester);
    final before = s.encode();
    await tester.tap(find.byTooltip('How to play'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Got it'), findsOneWidget);
    await tester.ensureVisible(find.text('Got it'));
    await tester.tap(find.text('Got it'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.byTooltip('Settings'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Sound effects'), findsOneWidget);
    await tester.ensureVisible(find.text('Done'));
    await tester.tap(find.text('Done'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(s.encode(), before);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
