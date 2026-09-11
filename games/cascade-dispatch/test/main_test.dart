import 'package:flutter/material.dart';
import 'package:flame/game.dart';
import 'package:cascade_dispatch/game/dispatch_board.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:cascade_dispatch/main.dart';
import 'package:cascade_dispatch/game/dispatch_session.dart';
import 'package:cascade_dispatch/game/dispatch_rules.dart';
import 'package:cascade_dispatch/game/dispatch_scene_layout.dart';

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

Future<Rect> expectAccessibleTarget(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pump();
  final rect = tester.getRect(finder);
  expect(rect.width, greaterThanOrEqualTo(48));
  expect(rect.height, greaterThanOrEqualTo(48));
  final viewport = Offset.zero & tester.view.physicalSize;
  expect(rect.overlaps(viewport), isTrue);
  return rect;
}

Future<void> finishJourney(WidgetTester tester) async {
  // Flame is a live loop: advance bounded frames, never pumpAndSettle.
  for (var frame = 0; frame < 35; frame++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  test('airport, boarding order and terminal gates keep separate layers', () {
    for (final entry in [
      (size: const Size(360, 640), largeText: false),
      (size: const Size(390, 844), largeText: false),
      (size: const Size(320, 1100), largeText: true),
    ]) {
      final layout = DispatchSceneLayout(
        entry.size,
        largeText: entry.largeText,
      );
      expect(
        layout.heroPlaneBounds.bottom,
        lessThan(layout.manifest.top),
        reason: 'The apron aircraft must stay above the boarding order.',
      );
      for (var gate = 0; gate < 3; gate++) {
        expect(
          layout.manifest.bottom,
          lessThan(layout.gateBounds(gate).top),
          reason: 'Gate $gate must start below the boarding order.',
        );
        expect(
          layout.gateBounds(gate).bottom,
          lessThanOrEqualTo(layout.yard.top + 5),
          reason: 'Gate $gate should meet, not cover, the luggage board.',
        );
      }
    }
  });

  testWidgets(
    'first launch teaches a delivery, hold and cascade using real moves',
    (tester) async {
      final s = await showGame(tester, firstLaunch: true);
      expect(find.byKey(const Key('start-playing')), findsOneWidget);
      expect(find.text('Follow the suitcase arrow'), findsOneWidget);
      expect(find.text('Match the ticket order'), findsOneWidget);
      expect(find.text('Keep a holding slot open'), findsOneWidget);
      expect(find.text('Pack the planes!'), findsOneWidget);
      expect(find.text('Get every bag aboard.'), findsNothing);
      expect(
        find.text('Your first three moves are guided on the real board.'),
        findsNothing,
      );
      await tester.pump(const Duration(milliseconds: 350));
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      await tester.tap(find.byKey(const Key('start-playing')));
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('Shift 1'), findsOneWidget);
      expect(find.text('Boarding order'), findsOneWidget);
      expect(find.text('0 / 3 waiting'), findsOneWidget);
      expect(find.textContaining('BAGGAGE CREW'), findsNothing);
      expect(find.text('LOAD IN ORDER →'), findsNothing);
      expect(find.text('UNDO IS ALWAYS FREE'), findsNothing);
      final help = await expectAccessibleTarget(
        tester,
        find.byTooltip('How to play'),
      );
      final settings = await expectAccessibleTarget(
        tester,
        find.byTooltip('Settings'),
      );
      final skip = await expectAccessibleTarget(
        tester,
        find.byKey(const Key('skip-tips')),
      );
      final undo = await expectAccessibleTarget(
        tester,
        find.byKey(const Key('undo')),
      );
      final restart = await expectAccessibleTarget(
        tester,
        find.byKey(const Key('restart')),
      );
      expect(help.overlaps(settings), isFalse);
      expect(undo.overlaps(restart), isFalse);
      expect(skip.overlaps(undo), isFalse);
      expect(s.tutorialParcel, 0);
      await tester.tap(find.byKey(const Key('parcel-2')));
      expect(s.actions, isEmpty);
      for (final id in [0, 1, 4]) {
        expect(s.tutorialParcel, id);
        await tester.tap(find.byKey(Key('parcel-$id')));
        await finishJourney(tester);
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
    for (final size in [
      const Size(360, 640),
      const Size(360, 800),
      const Size(390, 844),
    ]) {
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
      final compact = size.height - 54 < 740;
      final side = compact ? 22.0 : 32.0;
      final beltInset = compact ? 12.0 : 8.0;
      expect(yard.left, side);
      expect(yard.width, size.width - side * 2);
      expect(dock.center.dy, yard.bottom + beltInset);
      expect(dock.bottom, lessThanOrEqualTo(size.height));
      expect(
        tester.getSize(find.byKey(const Key('parcel-0'))).width,
        greaterThanOrEqualTo(48),
      );
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    }
  });
  testWidgets('compact tutorial coaching stays above the controls', (
    tester,
  ) async {
    final s = await showGame(
      tester,
      size: const Size(360, 640),
      firstLaunch: true,
    );
    await expectAccessibleTarget(
      tester,
      find.byKey(const Key('start-playing')),
    );
    await tester.tap(find.byKey(const Key('start-playing')));
    await tester.pump();
    for (final id in [0, 1, 4]) {
      final message = tester.getRect(find.byKey(const Key('guidance-card')));
      final undo = tester.getRect(find.byKey(const Key('undo')));
      expect(message.bottom, lessThanOrEqualTo(undo.top));
      await tester.tap(find.byKey(Key('parcel-$id')));
      await finishJourney(tester);
    }
    expect(s.onboardingDone, isTrue);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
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
        await finishJourney(tester);
      }
      await finishJourney(tester);
      expect(find.text('Let’s make room.'), findsOneWidget);
      await tester.ensureVisible(find.byKey(const Key('undo')));
      await tester.tap(find.byKey(const Key('undo')));
      await tester.pump();
      expect(s.status, DispatchStatus.playing);
      await tester.tap(find.byKey(const Key('restart')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('Restart this shift?'), findsOneWidget);
      await tester.tap(find.text('Restart'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      for (final id in solve(s.puzzle)!) {
        await tester.ensureVisible(find.byKey(Key('parcel-$id')));
        await tester.tap(find.byKey(Key('parcel-$id')));
        await finishJourney(tester);
      }
      for (var frame = 0; frame < 15; frame++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(find.text('Ready for\ntakeoff!'), findsOneWidget);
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
      expect(find.bySemanticsLabel(RegExp('Holding bay,')), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 350));
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      handle.dispose();
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
  testWidgets('quiet guidance collapses and a board event restores it', (
    tester,
  ) async {
    final s = await showGame(tester);
    await tester.pump(const Duration(milliseconds: 2900));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byKey(const Key('guidance-collapsed')), findsOneWidget);
    expect(find.byKey(const Key('guidance-card')), findsNothing);

    final blocked = s.puzzle.parcels.firstWhere(
      (parcel) => !s.puzzle.canRemove(parcel.id, s.state.removed),
    );
    s.remove(blocked.id);
    await tester.pump();

    expect(find.byKey(const Key('guidance-card')), findsOneWidget);
    expect(find.textContaining('blocked'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });
  testWidgets('cleared shift takes off before revealing the result', (
    tester,
  ) async {
    final s = await showGame(tester);
    final board =
        (tester.widget(
              find.byWidgetPredicate((widget) => widget is GameWidget),
            ) as GameWidget).game
            as DispatchBoardGame;
    final solution = solve(s.puzzle)!;
    for (final id in solution.take(solution.length - 1)) {
      s.remove(id);
      await finishJourney(tester);
    }

    s.remove(solution.last);
    for (var frame = 0; frame < 40 && board.travelling; frame++) {
      await tester.pump(const Duration(milliseconds: 100));
    }

    expect(s.status, DispatchStatus.cleared);
    expect(board.travelling, isFalse);
    expect(board.celebrating, isTrue);
    expect(find.byKey(const Key('dispatch-result')), findsNothing);

    for (var frame = 0; frame < 13; frame++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(board.celebrating, isFalse);
    expect(find.byKey(const Key('dispatch-result')), findsOneWidget);
    expect(find.text('FLIGHT CLEARED'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });
  testWidgets('ticket, gate, luggage and semantics share the visual clock', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    final s = await showGame(tester);
    final board =
        (tester.widget(
              find.byWidgetPredicate((widget) => widget is GameWidget),
            ) as GameWidget).game
            as DispatchBoardGame;
    for (final id in [0, 1]) {
      s.remove(id);
      await finishJourney(tester);
    }

    s.remove(4);
    await tester.pump();
    expect(s.state.delivered, 3);
    expect(board.displayedDelivered, 1);
    expect(board.displayedNextDestination, Destination.a);
    final nextA = s.puzzle.parcels.firstWhere(
      (parcel) =>
          parcel.destination == Destination.a &&
          s.state.removed & (1 << parcel.id) == 0,
    );
    expect(
      tester
          .getSemantics(find.byKey(Key('parcel-${nextA.id}')))
          .getSemanticsData()
          .value,
      contains('Next flight'),
    );

    await tester.pump(const Duration(milliseconds: 1500));
    expect(board.displayedDelivered, 2);
    expect(board.displayedNextDestination, Destination.c);
    final nextC = s.puzzle.parcels.firstWhere(
      (parcel) =>
          parcel.destination == Destination.c &&
          s.state.removed & (1 << parcel.id) == 0,
    );
    expect(
      tester
          .getSemantics(find.byKey(Key('parcel-${nextC.id}')))
          .getSemanticsData()
          .value,
      contains('Next flight'),
    );
    semantics.dispose();
    await tester.pumpWidget(const SizedBox.shrink());
  });
  testWidgets('compact and landscape layouts preserve accessible controls', (
    tester,
  ) async {
    for (final layout in [
      (size: const Size(320, 568), scale: 2.0),
      (size: const Size(740, 360), scale: 1.0),
    ]) {
      await showGame(tester, size: layout.size, scale: layout.scale);
      final help = await expectAccessibleTarget(
        tester,
        find.byTooltip('How to play'),
      );
      final settings = await expectAccessibleTarget(
        tester,
        find.byTooltip('Settings'),
      );
      final undo = await expectAccessibleTarget(
        tester,
        find.byKey(const Key('undo')),
      );
      final restart = await expectAccessibleTarget(
        tester,
        find.byKey(const Key('restart')),
      );
      expect(help.overlaps(settings), isFalse);
      expect(undo.overlaps(restart), isFalse);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    }
  });
  testWidgets('large-text results preserve all recovery controls', (
    tester,
  ) async {
    final s = await showGame(tester, size: const Size(320, 568), scale: 2);
    for (final id in [1, 2, 7]) {
      s.remove(id);
    }
    await finishJourney(tester);
    await tester.ensureVisible(find.byKey(const Key('dispatch-result')));
    await expectAccessibleTarget(tester, find.byKey(const Key('undo')));
    await expectAccessibleTarget(tester, find.byKey(const Key('restart')));
    expect(tester.takeException(), isNull);
    s.restart();
    for (final id in solve(s.puzzle)!) {
      s.remove(id);
    }
    await finishJourney(tester);
    for (var frame = 0; frame < 15; frame++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    await expectAccessibleTarget(tester, find.byKey(const Key('restart')));
    expect(tester.takeException(), isNull);
    await expectAccessibleTarget(tester, find.byKey(const Key('next-shift')));
    await tester.tap(find.byKey(const Key('next-shift')));
    await tester.pump();
    expect(s.shift, 1);
    await tester.pumpWidget(const SizedBox.shrink());
  });
  testWidgets(
    'rapid callbacks keep independent journeys; undo and background recover',
    (tester) async {
      final s = await showGame(tester);
      final board =
          (tester.widget(
                find.byWidgetPredicate((w) => w is GameWidget),
              ) as GameWidget).game
              as DispatchBoardGame;
      final first = tester
          .widget<TextButton>(find.byKey(const Key('parcel-0')))
          .onPressed!;
      final second = tester
          .widget<TextButton>(find.byKey(const Key('parcel-1')))
          .onPressed!;
      first();
      second();
      expect(s.actions, [0, 1]);
      expect(board.travelling, isTrue);
      expect(board.activeJourneyCount, 2);
      await tester.pump();
      await tester.tap(find.byKey(const Key('undo')));
      await tester.pump();
      expect(s.actions, [0]);
      expect(board.travelling, isFalse);
      await tester.tap(find.byKey(const Key('undo')));
      await tester.pump();
      expect(s.actions, isEmpty);
      expect(board.travelling, isFalse);
      expect(board.displayedDelivered, 0);
      await tester.tap(find.byKey(const Key('parcel-0')));
      await tester.pump(const Duration(milliseconds: 100));
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      expect(board.travelling, isFalse);
      expect(board.displayedDelivered, 1);
      await tester.tap(find.byKey(const Key('parcel-1')));
      expect(s.actions, [0, 1]);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets('rapid legal moves complete every visual journey', (
    tester,
  ) async {
    final s = await showGame(tester);
    final board =
        (tester.widget(
              find.byWidgetPredicate((w) => w is GameWidget),
            ) as GameWidget).game
            as DispatchBoardGame;
    final first = tester
        .widget<TextButton>(find.byKey(const Key('parcel-0')))
        .onPressed!;
    final second = tester
        .widget<TextButton>(find.byKey(const Key('parcel-1')))
        .onPressed!;

    first();
    second();

    expect(s.actions, [0, 1]);
    expect(board.activeJourneyCount, 2);
    await finishJourney(tester);
    expect(board.activeJourneyCount, 0);
    expect(board.displayedDelivered, s.state.delivered);
    expect(s.state.delivered, 1);
    expect(s.state.tray, [1]);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('arrival stays visible after input resumes', (tester) async {
    await showGame(tester);
    final board =
        (tester.widget(
              find.byWidgetPredicate((w) => w is GameWidget),
            ) as GameWidget).game
            as DispatchBoardGame;
    await tester.tap(find.byKey(const Key('parcel-0')));
    for (var i = 0; i < 16; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(board.travelling, isFalse);
    expect(board.displayedDelivered, 1);
    expect(board.arrivalDestination, Destination.a);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('reduced motion completes delivery without blocking input', (
    tester,
  ) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final s = await showGame(tester);
    final board =
        (tester.widget(
              find.byWidgetPredicate((w) => w is GameWidget),
            ) as GameWidget).game
            as DispatchBoardGame;
    await tester.tap(find.byKey(const Key('parcel-0')));
    await tester.pump();
    expect(board.travelling, isFalse);
    expect(board.displayedDelivered, 1);
    await tester.tap(find.byKey(const Key('parcel-1')));
    expect(s.state.tray, [1]);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('all twenty order entries fit at normal and doubled text', (
    tester,
  ) async {
    for (final scale in [1.0, 2.0]) {
      final s = await showGame(
        tester,
        size: const Size(360, 800),
        scale: scale,
      );
      final destinations = List.generate(20, (i) => Destination.values[i % 3]);
      s.puzzle = DispatchPuzzle(
        seed: 1,
        size: 5,
        parcels: List.generate(
          20,
          (i) => Parcel(i, i ~/ 5, i % 5, Direction.up, destinations[i]),
        ),
        orders: destinations,
      );
      s.restart();
      await tester.pump();
      final manifest = find.byKey(const Key('delivery-ticket'));
      final bounds = tester.getRect(manifest);
      final entries = find.descendant(
        of: manifest,
        matching: find.byWidgetPredicate(
          (w) => w is Text && ['A', 'B', 'C'].contains(w.data),
        ),
      );
      expect(entries, findsNWidgets(20));
      for (final element in entries.evaluate()) {
        final rect = tester.getRect(find.byWidget(element.widget));
        expect(bounds.contains(rect.topLeft), isTrue);
        expect(bounds.contains(rect.bottomRight), isTrue);
      }
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    }
  });

  testWidgets(
    'guided onboarding at narrow doubled text never overlaps recovery',
    (tester) async {
      final s = await showGame(
        tester,
        size: const Size(320, 568),
        scale: 2,
        firstLaunch: true,
      );
      await tester.ensureVisible(find.byKey(const Key('start-playing')));
      await tester.tap(find.byKey(const Key('start-playing')));
      await tester.pump();
      for (final id in [0, 1, 4]) {
        final message = tester.getRect(
          find.byKey(const Key('dispatch-message')),
        );
        final undo = tester.getRect(find.byKey(const Key('undo')));
        expect(
          message.bottom,
          lessThanOrEqualTo(undo.top),
          reason: 'Guided move $id: $message must end above $undo',
        );
        await tester.ensureVisible(find.byKey(Key('parcel-$id')));
        await tester.tap(find.byKey(Key('parcel-$id')));
        await finishJourney(tester);
      }
      expect(s.onboardingDone, isTrue);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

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
