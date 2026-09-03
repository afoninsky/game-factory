import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one_flip_ahead/game/one_flip_ahead_game.dart';
import 'package:one_flip_ahead/game/one_flip_ahead_puzzles.dart';
import 'package:one_flip_ahead/game/one_flip_ahead_rules.dart';
import 'package:one_flip_ahead/game/one_flip_ahead_session.dart';
import 'package:one_flip_ahead/main.dart';
import 'package:one_flip_ahead/platform/one_flip_ahead_platform.dart';
import 'package:one_flip_ahead/ui/one_flip_ahead_screen.dart';
import 'package:one_flip_ahead/ui/one_flip_ahead_theme.dart';

void main() {
  test('failure kinds retain distinct accessible icons', () {
    final icons = PulseFailureKind.values.map(oneFlipAheadFailureIcon).toSet();

    expect(icons, hasLength(PulseFailureKind.values.length));
  });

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
    final difficultyButton = tester.widget<OutlinedButton>(
      find.byKey(const Key('difficulty-button')),
    );
    final settingsButton = tester.widget<OutlinedButton>(
      find.byKey(const Key('settings-button')),
    );
    expect(
      difficultyButton.style?.foregroundColor?.resolve(<WidgetState>{}),
      KitchenColors.paper,
    );
    expect(
      settingsButton.style?.foregroundColor?.resolve(<WidgetState>{}),
      KitchenColors.paper,
    );
    expect(
      find.bySemanticsLabel(RegExp('One Flip Ahead game ready')),
      findsOneWidget,
    );
    expect(find.bySemanticsLabel('Settings'), findsOneWidget);
    expect(find.byType(Scrollable), findsNothing);
    expect(find.byKey(const Key('one-flip-ahead-board')), findsNothing);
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

  testWidgets('failed dish uses return recovery and consumes one plate', (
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
    expect(session.platesRemaining, 4);
    final gameWidget = tester.widget<GameWidget<OneFlipAheadGame>>(
      find.byKey(const Key('one-flip-ahead-board')),
    );
    expect(gameWidget.game?.returnActive, isTrue);

    await tester.pump(const Duration(milliseconds: 550));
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
    await tester.tap(find.byKey(const Key('difficulty-hard')));
    await tester.pump(const Duration(milliseconds: 400));

    expect(
      find.descendant(
        of: find.byKey(const Key('difficulty-button')),
        matching: find.text('CHEF'),
      ),
      findsOneWidget,
    );
    expect(platform.savedPreferences.last.difficulty, PulseDifficulty.hard);
  });

  testWidgets('small screen and enlarged text remain non-scrolling', (
    tester,
  ) async {
    await _setSurface(tester, const Size(320, 568), textScale: 1.4);
    await tester.pumpWidget(
      const OneFlipAheadApp(platform: SilentOneFlipAheadPlatform()),
    );
    await _pumpFrames(tester);
    expect(find.byType(Scrollable), findsNothing);
    expect(tester.takeException(), isNull);

    await tester.tap(find.byKey(const Key('play-button')));
    await tester.pump();
    expect(find.byKey(const Key('one-flip-ahead-board')), findsOneWidget);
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

final class _RecordingPlatform implements OneFlipAheadPlatform {
  final List<KitchenFeedbackEvent> events = <KitchenFeedbackEvent>[];
  final List<OneFlipAheadPreferences> savedPreferences =
      <OneFlipAheadPreferences>[];
  int musicStarts = 0;

  @override
  Future<OneFlipAheadPreferences> loadPreferences() async =>
      const OneFlipAheadPreferences();

  @override
  Future<void> savePreferences(OneFlipAheadPreferences preferences) async {
    savedPreferences.add(preferences);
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
