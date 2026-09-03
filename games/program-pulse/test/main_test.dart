import 'dart:async';

import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one_flip_ahead/game/one_flip_ahead_cadence.dart';
import 'package:one_flip_ahead/game/one_flip_ahead_game.dart';
import 'package:one_flip_ahead/game/one_flip_ahead_mode.dart';
import 'package:one_flip_ahead/game/one_flip_ahead_puzzles.dart';
import 'package:one_flip_ahead/game/one_flip_ahead_rules.dart';
import 'package:one_flip_ahead/game/one_flip_ahead_session.dart';
import 'package:one_flip_ahead/main.dart';
import 'package:one_flip_ahead/platform/one_flip_ahead_platform.dart';
import 'package:one_flip_ahead/ui/one_flip_ahead_screen.dart';

void main() {
  test('failure kinds retain distinct accessible icons', () {
    final icons = PulseFailureKind.values.map(oneFlipAheadFailureIcon).toSet();

    expect(icons, hasLength(PulseFailureKind.values.length));
  });

  test('difficulty cadence stays aligned to the relaxed 120 BPM grid', () {
    expect(
      OneFlipAheadCadence.forDifficulty(PulseDifficulty.tutorial).decision,
      const Duration(seconds: 6),
    );
    expect(
      OneFlipAheadCadence.forDifficulty(PulseDifficulty.easy).decision,
      const Duration(seconds: 4),
    );
    expect(
      OneFlipAheadCadence.forDifficulty(PulseDifficulty.normal).decision,
      const Duration(milliseconds: 2500),
    );
    expect(
      OneFlipAheadCadence.forDifficulty(PulseDifficulty.hard).decision,
      const Duration(milliseconds: 1500),
    );
    for (final difficulty in PulseDifficulty.values) {
      final cadence = OneFlipAheadCadence.forDifficulty(difficulty);
      expect(cadence.movement, const Duration(seconds: 1));
      expect(cadence.failureReturn, const Duration(milliseconds: 1500));
    }
  });

  test('delivery conveyor contains only meals waiting to launch', () {
    final session = OneFlipAheadSession(initialSeed: 101);
    addTearDown(session.dispose);

    expect(oneFlipAheadQueuedPulseIds(session), <String>['circle-2']);
    expect(session.startStep(), isTrue);
    session.completeStep();
    expect(oneFlipAheadQueuedPulseIds(session), <String>['circle-2']);
    expect(session.startStep(), isTrue);
    session.completeStep();
    expect(oneFlipAheadQueuedPulseIds(session), isEmpty);
  });

  test('preferences migrate missing mode to Arcade and persist Step', () {
    final migrated = OneFlipAheadPreferences.fromMap(<Object?, Object?>{
      'difficulty': 'normal',
      'musicEnabled': false,
    });
    expect(migrated.mode, OneFlipAheadMode.arcade);
    expect(migrated.difficulty, PulseDifficulty.normal);

    final step = migrated.copyWith(mode: OneFlipAheadMode.step);
    expect(step.toMap()['mode'], 'step');
    expect(step.musicEnabled, isFalse);
  });

  test(
    'system leaderboard request carries an exact mode and difficulty',
    () async {
      const channel = MethodChannel('games_factory/one_flip_ahead');
      MethodCall? observed;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
            observed = call;
            return <int>[700, 450];
          });
      addTearDown(
        () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, null),
      );

      final scores = await const SystemOneFlipAheadPlatform().recordScore(
        score: 450,
        mode: OneFlipAheadMode.step,
        difficulty: PulseDifficulty.hard,
      );

      expect(scores, <int>[700, 450]);
      expect(observed?.method, 'recordScore');
      expect(observed?.arguments, <String, Object>{
        'score': 450,
        'mode': 'step',
        'difficulty': 'hard',
      });
    },
  );

  testWidgets('start screen exposes only the three primary choices', (
    tester,
  ) async {
    await _setSurface(tester, const Size(353, 792));
    await tester.pumpWidget(
      const OneFlipAheadApp(platform: SilentOneFlipAheadPlatform()),
    );
    await _pumpFrames(tester);

    expect(find.byKey(const Key('game-title')), findsOneWidget);
    expect(find.byKey(const Key('play-button')), findsOneWidget);
    expect(find.byKey(const Key('difficulty-button')), findsOneWidget);
    expect(find.byKey(const Key('settings-button')), findsOneWidget);
    expect(find.byType(FilledButton), findsNWidgets(3));
    for (final key in <Key>[
      const Key('play-button'),
      const Key('difficulty-button'),
      const Key('settings-button'),
    ]) {
      expect(
        find.descendant(of: find.byKey(key), matching: find.byType(Icon)),
        findsNothing,
      );
    }
    final centers = <Offset>[
      tester.getCenter(find.byKey(const Key('play-button'))),
      tester.getCenter(find.byKey(const Key('difficulty-button'))),
      tester.getCenter(find.byKey(const Key('settings-button'))),
    ];
    expect(centers.map((center) => center.dx).toSet(), hasLength(1));
    expect(
      find.bySemanticsLabel(RegExp('One Flip Ahead game ready')),
      findsOneWidget,
    );
    expect(find.text('PLAY'), findsOneWidget);
    expect(find.text('DIFFICULTY'), findsOneWidget);
    expect(find.text('SETTINGS'), findsOneWidget);
    expect(find.byType(Scrollable), findsNothing);
    expect(find.byKey(const Key('one-flip-ahead-board')), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('late preference load cannot replace a freshly selected mode', (
    tester,
  ) async {
    await _setSurface(tester, const Size(353, 792));
    final platform = _DelayedPreferencesPlatform();
    await tester.pumpWidget(OneFlipAheadApp(platform: platform));
    await tester.pump();

    await tester.tap(find.byKey(const Key('difficulty-button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('mode-step')));
    await tester.pump();
    expect(platform.savedPreferences.single.mode, OneFlipAheadMode.step);

    platform.completeLoad(
      const OneFlipAheadPreferences(mode: OneFlipAheadMode.arcade),
    );
    await tester.pump();
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('play-button')));
    await tester.pump();

    expect(find.byKey(const Key('service-bell')), findsOneWidget);
    expect(find.byKey(const Key('service-beat')), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('an active run keeps its launch mode during a late load', (
    tester,
  ) async {
    await _setSurface(tester, const Size(353, 792));
    final platform = _DelayedPreferencesPlatform();
    await tester.pumpWidget(OneFlipAheadApp(platform: platform));
    await tester.pump();
    await tester.tap(find.byKey(const Key('play-button')));
    await tester.pump();

    expect(find.byKey(const Key('service-beat')), findsOneWidget);
    platform.completeLoad(
      const OneFlipAheadPreferences(mode: OneFlipAheadMode.step),
    );
    await tester.pump();

    expect(find.byKey(const Key('service-beat')), findsOneWidget);
    expect(find.byKey(const Key('service-bell')), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('automatic beat replaces the bottom advance control', (
    tester,
  ) async {
    await _setSurface(tester, const Size(353, 792));
    final session = OneFlipAheadSession(initialSeed: 101);
    final platform = _RecordingPlatform();
    addTearDown(session.dispose);
    await tester.pumpWidget(
      OneFlipAheadApp(
        session: session,
        cycleInterval: const Duration(milliseconds: 100),
        platform: platform,
      ),
    );
    await _pumpFrames(tester);

    await tester.tap(find.byKey(const Key('play-button')));
    await tester.pump();
    expect(find.byKey(const Key('one-flip-ahead-board')), findsOneWidget);
    expect(find.byKey(const Key('service-beat')), findsOneWidget);
    expect(find.byKey(const Key('advance-button')), findsNothing);

    await tester.pump(const Duration(milliseconds: 70));
    expect(session.visibleBeat, 1);
    expect(session.isPlaying, isTrue);
    final gameWidget = tester.widget<GameWidget<OneFlipAheadGame>>(
      find.byKey(const Key('one-flip-ahead-board')),
    );
    expect(gameWidget.game?.movementActive, isTrue);
    await tester.pump(const Duration(milliseconds: 40));
    expect(session.isPlaying, isFalse);

    await tester.pump(const Duration(milliseconds: 110));
    expect(session.visibleBeat, 2);
    expect(find.byKey(const Key('turntable-A')), findsOneWidget);
    expect(find.byKey(const Key('turntable-cue')), findsOneWidget);
    await tester.tap(find.byKey(const Key('turntable-A')));
    await tester.pump();
    expect(session.displayedSwitchStates['A'], SwitchState.right);

    await tester.pump(const Duration(milliseconds: 110));
    expect(session.result?.succeeded, isTrue);
    expect(session.score, 225);
    expect(
      platform.events,
      containsAll(<KitchenFeedbackEvent>[
        KitchenFeedbackEvent.prep,
        KitchenFeedbackEvent.move,
        KitchenFeedbackEvent.rotate,
        KitchenFeedbackEvent.success,
      ]),
    );
    expect(platform.musicStarts, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Step waits for one bell edge and locks every gameplay input', (
    tester,
  ) async {
    await _setSurface(tester, const Size(353, 792));
    final session = OneFlipAheadSession(
      initialDifficulty: PulseDifficulty.hard,
      preferredDifficulty: PulseDifficulty.hard,
      initialSeed: 400,
    );
    final platform = _RecordingPlatform(
      initialPreferences: const OneFlipAheadPreferences(
        mode: OneFlipAheadMode.step,
        difficulty: PulseDifficulty.hard,
      ),
    );
    addTearDown(session.dispose);
    await tester.pumpWidget(
      OneFlipAheadApp(
        session: session,
        cycleInterval: const Duration(milliseconds: 100),
        platform: platform,
      ),
    );
    await _pumpFrames(tester);
    await tester.tap(find.byKey(const Key('play-button')));
    await tester.pump();

    expect(find.byKey(const Key('service-bell')), findsOneWidget);
    expect(find.byKey(const Key('service-beat')), findsNothing);
    expect(
      find.bySemanticsLabel(RegExp('Service bell. Tap to move every active')),
      findsOneWidget,
    );
    expect(
      find.bySemanticsLabel(
        RegExp('Ring the service bell to move every active dish'),
      ),
      findsOneWidget,
    );
    expect(
      find.bySemanticsLabel(RegExp('ring closes|Next movement approaching')),
      findsNothing,
    );
    await tester.pump(const Duration(seconds: 5));
    expect(session.visibleBeat, 0);
    expect(
      platform.events.where((event) => event == KitchenFeedbackEvent.prep),
      isEmpty,
    );

    await tester.tap(find.byKey(const Key('service-bell')));
    await tester.tap(find.byKey(const Key('service-bell')));
    expect(session.visibleBeat, 1);
    expect(session.stepsThisKitchen, 1);
    await tester.pump(const Duration(milliseconds: 40));
    expect(session.isPlaying, isFalse);
    expect(find.byKey(const Key('turntable-A')), findsOneWidget);

    final initialState = session.displayedSwitchStates['A'];
    await tester.tap(find.byKey(const Key('turntable-A')));
    await tester.pump();
    expect(session.displayedSwitchStates['A'], isNot(initialState));
    await tester.fling(
      find.byKey(const Key('turntable-A')),
      const Offset(0, 80),
      500,
    );
    await tester.pump();
    expect(session.displayedSwitchStates['A'], initialState);

    final stateBeforeMove = session.displayedSwitchStates['A'];
    final changesBeforeMove = session.switchChangesThisKitchen;
    await tester.tap(find.byKey(const Key('service-bell')));
    expect(session.visibleSnapshot?.moves, hasLength(3));
    await tester.tap(find.byKey(const Key('turntable-A')));
    expect(session.displayedSwitchStates['A'], stateBeforeMove);
    expect(session.switchChangesThisKitchen, changesBeforeMove);
    expect(session.stepsThisKitchen, 2);
    expect(
      platform.events.where((event) => event == KitchenFeedbackEvent.bell),
      hasLength(2),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('Step tutorial cues the bell then the actionable turntable', (
    tester,
  ) async {
    await _setSurface(tester, const Size(353, 792));
    final session = OneFlipAheadSession(initialSeed: 101);
    final platform = _RecordingPlatform(
      initialPreferences: const OneFlipAheadPreferences(
        mode: OneFlipAheadMode.step,
      ),
    );
    addTearDown(session.dispose);
    await tester.pumpWidget(
      OneFlipAheadApp(
        session: session,
        cycleInterval: const Duration(milliseconds: 100),
        platform: platform,
      ),
    );
    await _pumpFrames(tester);
    await tester.tap(find.byKey(const Key('play-button')));
    await tester.pump();
    expect(find.byKey(const Key('service-bell-cue')), findsOneWidget);

    for (var step = 0; step < 2; step += 1) {
      await tester.tap(find.byKey(const Key('service-bell')));
      await tester.pump(const Duration(milliseconds: 40));
    }
    expect(find.byKey(const Key('turntable-A')), findsOneWidget);
    expect(find.byKey(const Key('turntable-cue')), findsOneWidget);

    await tester.tap(find.byKey(const Key('service-bell')));
    await tester.pump(const Duration(milliseconds: 40));
    expect(session.result?.failure?.kind, PulseFailureKind.wrongExit);
    expect(session.platesRemaining, 5);
  });

  testWidgets('tutorial failure returns to the trash without losing a plate', (
    tester,
  ) async {
    await _setSurface(tester, const Size(353, 792));
    final session = OneFlipAheadSession(initialSeed: 101);
    addTearDown(session.dispose);
    await tester.pumpWidget(
      OneFlipAheadApp(
        session: session,
        cycleInterval: const Duration(milliseconds: 100),
        platform: const SilentOneFlipAheadPlatform(),
      ),
    );
    await _pumpFrames(tester);
    await tester.tap(find.byKey(const Key('play-button')));
    await tester.pump();

    await tester.pump(const Duration(milliseconds: 330));
    expect(session.result?.failure?.kind, PulseFailureKind.wrongExit);
    expect(session.platesRemaining, 5);
    final gameWidget = tester.widget<GameWidget<OneFlipAheadGame>>(
      find.byKey(const Key('one-flip-ahead-board')),
    );
    expect(gameWidget.game?.returnActive, isTrue);

    await tester.pump(const Duration(milliseconds: 1550));
    expect(session.result, isNull);
    expect(session.visibleBeat, 2);
    expect(find.byKey(const Key('turntable-A')), findsOneWidget);
  });

  testWidgets('swipe explicitly points the active turntable', (tester) async {
    await _setSurface(tester, const Size(353, 792));
    final session = OneFlipAheadSession(initialSeed: 101);
    addTearDown(session.dispose);
    await tester.pumpWidget(
      OneFlipAheadApp(
        session: session,
        cycleInterval: const Duration(milliseconds: 300),
        platform: const SilentOneFlipAheadPlatform(),
      ),
    );
    await _pumpFrames(tester);
    await tester.tap(find.byKey(const Key('play-button')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 620));

    expect(session.displayedSwitchStates['A'], SwitchState.left);
    await tester.fling(
      find.byKey(const Key('turntable-A')),
      const Offset(0, 80),
      500,
    );
    await tester.pump();
    expect(session.displayedSwitchStates['A'], SwitchState.right);
  });

  testWidgets('settings independently persist music sound and haptics', (
    tester,
  ) async {
    await _setSurface(tester, const Size(353, 792));
    final platform = _RecordingPlatform();
    await tester.pumpWidget(OneFlipAheadApp(platform: platform));
    await _pumpFrames(tester);

    await tester.tap(find.byKey(const Key('settings-button')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byKey(const Key('music-setting')), findsOneWidget);
    expect(find.byKey(const Key('sound-setting')), findsOneWidget);
    expect(find.byKey(const Key('haptics-setting')), findsOneWidget);

    await tester.tap(find.byKey(const Key('music-setting')));
    await tester.pump();
    expect(platform.savedPreferences.last.musicEnabled, isFalse);
    expect(platform.savedPreferences.last.soundEnabled, isTrue);
    expect(platform.savedPreferences.last.hapticsEnabled, isTrue);
  });

  testWidgets('difficulty selection changes the next shift profile', (
    tester,
  ) async {
    await _setSurface(tester, const Size(353, 792));
    final platform = _RecordingPlatform();
    await tester.pumpWidget(OneFlipAheadApp(platform: platform));
    await _pumpFrames(tester);

    await tester.tap(find.byKey(const Key('difficulty-button')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('ARCADE'), findsOneWidget);
    expect(find.text('STEP'), findsOneWidget);
    expect(
      find.text('Dishes advance automatically with the musical beat.'),
      findsOneWidget,
    );
    await tester.tap(find.byKey(const Key('mode-step')));
    await tester.pump();
    expect(platform.savedPreferences.last.mode, OneFlipAheadMode.step);
    await tester.ensureVisible(find.byKey(const Key('difficulty-hard')));
    await tester.tap(find.byKey(const Key('difficulty-hard')));
    await tester.pump();

    expect(
      find.descendant(
        of: find.byKey(const Key('difficulty-button')),
        matching: find.text('DIFFICULTY'),
      ),
      findsOneWidget,
    );
    expect(platform.savedPreferences.last.difficulty, PulseDifficulty.hard);
    expect(platform.savedPreferences.last.mode, OneFlipAheadMode.step);
  });

  testWidgets('shift over records and displays the persistent top scores', (
    tester,
  ) async {
    await _setSurface(tester, const Size(353, 792));
    final session = OneFlipAheadSession(
      initialDifficulty: PulseDifficulty.easy,
      preferredDifficulty: PulseDifficulty.easy,
      initialSeed: 200,
    );
    _reduceToOnePlate(session);
    final platform = _RecordingPlatform(initialScores: <int>[900, 600, 300]);
    addTearDown(session.dispose);

    await tester.pumpWidget(
      OneFlipAheadApp(
        session: session,
        cycleInterval: const Duration(milliseconds: 100),
        platform: platform,
      ),
    );
    await _pumpFrames(tester);
    await tester.tap(find.byKey(const Key('play-button')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 110));
    expect(session.isGameOver, isTrue);
    await tester.pump(const Duration(milliseconds: 1550));
    await tester.pump();

    expect(find.byKey(const Key('top-scores')), findsOneWidget);
    expect(platform.recordedScores, <int>[session.score]);
    expect(platform.recordedScoreScopes, <String>['arcade:easy']);
    expect(find.bySemanticsLabel(RegExp('Top scores:')), findsOneWidget);
    expect(find.text('ARCADE · RELAXED'), findsOneWidget);
    expect(find.byKey(const Key('again-button')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Step game over reads only its mode and difficulty leaderboard', (
    tester,
  ) async {
    await _setSurface(tester, const Size(320, 568), textScale: 1.4);
    final session = OneFlipAheadSession(
      initialDifficulty: PulseDifficulty.easy,
      preferredDifficulty: PulseDifficulty.easy,
      initialSeed: 200,
    );
    _reduceToOnePlate(session);
    final platform = _RecordingPlatform(
      initialScores: <int>[9999],
      initialPreferences: const OneFlipAheadPreferences(
        mode: OneFlipAheadMode.step,
      ),
    );
    addTearDown(session.dispose);

    await tester.pumpWidget(
      OneFlipAheadApp(
        session: session,
        cycleInterval: const Duration(milliseconds: 100),
        platform: platform,
      ),
    );
    await _pumpFrames(tester);
    await tester.tap(find.byKey(const Key('play-button')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('service-bell')));
    await tester.pump(const Duration(milliseconds: 40));
    expect(session.isGameOver, isTrue);
    await tester.pump(const Duration(milliseconds: 1550));
    await tester.pump();

    expect(platform.recordedScoreScopes, <String>['step:easy']);
    expect(find.text('STEP · RELAXED'), findsOneWidget);
    expect(find.text('9999'), findsNothing);
    expect(find.byKey(const Key('top-scores')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('small screen and enlarged text remain non-scrolling', (
    tester,
  ) async {
    await _setSurface(tester, const Size(320, 568), textScale: 1.4);
    final platform = _RecordingPlatform(
      initialPreferences: const OneFlipAheadPreferences(
        mode: OneFlipAheadMode.step,
      ),
    );
    await tester.pumpWidget(OneFlipAheadApp(platform: platform));
    await _pumpFrames(tester);
    expect(find.byType(Scrollable), findsNothing);
    expect(tester.takeException(), isNull);

    await tester.tap(find.byKey(const Key('difficulty-button')));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byKey(const Key('mode-step')), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.tapAt(const Offset(5, 5));
    await tester.pump(const Duration(milliseconds: 400));

    await tester.tap(find.byKey(const Key('play-button')));
    await tester.pump();
    expect(find.byKey(const Key('one-flip-ahead-board')), findsOneWidget);
    expect(find.byKey(const Key('service-bell')), findsOneWidget);
    expect(find.byKey(const Key('service-beat')), findsNothing);
    expect(find.byType(Scrollable), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('backgrounding freezes the beat behind an explicit pause', (
    tester,
  ) async {
    await _setSurface(tester, const Size(353, 792));
    final session = OneFlipAheadSession(initialSeed: 101);
    addTearDown(session.dispose);
    await tester.pumpWidget(
      OneFlipAheadApp(
        session: session,
        cycleInterval: const Duration(milliseconds: 300),
        platform: const SilentOneFlipAheadPlatform(),
      ),
    );
    await _pumpFrames(tester);
    await tester.tap(find.byKey(const Key('play-button')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump();
    expect(find.byKey(const Key('resume-button')), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 500));
    expect(session.visibleBeat, 0);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    expect(session.visibleBeat, 0);
    await tester.tap(find.byKey(const Key('resume-button')));
    await tester.pump(const Duration(milliseconds: 260));
    expect(session.visibleBeat, 1);
  });

  testWidgets('Step pause and resume never schedules an automatic move', (
    tester,
  ) async {
    await _setSurface(tester, const Size(353, 792));
    final session = OneFlipAheadSession(initialSeed: 101);
    final platform = _RecordingPlatform(
      initialPreferences: const OneFlipAheadPreferences(
        mode: OneFlipAheadMode.step,
      ),
    );
    addTearDown(session.dispose);
    await tester.pumpWidget(
      OneFlipAheadApp(
        session: session,
        cycleInterval: const Duration(milliseconds: 100),
        platform: platform,
      ),
    );
    await _pumpFrames(tester);
    await tester.tap(find.byKey(const Key('play-button')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('pause-button')));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(session.visibleBeat, 0);
    await tester.tap(find.byKey(const Key('resume-button')));
    await tester.pump(const Duration(seconds: 1));
    expect(session.visibleBeat, 0);
    expect(find.byKey(const Key('service-bell')), findsOneWidget);
  });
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

Future<void> _pumpFrames(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 16));
  await tester.pump(const Duration(milliseconds: 32));
}

void _reduceToOnePlate(OneFlipAheadSession session) {
  while (session.platesRemaining > 1) {
    while (session.result == null) {
      expect(session.startStep(), isTrue);
      session.completeStep();
    }
    expect(session.result?.failure, isNotNull);
    session.recoverFailure();
  }
}

final class _RecordingPlatform implements OneFlipAheadPlatform {
  _RecordingPlatform({
    List<int> initialScores = const <int>[],
    this.initialPreferences = const OneFlipAheadPreferences(),
  }) : _scoresByScope = <String, List<int>>{
         'arcade:easy': <int>[...initialScores],
       };

  final OneFlipAheadPreferences initialPreferences;
  final List<KitchenFeedbackEvent> events = <KitchenFeedbackEvent>[];
  final List<OneFlipAheadPreferences> savedPreferences =
      <OneFlipAheadPreferences>[];
  int musicStarts = 0;
  final List<int> recordedScores = <int>[];
  final List<String> recordedScoreScopes = <String>[];
  final Map<String, List<int>> _scoresByScope;

  @override
  Future<OneFlipAheadPreferences> loadPreferences() async => initialPreferences;

  @override
  Future<void> savePreferences(OneFlipAheadPreferences preferences) async {
    savedPreferences.add(preferences);
  }

  @override
  Future<List<int>> recordScore({
    required int score,
    required OneFlipAheadMode mode,
    required PulseDifficulty difficulty,
  }) async {
    recordedScores.add(score);
    final scope = '${mode.name}:${difficulty.name}';
    recordedScoreScopes.add(scope);
    final scores = _scoresByScope.putIfAbsent(scope, () => <int>[]);
    scores.add(score);
    scores.sort((a, b) => b.compareTo(a));
    return List<int>.unmodifiable(scores.take(5));
  }

  @override
  Future<void> startMusic({
    required bool enabled,
    required double intensity,
  }) async {
    if (enabled) musicStarts += 1;
  }

  @override
  Future<void> setMusic({
    required bool enabled,
    required double intensity,
  }) async {}

  @override
  Future<void> pauseMusic() async {}

  @override
  Future<void> resumeMusic() async {}

  @override
  Future<void> stopMusic() async {}

  @override
  void play(
    KitchenFeedbackEvent event, {
    required bool soundEnabled,
    required bool hapticsEnabled,
    int variation = 0,
  }) {
    events.add(event);
  }
}

final class _DelayedPreferencesPlatform extends _RecordingPlatform {
  final Completer<OneFlipAheadPreferences> _preferences =
      Completer<OneFlipAheadPreferences>();

  @override
  Future<OneFlipAheadPreferences> loadPreferences() => _preferences.future;

  void completeLoad(OneFlipAheadPreferences preferences) {
    _preferences.complete(preferences);
  }
}
