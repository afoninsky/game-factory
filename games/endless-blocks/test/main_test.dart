import 'package:endless_blocks/game/signal_loom_session.dart';
import 'package:endless_blocks/game/signal_loom.dart';
import 'package:endless_blocks/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fakes.dart';

void main() {
  testWidgets('teaches the contract before enabling the playable surface', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await _setCompactSurface(tester);

    await tester.pumpWidget(
      EndlessBlocksApp(
        seedSource: FixedSeedSource(11),
        feedback: const SilentLoomFeedback(),
      ),
    );

    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));

    expect(find.text('Place shapes. Clear lines.'), findsOneWidget);
    expect(find.text('Show me the board'), findsOneWidget);
    expect(
      find.bySemanticsLabel(RegExp('Signal Loom game ready')),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const Key('tutorial-done')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));

    expect(find.text('Place shapes. Clear lines.'), findsNothing);
    expect(find.byKey(const Key('signal-loom-game')), findsOneWidget);
    expect(find.byKey(const Key('score-value')), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('makes the controls explicit and keeps a first-move prompt', (
    tester,
  ) async {
    await _setCompactSurface(tester);

    await tester.pumpWidget(
      EndlessBlocksApp(
        seedSource: FixedSeedSource(11),
        feedback: const SilentLoomFeedback(),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));

    expect(
      find.text('Tap a shape below, then tap an empty square on the board.'),
      findsOneWidget,
    );
    expect(
      find.text('You can also drag a shape onto the board.'),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const Key('tutorial-done')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));

    expect(find.byKey(const Key('first-move-guide')), findsOneWidget);
    expect(find.text('Choose a shape below'), findsOneWidget);

    final gameRect = tester.getRect(find.byKey(const Key('signal-loom-game')));
    await tester.tapAt(Offset(gameRect.center.dx, gameRect.bottom - 24));
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.text('Tap an empty square on the board'), findsOneWidget);

    await tester.tapAt(gameRect.center);
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.text('Tap shape → tap board · or drag'), findsOneWidget);
  });

  testWidgets('switches between compact and wide layouts without overflow', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1024, 700);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    await tester.pumpWidget(
      EndlessBlocksApp(
        seedSource: FixedSeedSource(21),
        feedback: const SilentLoomFeedback(),
      ),
    );
    await tester.pump();
    await tester.tap(find.byKey(const Key('tutorial-done')));
    await tester.pump();

    expect(find.byKey(const Key('wide-layout')), findsOneWidget);
    expect(tester.takeException(), isNull);

    tester.view.physicalSize = const Size(390, 844);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));

    expect(find.byKey(const Key('compact-layout')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('restores settings and skips the tutorial after restart', (
    tester,
  ) async {
    await _setCompactSurface(tester);
    await tester.pumpWidget(
      EndlessBlocksApp(
        seedSource: FixedSeedSource(31),
        feedback: const SilentLoomFeedback(),
      ),
    );
    await tester.pump();
    await tester.tap(find.byKey(const Key('tutorial-done')));
    await tester.pump();

    await tester.tap(find.byTooltip('Settings'));
    await tester.pump();
    var soundSetting = tester.widget<SwitchListTile>(
      find.byKey(const Key('sound-setting')),
    );
    expect(soundSetting.value, isTrue);

    await tester.tap(find.byKey(const Key('sound-setting')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('close-settings')));
    await tester.pump();

    await tester.restartAndRestore();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));

    expect(find.text('Place shapes. Clear lines.'), findsNothing);
    await tester.tap(find.byTooltip('Settings'));
    await tester.pump();
    soundSetting = tester.widget<SwitchListTile>(
      find.byKey(const Key('sound-setting')),
    );
    expect(soundSetting.value, isFalse);
  });

  testWidgets('backgrounding pauses the saved round until explicit resume', (
    tester,
  ) async {
    await _setCompactSurface(tester);
    await tester.pumpWidget(
      EndlessBlocksApp(
        seedSource: FixedSeedSource(41),
        feedback: const SilentLoomFeedback(),
      ),
    );
    await tester.pump();
    await tester.tap(find.byKey(const Key('tutorial-done')));
    await tester.pump();

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump();

    expect(find.text('Thread held'), findsOneWidget);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.tap(find.byKey(const Key('resume-game')));
    await tester.pump();

    expect(find.text('Thread held'), findsNothing);
    expect(find.byKey(const Key('signal-loom-game')), findsOneWidget);
  });

  testWidgets('a completed run can replay without restarting the app', (
    tester,
  ) async {
    await _setCompactSurface(tester);
    await tester.pumpWidget(
      EndlessBlocksApp(
        seedSource: FixedSeedSource(51),
        feedback: const SilentLoomFeedback(),
        initialSession: _gameOverSession(),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));

    expect(find.text('The loom is full'), findsOneWidget);
    expect(find.text('Weave again'), findsOneWidget);

    await tester.tap(find.byKey(const Key('replay-game')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));

    expect(find.text('The loom is full'), findsNothing);
    expect(find.byKey(const Key('signal-loom-game')), findsOneWidget);
    expect(find.text('0000'), findsOneWidget);
  });
}

Future<void> _setCompactSurface(WidgetTester tester) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(390, 844);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);
}

String _gameOverSession() {
  final board = List<List<bool>>.generate(
    loomBoardSize,
    (row) =>
        List<bool>.generate(loomBoardSize, (column) => (row + column).isEven),
  );
  return SavedSignalLoomSession(
    run: SignalLoomSnapshot(
      board: board,
      hand: const <String?>['patch', 'patch', 'patch'],
      score: 120,
      bestScore: 120,
      lineCombo: 0,
      contractChain: 0,
      contractHandsRemaining: 2,
      contractTargets: const <LoomCell>[LoomCell(4, 1), LoomCell(4, 7)],
      contractRefreshedThisHand: false,
      moves: 12,
      randomState: 7,
    ),
    tutorialSeen: true,
    soundEnabled: true,
    hapticsEnabled: true,
    guideVersion: SavedSignalLoomSession.currentGuideVersion,
  ).encode();
}
