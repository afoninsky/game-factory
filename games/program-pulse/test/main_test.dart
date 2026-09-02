import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one_flip_ahead/game/one_flip_ahead_game.dart';
import 'package:one_flip_ahead/game/one_flip_ahead_puzzles.dart';
import 'package:one_flip_ahead/game/one_flip_ahead_rules.dart';
import 'package:one_flip_ahead/game/one_flip_ahead_session.dart';
import 'package:one_flip_ahead/main.dart';
import 'package:one_flip_ahead/ui/one_flip_ahead_screen.dart';

void main() {
  test('failure kinds retain distinct accessible icons', () {
    final icons = PulseFailureKind.values.map(oneFlipAheadFailureIcon).toSet();

    expect(icons, hasLength(PulseFailureKind.values.length));
  });

  testWidgets('is one text-free, non-scrolling playable surface', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await _setSurface(tester, const Size(353, 792));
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
    expect(find.byKey(const Key('one-flip-ahead-board')), findsOneWidget);
    expect(find.byKey(const Key('advance-button')), findsOneWidget);
    expect(find.byType(Scrollable), findsNothing);
    expect(find.byType(Text), findsNothing);
    for (final forbidden in <String>[
      'ONE FLIP AHEAD',
      'SERVE ORDERS',
      'BELL SCHEDULE',
      'PIZZA',
      'RAMEN',
      'TABLE 1',
    ]) {
      expect(find.text(forbidden), findsNothing);
    }
    expect(tester.takeException(), isNull);
    semantics.dispose();
  });

  testWidgets('wordless tutorial demonstrates, asks for a turn, and succeeds', (
    tester,
  ) async {
    await _setSurface(tester, const Size(353, 792));
    final session = OneFlipAheadSession(
      initialSeed: 101,
      seedSource: _FixedSeedSource(200),
    );
    addTearDown(session.dispose);
    await tester.pumpWidget(
      OneFlipAheadApp(session: session, playbackInterval: Duration.zero),
    );
    await _pumpFrames(tester);

    expect(find.byKey(const Key('advance-cue')), findsOneWidget);
    expect(find.byKey(const Key('turntable-A')), findsNothing);
    await _tapAdvance(tester);
    expect(session.visibleBeat, 1);
    expect(find.byKey(const Key('turntable-A')), findsNothing);
    await _tapAdvance(tester);
    expect(session.visibleBeat, 2);
    expect(find.byKey(const Key('turntable-A')), findsOneWidget);
    expect(find.byKey(const Key('turntable-cue')), findsOneWidget);

    await tester.tap(find.byKey(const Key('turntable-A')));
    await tester.pump();
    expect(session.displayedSwitchStates['A'], SwitchState.right);
    expect(find.byKey(const Key('advance-cue')), findsOneWidget);
    await _tapAdvance(tester);

    expect(session.result?.succeeded, isTrue);
    expect(find.byKey(const Key('next-kitchen')), findsOneWidget);
    await _tapAdvance(tester);
    expect(session.level.difficulty, PulseDifficulty.easy);
    expect(session.result, isNull);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a vertical swipe points the turntable toward that branch', (
    tester,
  ) async {
    await _setSurface(tester, const Size(353, 792));
    final session = OneFlipAheadSession(initialSeed: 101);
    addTearDown(session.dispose);
    await tester.pumpWidget(
      OneFlipAheadApp(session: session, playbackInterval: Duration.zero),
    );
    await _pumpFrames(tester);
    await _tapAdvance(tester);
    await _tapAdvance(tester);

    expect(session.displayedSwitchStates['A'], SwitchState.left);
    await tester.fling(
      find.byKey(const Key('turntable-A')),
      const Offset(0, 80),
      500,
    );
    await tester.pump();
    expect(session.displayedSwitchStates['A'], SwitchState.right);
  });

  testWidgets('food movement occupies time instead of teleporting', (
    tester,
  ) async {
    await _setSurface(tester, const Size(353, 792));
    final session = OneFlipAheadSession(initialSeed: 101);
    addTearDown(session.dispose);
    await tester.pumpWidget(
      OneFlipAheadApp(
        session: session,
        playbackInterval: const Duration(milliseconds: 600),
      ),
    );
    await _pumpFrames(tester);

    await tester.tap(find.byKey(const Key('advance-button')));
    await tester.pump(const Duration(milliseconds: 240));
    final gameWidget = tester.widget<GameWidget<OneFlipAheadGame>>(
      find.byKey(const Key('one-flip-ahead-board')),
    );
    final game = gameWidget.game!;
    game.update(.24);
    expect(session.isPlaying, isTrue);
    expect(game.movementActive, isTrue);
    expect(game.movementProgress, inExclusiveRange(0, 1));

    await tester.pump(const Duration(milliseconds: 380));
    expect(session.isPlaying, isFalse);
    expect(session.visibleBeat, 1);
    expect(game.movementActive, isFalse);
  });

  testWidgets('wrong delivery marks, reverses, and restores the decision', (
    tester,
  ) async {
    await _setSurface(tester, const Size(353, 792));
    final session = OneFlipAheadSession(initialSeed: 101);
    addTearDown(session.dispose);
    await tester.pumpWidget(
      OneFlipAheadApp(
        session: session,
        playbackInterval: const Duration(milliseconds: 100),
      ),
    );
    await _pumpFrames(tester);

    await _tapAdvance(tester, settle: const Duration(milliseconds: 110));
    await _tapAdvance(tester, settle: const Duration(milliseconds: 110));
    await _tapAdvance(tester, settle: const Duration(milliseconds: 110));
    expect(session.result?.failure?.kind, PulseFailureKind.wrongExit);
    expect(session.visibleBeat, 3);

    await tester.pump(const Duration(milliseconds: 530));
    expect(session.result?.failure, isNotNull);
    await tester.pump(const Duration(milliseconds: 110));
    expect(session.result, isNull);
    expect(session.visibleBeat, 2);
    expect(find.byKey(const Key('turntable-A')), findsOneWidget);
  });

  testWidgets('small screens and enlarged text fit without scrolling', (
    tester,
  ) async {
    await _setSurface(tester, const Size(320, 568), textScale: 1.4);
    final session = OneFlipAheadSession(initialSeed: 101);
    addTearDown(session.dispose);

    await tester.pumpWidget(OneFlipAheadApp(session: session));
    await _pumpFrames(tester);

    expect(find.byType(Scrollable), findsNothing);
    expect(find.byKey(const Key('one-flip-ahead-board')), findsOneWidget);
    expect(find.byKey(const Key('advance-button')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('compact landscape keeps the board and control on one surface', (
    tester,
  ) async {
    await _setSurface(tester, const Size(792, 353));
    final session = OneFlipAheadSession(initialSeed: 101);
    addTearDown(session.dispose);

    await tester.pumpWidget(OneFlipAheadApp(session: session));
    await _pumpFrames(tester);

    expect(find.byType(Scrollable), findsNothing);
    expect(find.byKey(const Key('one-flip-ahead-board')), findsOneWidget);
    expect(find.byKey(const Key('advance-button')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'backgrounding pauses the active move until the same control resumes',
    (tester) async {
      await _setSurface(tester, const Size(353, 792));
      final session = OneFlipAheadSession(initialSeed: 101);
      addTearDown(session.dispose);
      await tester.pumpWidget(
        OneFlipAheadApp(
          session: session,
          playbackInterval: const Duration(milliseconds: 300),
        ),
      );
      await _pumpFrames(tester);

      await tester.tap(find.byKey(const Key('advance-button')));
      await tester.pump(const Duration(milliseconds: 80));
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pump();
      expect(session.isPlaybackPaused, isTrue);
      await tester.pump(const Duration(milliseconds: 400));
      expect(session.visibleBeat, 1);
      expect(session.isPlaybackPaused, isTrue);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      await tester.tap(find.byKey(const Key('advance-button')));
      await tester.pump(const Duration(milliseconds: 310));
      expect(session.isPlaybackPaused, isFalse);
      expect(session.isPlaying, isFalse);
      expect(session.visibleBeat, 1);
    },
  );
}

Future<void> _setSurface(
  WidgetTester tester,
  Size size, {
  double textScale = 1,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
}

Future<void> _tapAdvance(
  WidgetTester tester, {
  Duration settle = Duration.zero,
}) async {
  await tester.tap(find.byKey(const Key('advance-button')));
  await tester.pump();
  await tester.pump(settle);
  await tester.pump();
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
