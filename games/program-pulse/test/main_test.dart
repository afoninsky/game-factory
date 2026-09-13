import 'dart:async';
import 'dart:io';

import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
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
import 'package:one_flip_ahead/ui/kitchen_food.dart';
import 'package:one_flip_ahead/ui/one_flip_ahead_screen.dart';

void main() {
  test('app mounting does not wait for Android system UI configuration', () {
    final configuration = Completer<void>();
    final events = <String>[];

    startOneFlipAhead(
      mountApp: () => events.add('mounted'),
      configureSystemUi: () {
        events.add('system-ui');
        return configuration.future;
      },
    );

    expect(events, <String>['mounted', 'system-ui']);
    configuration.complete();
  });

  test('Android day and night launch themes use the branded surface', () {
    for (final path in <String>[
      'android/app/src/main/res/values/styles.xml',
      'android/app/src/main/res/values-night/styles.xml',
    ]) {
      expect(
        File(path).readAsStringSync(),
        contains(
          '<item name="android:windowBackground">'
          '@drawable/launch_background</item>',
        ),
      );
    }
    for (final path in <String>[
      'android/app/src/main/res/drawable/launch_background.xml',
      'android/app/src/main/res/drawable-v21/launch_background.xml',
    ]) {
      final launchSurface = File(path).readAsStringSync();
      expect(launchSurface, contains('@color/kitchen_launcher_background'));
      expect(launchSurface, contains('@drawable/kitchen_launcher'));
    }
  });

  test('failure kinds retain distinct accessible icons', () {
    final icons = PulseFailureKind.values.map(oneFlipAheadFailureIcon).toSet();
    final titles = PulseFailureKind.values
        .map(oneFlipAheadFailureTitle)
        .toSet();
    final details = PulseFailureKind.values
        .map(oneFlipAheadFailureDetail)
        .toSet();

    expect(icons, hasLength(PulseFailureKind.values.length));
    expect(titles, hasLength(PulseFailureKind.values.length));
    expect(details, hasLength(PulseFailureKind.values.length));
  });

  testWidgets('food sprite renders only the selected sheet quadrant', (
    tester,
  ) async {
    await _setSurface(tester, const Size(160, 160));

    final burger = await _renderFoodSprite(tester, KitchenDish.burger);
    final fish = await _renderFoodSprite(tester, KitchenDish.fish);

    expect(burger, isNot(orderedEquals(fish)));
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

  test('Arcade cadence accelerates in imperceptible bounded increments', () {
    expect(oneFlipAheadArcadeSpeedFactor(0), 1);
    expect(
      oneFlipAheadArcadeSpeedFactor(2),
      lessThan(oneFlipAheadArcadeSpeedFactor(1)),
    );
    expect(oneFlipAheadArcadeSpeedFactor(1000), .72);

    final accelerated = OneFlipAheadCadence.forDifficulty(
      PulseDifficulty.easy,
      speedFactor: oneFlipAheadArcadeSpeedFactor(1),
    );
    expect(accelerated.decision, const Duration(milliseconds: 3980));
    expect(accelerated.movement, const Duration(milliseconds: 995));
  });

  test('delivery conveyor contains only meals waiting to launch', () {
    final session = OneFlipAheadSession(initialSeed: 101);
    addTearDown(session.dispose);

    expect(oneFlipAheadQueuedPulseIds(session), <String>[
      'circle-2',
      'triangle-1',
    ]);
    expect(session.startStep(), isTrue);
    session.completeStep();
    expect(oneFlipAheadQueuedPulseIds(session), <String>['circle-2']);
    expect(session.startStep(), isTrue);
    session.completeStep();
    expect(oneFlipAheadQueuedPulseIds(session), isEmpty);
  });

  test('a due dish travels from the top belt into its source feeder', () {
    final session = OneFlipAheadSession(initialSeed: 101);
    addTearDown(session.dispose);
    const size = Size(353, 792);
    final pulse = session.level.puzzle.pulses.first;

    final start = oneFlipAheadQueuedDishPosition(
      session,
      pulse,
      size,
      serviceProgress: 0,
      topInset: 24,
      laneIndex: 0,
      laneCount: 1,
    );
    final end = oneFlipAheadQueuedDishPosition(
      session,
      pulse,
      size,
      serviceProgress: 1,
      topInset: 24,
      laneIndex: 0,
      laneCount: 1,
    );
    final source = oneFlipAheadNodeOffset(
      session.level.nodePositions[pulse.sourceId]!,
      size,
      topInset: 24,
    );

    expect(start.dy, lessThan(end.dy));
    expect(end.dx, closeTo(source.dx, .001));
    expect(end.dy, closeTo(source.dy, .001));
  });

  test('a queued dish stays at its feeder when movement begins', () {
    final session = OneFlipAheadSession(initialSeed: 101);
    addTearDown(session.dispose);
    const size = Size(353, 792);
    final pulse = session.level.puzzle.pulses.first;
    final beforeMovement = oneFlipAheadQueuedDishPosition(
      session,
      pulse,
      size,
      serviceProgress: 1,
      topInset: 24,
      laneIndex: 0,
      laneCount: 1,
    );

    expect(session.startStep(), isTrue);
    final duringMovement = oneFlipAheadQueuedDishPosition(
      session,
      pulse,
      size,
      serviceProgress: 1,
      topInset: 24,
      laneIndex: 0,
      laneCount: 1,
    );

    expect(duringMovement, beforeMovement);
  });

  test('a later dish stays on the belt across movement boundaries', () {
    final session = OneFlipAheadSession(initialSeed: 101);
    final game = OneFlipAheadGame(session: session)..safeTopInset = 24;
    addTearDown(session.dispose);
    const size = Size(353, 792);
    final laterPulse = session.level.puzzle.pulses.singleWhere(
      (pulse) => pulse.launchBeat == 2,
    );
    game.setServiceProgress(1);
    final beforeMovement = game.queuedDishPosition(
      laterPulse,
      size,
      laneIndex: 0,
      laneCount: 1,
    );

    expect(session.startStep(), isTrue);
    game.beginMovement(duration: const Duration(seconds: 1));
    final duringMovement = game.queuedDishPosition(
      laterPulse,
      size,
      laneIndex: 0,
      laneCount: 1,
    );
    game.beginFailureReturn(duration: const Duration(seconds: 1));
    final duringReturn = game.queuedDishPosition(
      laterPulse,
      size,
      laneIndex: 0,
      laneCount: 1,
    );

    expect(duringMovement, beforeMovement);
    expect(duringReturn, beforeMovement);
  });

  test('trash sits below the left delivery conveyor', () {
    const size = Size(353, 792);
    final mouth = oneFlipAheadTrashMouth(size);

    expect(mouth.dx, lessThan(oneFlipAheadQueueWidth(size)));
    expect(mouth.dy, greaterThan(size.height * .8));
  });

  test('all table targets clear the HUD and screen edge on small phones', () {
    const size = Size(320, 568);
    const scale = 320 / 353;
    for (final difficulty in PulseDifficulty.values) {
      final level = const OneFlipAheadPuzzleFactory().generate(difficulty, 200);
      for (final node in level.puzzle.nodes.values.whereType<ExitNode>()) {
        final center = oneFlipAheadNodeOffset(
          level.nodePositions[node.id]!,
          size,
          topInset: 24,
        );
        final meals = level.puzzle.pulses
            .where((pulse) => pulse.targetExitId == node.id)
            .length;
        final tableHeight = meals <= 1 ? 76.0 : meals * 48.0 + 16;
        expect(center.dx + 53 * scale, lessThan(size.width));
        expect(center.dy - tableHeight * scale / 2, greaterThan(88));
        expect(center.dy + tableHeight * scale / 2, lessThan(size.height - 60));
      }
    }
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
    expect(find.bySemanticsLabel('Burger'), findsOneWidget);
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

    await _startGame(tester, OneFlipAheadMode.step);
    expect(platform.savedPreferences.single.mode, OneFlipAheadMode.step);

    platform.completeLoad(
      const OneFlipAheadPreferences(mode: OneFlipAheadMode.arcade),
    );
    await tester.pump();

    expect(find.byKey(const Key('service-bell')), findsOneWidget);
    expect(find.byKey(const Key('service-beat')), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('mode cards keep equal readable bounds at large text', (
    tester,
  ) async {
    await _setSurface(tester, const Size(320, 568), textScale: 1.4);
    await tester.pumpWidget(
      const OneFlipAheadApp(platform: SilentOneFlipAheadPlatform()),
    );
    await _pumpFrames(tester);
    await tester.tap(find.byKey(const Key('play-button')));
    await tester.pump();
    final arcade = tester.getSize(find.byKey(const Key('mode-arcade')));
    final step = tester.getSize(find.byKey(const Key('mode-step')));
    expect(find.text('Arcade — timed'), findsOneWidget);
    expect(find.text('Step — relaxed'), findsOneWidget);
    expect(arcade, step);
    expect(step.width, greaterThanOrEqualTo(280));
    expect(tester.takeException(), isNull);
  });

  for (final size in <Size>[const Size(320, 568), const Size(800, 360)]) {
    testWidgets('menus remain reachable at $size with double text', (
      tester,
    ) async {
      await _setSurface(tester, size, textScale: 2);
      await tester.pumpWidget(
        const OneFlipAheadApp(platform: SilentOneFlipAheadPlatform()),
      );
      await _pumpFrames(tester);
      await tester.ensureVisible(find.byKey(const Key('settings-button')));
      await tester.tap(find.byKey(const Key('settings-button')));
      await tester.pump();
      await tester.ensureVisible(find.byKey(const Key('haptics-setting')));
      await tester.tap(find.byKey(const Key('haptics-setting')));
      await tester.pump();
      expect(tester.takeException(), isNull);
      await tester.tap(find.byKey(const Key('menu-back-button')));
      await tester.pump();
      await tester.ensureVisible(find.byKey(const Key('play-button')));
      await tester.tap(find.byKey(const Key('play-button')));
      await tester.pump();
      await tester.ensureVisible(find.byKey(const Key('mode-step')));
      await tester.tap(find.byKey(const Key('mode-step')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('pause-button')));
      await tester.pump();
      expect(
        find.bySemanticsLabel(RegExp('0 of 2 meals delivered')),
        findsNothing,
      );
      await tester.ensureVisible(find.byKey(const Key('home-button')));
      await tester.tap(find.byKey(const Key('home-button')));
      await tester.pump();
      expect(find.byKey(const Key('play-button')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('an active run keeps its launch mode during a late load', (
    tester,
  ) async {
    await _setSurface(tester, const Size(353, 792));
    final platform = _DelayedPreferencesPlatform();
    await tester.pumpWidget(OneFlipAheadApp(platform: platform));
    await tester.pump();
    await _startGame(tester, OneFlipAheadMode.arcade);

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

    await _startGame(tester, OneFlipAheadMode.arcade);
    expect(find.byKey(const Key('one-flip-ahead-board')), findsOneWidget);
    expect(find.byKey(const Key('service-beat')), findsOneWidget);
    expect(find.byKey(const Key('advance-button')), findsNothing);
    expect(find.byKey(const Key('turntable-A')), findsOneWidget);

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
    expect(session.score, 200);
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
    await _startGame(tester, OneFlipAheadMode.step);

    expect(find.byKey(const Key('service-bell')), findsOneWidget);
    expect(find.byKey(const Key('turntable-A')), findsNothing);
    expect(find.byKey(const Key('service-beat')), findsNothing);
    expect(
      find.bySemanticsLabel(RegExp('Service bell. Tap to move every active')),
      findsOneWidget,
    );
    expect(
      find.bySemanticsLabel(
        RegExp('open kitchen floor or ring the service bell'),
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

  testWidgets('Step open-floor action advances once and protects turntables', (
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
    await _startGame(tester, OneFlipAheadMode.step);

    final bellCenter = tester.getCenter(find.byKey(const Key('service-bell')));
    expect(bellCenter.dx, greaterThan(353 * .75));
    expect(bellCenter.dy, greaterThan(792 * .75));

    await tester.tapAt(const Offset(240, 300));
    await tester.tapAt(const Offset(240, 300));
    expect(session.visibleBeat, 1);
    await tester.pump(const Duration(milliseconds: 40));

    await tester.tapAt(const Offset(240, 300));
    expect(session.visibleBeat, 2);
    await tester.pump(const Duration(milliseconds: 40));
    final turntableCenter = tester.getCenter(
      find.byKey(const Key('turntable-A')),
    );

    await tester.tapAt(turntableCenter + const Offset(55, 0));
    expect(session.visibleBeat, 2);
    await tester.tapAt(const Offset(176, 700));
    expect(session.visibleBeat, 3);
    expect(
      platform.events.where((event) => event == KitchenFeedbackEvent.bell),
      hasLength(3),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('Step tutorial relies on animated controls without pointers', (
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
    await _startGame(tester, OneFlipAheadMode.step);
    expect(find.byKey(const Key('service-bell-cue')), findsNothing);
    expect(find.byKey(const Key('tutorial-coach')), findsOneWidget);

    for (var step = 0; step < 2; step += 1) {
      await tester.tap(find.byKey(const Key('service-bell')));
      await tester.pump(const Duration(milliseconds: 40));
    }
    expect(find.byKey(const Key('turntable-A')), findsOneWidget);
    expect(find.byKey(const Key('turntable-cue')), findsNothing);
    expect(find.textContaining('FLIP NOW'), findsOneWidget);
    expect(
      find.bySemanticsLabel(RegExp(r'Active dish: .* needs the .*table')),
      findsOneWidget,
    );
    expect(
      find.bySemanticsLabel(
        RegExp(
          r'Turntable A points to the (upper|lower) route.*holds .*needs the .*table',
        ),
      ),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const Key('service-bell')));
    await tester.pump(const Duration(milliseconds: 40));
    expect(session.result?.failure?.kind, PulseFailureKind.wrongExit);
    expect(session.platesRemaining, 5);
    expect(find.byKey(const Key('failure-wrongExit')), findsOneWidget);
    expect(find.byKey(const Key('failure-icon-wrongExit')), findsOneWidget);
    expect(find.text('WRONG TABLE'), findsOneWidget);
    expect(
      find.bySemanticsLabel('Wrong table. A meal reached a different table.'),
      findsOneWidget,
    );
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
    await _startGame(tester, OneFlipAheadMode.arcade);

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
    await _startGame(tester, OneFlipAheadMode.arcade);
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
    expect(find.byKey(const Key('settings-screen')), findsOneWidget);
    expect(find.byType(BottomSheet), findsNothing);
    expect(find.byType(SwitchListTile), findsNothing);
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
    expect(find.byKey(const Key('difficulty-screen')), findsOneWidget);
    expect(find.byType(BottomSheet), findsNothing);
    expect(find.byKey(const Key('mode-step')), findsNothing);
    expect(find.text('EASY'), findsOneWidget);
    expect(find.text('MEDIUM'), findsOneWidget);
    expect(find.text('HARD'), findsOneWidget);
    expect(find.byType(ListTile), findsNothing);
    await tester.tap(find.byKey(const Key('difficulty-hard')));
    await tester.pump(const Duration(milliseconds: 200));

    expect(
      find.descendant(
        of: find.byKey(const Key('difficulty-button')),
        matching: find.text('DIFFICULTY'),
      ),
      findsOneWidget,
    );
    expect(platform.savedPreferences.last.difficulty, PulseDifficulty.hard);
    expect(platform.savedPreferences.last.mode, OneFlipAheadMode.arcade);
  });

  testWidgets('shift over records and displays the persistent top scores', (
    tester,
  ) async {
    await _setSurface(tester, const Size(353, 792));
    final session = OneFlipAheadSession(
      initialDifficulty: PulseDifficulty.easy,
      preferredDifficulty: PulseDifficulty.easy,
      mode: OneFlipAheadMode.arcade,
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
    await _startGame(tester, OneFlipAheadMode.arcade);
    await tester.pump(const Duration(milliseconds: 110));
    expect(session.isGameOver, isTrue);
    await tester.pump(const Duration(milliseconds: 1550));
    await tester.pump();

    expect(find.byKey(const Key('top-scores')), findsOneWidget);
    expect(platform.recordedScores, <int>[session.score]);
    expect(platform.recordedScoreScopes, <String>['arcade:easy']);
    expect(find.bySemanticsLabel(RegExp('Top scores:')), findsOneWidget);
    expect(find.text('ARCADE · EASY'), findsOneWidget);
    expect(find.textContaining('points ·'), findsNothing);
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
      mode: OneFlipAheadMode.step,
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
    await _startGame(tester, OneFlipAheadMode.step);
    await tester.tap(find.byKey(const Key('service-bell')));
    await tester.pump(const Duration(milliseconds: 40));
    expect(session.isGameOver, isTrue);
    await tester.pump(const Duration(milliseconds: 1550));
    await tester.pump();

    expect(platform.recordedScoreScopes, <String>['step:easy']);
    expect(find.text('STEP · EASY'), findsOneWidget);
    expect(find.text('9999'), findsNothing);
    expect(find.byKey(const Key('top-scores')), findsOneWidget);
    _expectControlsInsideViewport(tester, const <Key>[
      Key('again-button'),
      Key('game-over-home-button'),
    ]);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'result replay stays reachable with a full leaderboard and double text',
    (tester) async {
      await _setSurface(tester, const Size(320, 568), textScale: 2);
      final session = OneFlipAheadSession(
        initialDifficulty: PulseDifficulty.easy,
        preferredDifficulty: PulseDifficulty.easy,
        initialSeed: 200,
      );
      _reduceToOnePlate(session);
      addTearDown(session.dispose);
      final platform = _RecordingPlatform(
        initialScores: <int>[999999, 99999, 9999, 999, 99],
      );
      await tester.pumpWidget(
        OneFlipAheadApp(
          session: session,
          cycleInterval: const Duration(milliseconds: 100),
          platform: platform,
        ),
      );
      await _pumpFrames(tester);
      await _startGame(tester, OneFlipAheadMode.arcade);
      await tester.pump(const Duration(milliseconds: 110));
      await tester.pump(const Duration(milliseconds: 1550));
      await tester.pump();

      expect(session.isGameOver, isTrue);
      expect(find.text('999999'), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp('Top scores:')), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.ensureVisible(find.byKey(const Key('again-button')));
      _expectControlsInsideViewport(tester, const <Key>[Key('again-button')]);
      await tester.tap(find.byKey(const Key('again-button')));
      await tester.pump();
      expect(session.isGameOver, isFalse);
      expect(find.byKey(const Key('top-scores')), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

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
    _expectControlsInsideViewport(tester, const <Key>[
      Key('play-button'),
      Key('difficulty-button'),
      Key('settings-button'),
    ]);
    expect(tester.takeException(), isNull);

    await tester.tap(find.byKey(const Key('play-button')));
    await tester.pump();
    _expectControlsInsideViewport(tester, const <Key>[
      Key('menu-back-button'),
      Key('mode-arcade'),
      Key('mode-step'),
    ]);
    await tester.tap(find.byKey(const Key('menu-back-button')));
    await tester.pump();

    await tester.tap(find.byKey(const Key('settings-button')));
    await tester.pump();
    _expectControlsInsideViewport(tester, const <Key>[
      Key('menu-back-button'),
      Key('music-setting'),
      Key('sound-setting'),
      Key('haptics-setting'),
    ]);
    await tester.tap(find.byKey(const Key('menu-back-button')));
    await tester.pump();

    await tester.tap(find.byKey(const Key('difficulty-button')));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byKey(const Key('difficulty-screen')), findsOneWidget);
    expect(find.byKey(const Key('mode-step')), findsNothing);
    expect(find.text('MEDIUM'), findsOneWidget);
    _expectControlsInsideViewport(tester, const <Key>[
      Key('menu-back-button'),
      Key('difficulty-easy'),
      Key('difficulty-normal'),
      Key('difficulty-hard'),
    ]);
    expect(tester.takeException(), isNull);
    await tester.tap(find.byKey(const Key('menu-back-button')));
    await tester.pump(const Duration(milliseconds: 200));

    await _startGame(tester, OneFlipAheadMode.step);
    expect(find.byKey(const Key('one-flip-ahead-board')), findsOneWidget);
    expect(find.byKey(const Key('service-bell')), findsOneWidget);
    expect(find.byKey(const Key('service-beat')), findsNothing);
    expect(find.byType(Scrollable), findsNothing);
    _expectControlsInsideViewport(tester, const <Key>[
      Key('pause-button'),
      Key('service-bell'),
    ]);
    await tester.tap(find.byKey(const Key('pause-button')));
    await tester.pump();
    _expectControlsInsideViewport(tester, const <Key>[
      Key('resume-button'),
      Key('restart-button'),
      Key('home-button'),
    ]);
    await tester.tap(find.byKey(const Key('home-button')));
    await tester.pump();
    await _startGame(tester, OneFlipAheadMode.arcade);
    _expectControlsInsideViewport(tester, const <Key>[
      Key('pause-button'),
      Key('service-beat'),
    ]);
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
    await _startGame(tester, OneFlipAheadMode.arcade);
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
    await _startGame(tester, OneFlipAheadMode.step);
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

Future<void> _startGame(WidgetTester tester, OneFlipAheadMode mode) async {
  await tester.tap(find.byKey(const Key('play-button')));
  await tester.pump();
  expect(find.byKey(const Key('mode-screen')), findsOneWidget);
  expect(find.byKey(const Key('one-flip-ahead-board')), findsNothing);
  await tester.tap(find.byKey(Key('mode-${mode.name}')));
  await tester.pump();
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

Future<Uint8List> _renderFoodSprite(
  WidgetTester tester,
  KitchenDish dish,
) async {
  const boundaryKey = Key('food-sprite-boundary');
  await tester.pumpWidget(
    MaterialApp(
      home: Center(
        child: RepaintBoundary(
          key: boundaryKey,
          child: KitchenFoodSprite(dish: dish, size: 96),
        ),
      ),
    ),
  );
  await _pumpFrames(tester);
  final spriteContext = tester.element(find.byType(KitchenFoodSprite));
  await tester.runAsync(
    () => precacheImage(AssetImage(dish.assetPath), spriteContext),
  );
  await tester.pump();
  final boundary = tester.renderObject<RenderRepaintBoundary>(
    find.byKey(boundaryKey),
  );
  final bytes = await tester.runAsync(() async {
    final image = await boundary.toImage();
    final data = await image.toByteData();
    image.dispose();
    return data!.buffer.asUint8List();
  });
  return bytes!;
}

void _expectControlsInsideViewport(WidgetTester tester, List<Key> keys) {
  final viewport = Offset.zero & tester.view.physicalSize;
  for (final key in keys) {
    final finder = find.byKey(key);
    expect(finder, findsOneWidget, reason: '$key must be present');
    final rect = tester.getRect(finder);
    expect(
      viewport.contains(rect.topLeft) && viewport.contains(rect.bottomRight),
      isTrue,
      reason: '$key must fit inside $viewport, got $rect',
    );
    expect(
      finder.hitTestable(),
      findsOneWidget,
      reason: '$key must be tappable',
    );
  }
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
