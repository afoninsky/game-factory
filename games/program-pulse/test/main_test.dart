import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one_flip_ahead/game/one_flip_ahead_rules.dart';
import 'package:one_flip_ahead/game/one_flip_ahead_session.dart';
import 'package:one_flip_ahead/main.dart';
import 'package:one_flip_ahead/ui/kitchen_food.dart';
import 'package:one_flip_ahead/ui/one_flip_ahead_screen.dart';

void main() {
  test('failure kinds have distinct redundant icons', () {
    final icons = PulseFailureKind.values.map(oneFlipAheadFailureIcon).toSet();

    expect(icons, hasLength(PulseFailureKind.values.length));
    expect(
      oneFlipAheadFailureIcon(PulseFailureKind.collision),
      Icons.breakfast_dining_outlined,
    );
    expect(
      oneFlipAheadFailureIcon(PulseFailureKind.wrongExit),
      Icons.table_restaurant_outlined,
    );
    expect(
      oneFlipAheadFailureIcon(PulseFailureKind.deadline),
      Icons.timer_off_outlined,
    );
  });

  testWidgets('exposes a playable semantic tutorial surface', (tester) async {
    final semantics = tester.ensureSemantics();
    await _setCompactSurface(tester);
    final session = OneFlipAheadSession(initialSeed: 101);
    addTearDown(session.dispose);

    await tester.pumpWidget(
      OneFlipAheadApp(session: session, playbackInterval: Duration.zero),
    );
    await _pumpFrames(tester);

    expect(
      find.bySemanticsLabel(RegExp('^One Flip Ahead game ready')),
      findsOneWidget,
    );
    expect(find.text('ONE FLIP AHEAD'), findsOneWidget);
    expect(find.textContaining('2 meals'), findsOneWidget);
    expect(find.byKey(const Key('one-flip-ahead-board')), findsOneWidget);
    expect(find.byKey(const Key('bell-3')), findsOneWidget);
    expect(find.byKey(const Key('turntable-A')), findsOneWidget);
    expect(find.byKey(const Key('run-plan')), findsOneWidget);
    expect(tester.takeException(), isNull);
    semantics.dispose();
  });

  testWidgets('tutorial command runs to an optimal result and next network', (
    tester,
  ) async {
    await _setCompactSurface(tester);
    final session = OneFlipAheadSession(
      initialSeed: 101,
      seedSource: _FixedSeedSource(220),
    );
    addTearDown(session.dispose);
    await tester.pumpWidget(
      OneFlipAheadApp(session: session, playbackInterval: Duration.zero),
    );
    await _pumpFrames(tester);

    await tester.tap(find.byKey(const Key('bell-3')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('turntable-A')));
    await tester.pump();
    expect(find.text('1/2 TURNS LEFT'), findsOneWidget);
    await tester.ensureVisible(find.byKey(const Key('run-plan')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('run-plan')));
    await _pumpFrames(tester);

    expect(find.text('PERFECT SERVICE'), findsOneWidget);
    expect(find.textContaining('1 TURN used'), findsOneWidget);
    expect(find.byKey(const Key('beat-scrubber')), findsOneWidget);
    expect(find.text('STARTER KITCHEN'), findsOneWidget);

    await tester.ensureVisible(find.byKey(const Key('new-network')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('new-network')));
    await _pumpFrames(tester);
    expect(find.text('STARTER'), findsOneWidget);
    expect(find.textContaining('Starter kitchen'), findsOneWidget);
    expect(find.byKey(const Key('result-panel')), findsNothing);
  });

  testWidgets('failure names the causal exit and remains editable', (
    tester,
  ) async {
    await _setCompactSurface(tester);
    final session = OneFlipAheadSession(initialSeed: 101);
    addTearDown(session.dispose);
    await tester.pumpWidget(
      OneFlipAheadApp(session: session, playbackInterval: Duration.zero),
    );
    await _pumpFrames(tester);
    final secondMeal = KitchenMenu.forLevel(session.level)
        .dishFor('circle-2')
        .label;

    await tester.ensureVisible(find.byKey(const Key('run-plan')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('run-plan')));
    await _pumpFrames(tester);
    expect(find.text('WRONG TABLE'), findsOneWidget);
    expect(find.textContaining('$secondMeal reached Table 1'), findsOneWidget);
    expect(find.byIcon(Icons.table_restaurant_outlined), findsWidgets);

    session.scrubTo(2);
    await tester.pump();
    expect(find.textContaining('BELL 2'), findsOneWidget);
    await tester.ensureVisible(find.byKey(const Key('edit-plan')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('edit-plan')));
    await tester.pump();
    expect(find.byKey(const Key('result-panel')), findsNothing);
    expect(find.byKey(const Key('run-plan')), findsOneWidget);
  });

  testWidgets('small screen and enlarged text remain scrollable', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 568);
    tester.platformDispatcher.textScaleFactorTestValue = 1.4;
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final session = OneFlipAheadSession(initialSeed: 101);
    addTearDown(session.dispose);

    await tester.pumpWidget(OneFlipAheadApp(session: session));
    await _pumpFrames(tester);

    expect(find.byKey(const Key('prototype-scroll')), findsOneWidget);
    await tester.drag(
      find.byKey(const Key('prototype-scroll')),
      const Offset(0, -300),
    );
    await _pumpFrames(tester);
    expect(find.byKey(const Key('one-flip-ahead-board')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('backgrounding holds playback until explicit resume', (
    tester,
  ) async {
    await _setCompactSurface(tester);
    final session = OneFlipAheadSession(initialSeed: 101);
    addTearDown(session.dispose);
    await tester.pumpWidget(OneFlipAheadApp(session: session));
    await _pumpFrames(tester);
    await tester.tap(find.byKey(const Key('bell-3')));
    await tester.tap(find.byKey(const Key('turntable-A')));
    await tester.ensureVisible(find.byKey(const Key('run-plan')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('run-plan')));
    await tester.pump(const Duration(milliseconds: 100));

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump();
    expect(session.isPlaybackPaused, isTrue);
    expect(find.byKey(const Key('playback-paused')), findsOneWidget);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    await tester.ensureVisible(find.byKey(const Key('resume-playback')));
    await tester.tap(find.byKey(const Key('resume-playback')));
    await tester.pump(const Duration(milliseconds: 650));
    await tester.pump(const Duration(milliseconds: 650));
    await tester.pump(const Duration(milliseconds: 650));
    expect(find.text('PERFECT SERVICE'), findsOneWidget);
  });
}

Future<void> _setCompactSurface(WidgetTester tester) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(390, 844);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);
}

Future<void> _pumpFrames(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 16));
  await tester.pump(const Duration(milliseconds: 32));
}

final class _FixedSeedSource implements OneFlipAheadSeedSource {
  _FixedSeedSource(this.value);

  final int value;

  @override
  int nextSeed() => value;
}
