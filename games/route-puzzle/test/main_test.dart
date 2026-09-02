import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:route_puzzle/game/route_forge.dart';
import 'package:route_puzzle/game/route_forge_session.dart';
import 'package:route_puzzle/main.dart';

import 'support/fakes.dart';

void main() {
  testWidgets('tutorial teaches a real choice and completes on the board', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await _setCompactSurface(tester);
    await tester.pumpWidget(
      RouteForgeApp(
        seedSource: SequenceSeedSource(<int>[23]),
        feedback: RecordingForgeFeedback(),
      ),
    );
    await _pumpFrames(tester);

    expect(find.byKey(const Key('tutorial-diagram')), findsOneWidget);
    expect(
      find.textContaining('The dim corridors show every possible direction'),
      findsNothing,
    );
    expect(
      find.bySemanticsLabel(RegExp('Route Forge game ready')),
      findsOneWidget,
    );
    expect(find.byKey(const Key('puzzle-timer')), findsOneWidget);
    expect(find.text('00:00'), findsOneWidget);

    await tester.tap(find.byKey(const Key('tutorial-start')));
    await _pumpFrames(tester);
    expect(find.textContaining('Choose the straight piece'), findsOneWidget);

    await tester.tap(find.byKey(const Key('rack-token-0')));
    await _pumpFrames(tester);
    final gameRect = tester.getRect(find.byKey(const Key('route-forge-game')));
    await tester.tapAt(gameRect.center);
    await _pumpFrames(tester);

    expect(find.text('Route complete'), findsOneWidget);
    expect(find.byKey(const Key('tutorial-finish')), findsOneWidget);

    await tester.tap(find.byKey(const Key('tutorial-replay')));
    await _pumpFrames(tester);
    expect(find.byKey(const Key('tutorial-diagram')), findsOneWidget);
    expect(find.text('Route complete'), findsNothing);

    await tester.tap(find.byKey(const Key('tutorial-start')));
    await _pumpFrames(tester);
    await tester.tap(find.byKey(const Key('rack-token-0')));
    await _pumpFrames(tester);
    await tester.tapAt(gameRect.center);
    await _pumpFrames(tester);
    expect(find.text('Route complete'), findsOneWidget);

    await tester.tap(find.byKey(const Key('tutorial-finish')));
    await _pumpFrames(tester);

    expect(find.text('Route complete'), findsNothing);
    expect(find.byKey(const Key('route-forge-game')), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('wrong tutorial branch explains failure and remains undoable', (
    tester,
  ) async {
    await _setCompactSurface(tester);
    await tester.pumpWidget(
      RouteForgeApp(
        seedSource: SequenceSeedSource(<int>[29]),
        feedback: RecordingForgeFeedback(),
      ),
    );
    await _pumpFrames(tester);
    await tester.tap(find.byKey(const Key('tutorial-start')));
    await _pumpFrames(tester);

    await tester.tap(find.byKey(const Key('rack-token-1')));
    await _pumpFrames(tester);
    final gameRect = tester.getRect(find.byKey(const Key('route-forge-game')));
    await tester.tapAt(gameRect.center);
    await _pumpFrames(tester);

    expect(find.textContaining('Route incomplete'), findsOneWidget);
    expect(find.byKey(const Key('undo-route')), findsOneWidget);

    await tester.tap(find.byKey(const Key('undo-route')));
    await tester.tap(find.byKey(const Key('rack-token-0')));
    await _pumpFrames(tester);
    await tester.tapAt(gameRect.center);
    await _pumpFrames(tester);

    expect(find.text('Route complete'), findsOneWidget);
  });

  testWidgets('switches between compact and wide layouts without overflow', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1024, 700);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    await tester.pumpWidget(
      RouteForgeApp(
        seedSource: SequenceSeedSource(<int>[31]),
        feedback: RecordingForgeFeedback(),
        initialSession: _completedTutorialSession(),
      ),
    );
    await _pumpFrames(tester);

    expect(find.byKey(const Key('wide-layout')), findsOneWidget);
    expect(tester.takeException(), isNull);

    tester.view.physicalSize = const Size(390, 844);
    await _pumpFrames(tester);

    expect(find.byKey(const Key('compact-layout')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('compact controls remain usable with enlarged text', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 568);
    tester.platformDispatcher.textScaleFactorTestValue = 1.4;
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(
      RouteForgeApp(
        seedSource: SequenceSeedSource(<int>[31, 47]),
        feedback: RecordingForgeFeedback(),
        initialSession: _completedTutorialSession(),
      ),
    );
    await _pumpFrames(tester);

    expect(find.byKey(const Key('compact-layout')), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.byTooltip('Settings'));
    await tester.pump();
    expect(find.text('Field controls'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('help, settings, difficulty, pause, and resume stay connected', (
    tester,
  ) async {
    await _setCompactSurface(tester);
    await tester.pumpWidget(
      RouteForgeApp(
        seedSource: SequenceSeedSource(<int>[31, 47]),
        feedback: RecordingForgeFeedback(),
        initialSession: _completedTutorialSession(),
      ),
    );
    await _pumpFrames(tester);

    await tester.tap(find.byTooltip('Help'));
    await tester.pump();
    expect(find.text('Plan before you spend'), findsOneWidget);
    await tester.tap(find.byKey(const Key('close-help')));
    await tester.pump();

    await tester.tap(find.byTooltip('Settings'));
    await tester.pump();
    expect(find.text('BEST EASY  —'), findsOneWidget);
    expect(
      tester
          .widget<SwitchListTile>(find.byKey(const Key('haptics-setting')))
          .value,
      isTrue,
    );
    await tester.tap(find.byKey(const Key('haptics-setting')));
    await tester.tap(find.byKey(const Key('difficulty-medium')));
    await tester.pump();
    expect(find.text('Normal'), findsOneWidget);
    expect(find.text('BEST NORMAL  —'), findsOneWidget);
    await tester.tap(find.byKey(const Key('close-settings')));
    await tester.pump();

    await tester.tap(find.byTooltip('Pause'));
    await tester.pump();
    expect(find.text('Route held'), findsOneWidget);
    await tester.tap(find.byKey(const Key('resume-game')));
    await tester.pump();
    expect(find.text('Route held'), findsNothing);
    expect(find.byKey(const Key('route-forge-game')), findsOneWidget);
  });

  testWidgets('settings opens the shared privacy policy', (tester) async {
    await _setCompactSurface(tester);
    final privacyPolicyLauncher = RecordingPrivacyPolicyLauncher();
    await tester.pumpWidget(
      RouteForgeApp(
        seedSource: SequenceSeedSource(<int>[31]),
        feedback: RecordingForgeFeedback(),
        privacyPolicyLauncher: privacyPolicyLauncher,
        initialSession: _completedTutorialSession(),
      ),
    );
    await _pumpFrames(tester);

    await tester.tap(find.byTooltip('Settings'));
    await tester.pump();
    expect(find.text('Privacy policy'), findsOneWidget);

    await tester.tap(find.byKey(const Key('privacy-policy-link')));
    await tester.pump();

    expect(privacyPolicyLauncher.openCount, 1);
    expect(find.text('Field controls'), findsOneWidget);
  });

  testWidgets('privacy policy launch failure is recoverable', (tester) async {
    await _setCompactSurface(tester);
    final privacyPolicyLauncher = RecordingPrivacyPolicyLauncher(
      opensSuccessfully: false,
    );
    await tester.pumpWidget(
      RouteForgeApp(
        seedSource: SequenceSeedSource(<int>[31]),
        feedback: RecordingForgeFeedback(),
        privacyPolicyLauncher: privacyPolicyLauncher,
        initialSession: _completedTutorialSession(),
      ),
    );
    await _pumpFrames(tester);

    await tester.tap(find.byTooltip('Settings'));
    await tester.pump();
    await tester.tap(find.byKey(const Key('privacy-policy-link')));
    await tester.pump();

    expect(find.text('Could not open the privacy policy.'), findsOneWidget);
    expect(find.text('Field controls'), findsOneWidget);
  });

  testWidgets('restores settings and pauses when backgrounded', (tester) async {
    await _setCompactSurface(tester);
    await tester.pumpWidget(
      RouteForgeApp(
        seedSource: SequenceSeedSource(<int>[37]),
        feedback: RecordingForgeFeedback(),
        initialSession: _completedTutorialSession(),
      ),
    );
    await _pumpFrames(tester);

    await tester.tap(find.byTooltip('Settings'));
    await tester.pump();
    var sound = tester.widget<SwitchListTile>(
      find.byKey(const Key('sound-setting')),
    );
    expect(sound.value, isTrue);

    await tester.tap(find.byKey(const Key('sound-setting')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('close-settings')));
    await tester.pump();
    await tester.restartAndRestore();
    await _pumpFrames(tester);

    await tester.tap(find.byTooltip('Settings'));
    await tester.pump();
    sound = tester.widget<SwitchListTile>(
      find.byKey(const Key('sound-setting')),
    );
    expect(sound.value, isFalse);
    await tester.tap(find.byKey(const Key('close-settings')));
    await tester.pump();

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump();

    expect(find.text('Route held'), findsOneWidget);
    expect(find.byKey(const Key('resume-game')), findsOneWidget);
  });

  testWidgets('completion popup contains only Done and the requested stats', (
    tester,
  ) async {
    await _setCompactSurface(tester);
    await tester.pumpWidget(
      RouteForgeApp(
        seedSource: SequenceSeedSource(<int>[41]),
        feedback: RecordingForgeFeedback(),
        initialSession: _solvedGeneratedSession(),
      ),
    );
    await _pumpFrames(tester);

    expect(find.text('Done'), findsOneWidget);
    expect(find.byKey(const Key('result-stats-table')), findsOneWidget);
    expect(find.text('Time'), findsOneWidget);
    expect(find.text('Difficulty'), findsOneWidget);
    expect(find.text('Easy'), findsOneWidget);
    expect(find.text('Correction'), findsOneWidget);
    expect(find.text('0'), findsOneWidget);
    expect(find.text('Signal delivered'), findsNothing);
    expect(find.textContaining('Seed '), findsNothing);
    expect(find.textContaining('Clean route'), findsNothing);
    expect(find.textContaining('Solved with'), findsNothing);

    await tester.tap(find.byKey(const Key('replay-puzzle')));
    await _pumpFrames(tester);
    expect(find.text('Done'), findsNothing);
    expect(find.byKey(const Key('route-forge-game')), findsOneWidget);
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

String _completedTutorialSession() {
  final session = RouteForgeSession.restore(
    seedSource: SequenceSeedSource(<int>[19]),
    feedback: const SilentForgeFeedback(),
  );
  session.beginTutorial();
  session.selectToken(0);
  session.placeSelected(const ForgeCell(1, 1));
  session.finishTutorial();
  return session.encode();
}

String _solvedGeneratedSession() {
  final session = RouteForgeSession.restore(
    seedSource: SequenceSeedSource(<int>[41]),
    feedback: const SilentForgeFeedback(),
  );
  session.beginTutorial();
  session.selectToken(0);
  session.placeSelected(const ForgeCell(1, 1));
  session.finishTutorial();

  final path = session.engine.puzzle.certifiedSolution;
  for (var index = 1; index < path.length - 1; index += 1) {
    final cell = path[index];
    final ports = <ForgeDirection>{
      cell.directionTo(path[index - 1]),
      cell.directionTo(path[index + 1]),
    };
    final kind = ports.first.opposite == ports.last
        ? ForgePieceKind.straight
        : ForgePieceKind.corner;
    final tokenIndex =
        List<int>.generate(
          session.engine.puzzle.rack.length,
          (token) => token,
        ).firstWhere(
          (token) =>
              !session.engine.isTokenUsed(token) &&
              session.engine.puzzle.rack[token] == kind,
        );
    session.selectToken(tokenIndex);
    while (!_samePorts(session.engine.pieceForToken(tokenIndex).ports, ports)) {
      session.rotateSelected();
    }
    session.placeSelected(cell);
  }
  return session.encode();
}

bool _samePorts(Set<ForgeDirection> first, Set<ForgeDirection> second) =>
    first.length == second.length && first.containsAll(second);
