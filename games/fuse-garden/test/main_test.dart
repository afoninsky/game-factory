import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fuse_garden/game/garden_rules.dart';
import 'package:fuse_garden/game/garden_session.dart';
import 'package:fuse_garden/game/garden_storage.dart';
import 'package:fuse_garden/main.dart';
import 'package:fuse_garden/ui/garden_screen.dart';
import 'package:fuse_garden/ui/garden_theme.dart';

void main() {
  testWidgets('exposes the game, forecast, and mature-cell semantics', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      MaterialApp(
        theme: GardenTheme.data(),
        home: GardenScreen(
          session: GardenSession(seed: 7),
          autoAdvance: false,
          showStartSign: false,
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));

    expect(
      find.bySemanticsLabel(RegExp('^Fuse Garden game ready')),
      findsOneWidget,
    );
    expect(find.byKey(const Key('growth-cause-story')), findsNothing);
    expect(find.byKey(const Key('harvest-recommendation')), findsNothing);
    expect(find.byType(LinearProgressIndicator), findsNothing);
    expect(find.byKey(const Key('growth-timer')), findsNothing);
    expect(
      find.bySemanticsLabel(
        RegExp('Row 3, column 3, mature, [a-z]+ flower, root bed'),
      ),
      findsOneWidget,
    );
    expect(find.byTooltip('How to play'), findsOneWidget);
    expect(find.byTooltip('Pause garden'), findsOneWidget);
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    semantics.dispose();
  });

  testWidgets('start sign teaches scoring and every loss before time begins', (
    tester,
  ) async {
    final session = GardenSession(seed: 7);
    await tester.pumpWidget(
      MaterialApp(
        theme: GardenTheme.data(),
        home: GardenScreen(session: session, autoAdvance: false),
      ),
    );
    await tester.pump();

    expect(session.active, isFalse);
    expect(find.byKey(const Key('rule-sign')), findsOneWidget);
    expect(find.text('MATCH & GATHER'), findsOneWidget);
    expect(find.textContaining('1→1, 2→4, 3→9, 4→16'), findsOneWidget);
    expect(find.textContaining('100 BEFORE GROWTH 18'), findsOneWidget);
    expect(find.textContaining('red edge'), findsOneWidget);
    expect(find.textContaining('no open soil route'), findsOneWidget);
    expect(find.textContaining('below 100 petals'), findsOneWidget);
    session.elapse(growthStepDuration);
    expect(session.state.step, 0);

    await tester.tap(find.byKey(const Key('start-season')));
    await tester.pump();
    expect(session.active, isTrue);
    expect(find.byKey(const Key('rule-sign')), findsNothing);
    session.elapse(growthStepDuration);
    expect(session.state.step, 1);
  });

  testWidgets('press previews the component and release commits one burn', (
    tester,
  ) async {
    final session = GardenSession(seed: 7);
    final platformCalls = <MethodCall>[];
    final feedbackCalls = <MethodCall>[];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
          platformCalls.add(call);
          return null;
        });
    addTearDown(
      () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null),
    );
    const feedbackChannel = MethodChannel(
      'com.polarthread.fuse_garden/feedback',
    );
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(feedbackChannel, (call) async {
          feedbackCalls.add(call);
          return null;
        });
    addTearDown(
      () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(feedbackChannel, null),
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: GardenTheme.data(),
        home: GardenScreen(
          session: session,
          autoAdvance: false,
          showStartSign: false,
        ),
      ),
    );
    await tester.pump();
    final gesture = await tester.startGesture(
      tester.getCenter(find.byKey(const Key('cell-2-2'))),
    );
    await tester.pump();

    expect(find.byKey(const Key('burn-preview')), findsOneWidget);
    expect(find.text('GATHER 1 PETAL • 9 ROUTES NEXT'), findsOneWidget);

    await gesture.up();
    await tester.pump();
    expect(session.state.score, 1);
    expect(find.byKey(const Key('burn-preview')), findsNothing);
    expect(
      platformCalls.any(
        (call) =>
            call.method == 'HapticFeedback.vibrate' &&
            call.arguments == 'HapticFeedbackType.mediumImpact',
      ),
      isTrue,
    );
    expect(
      feedbackCalls.any(
        (call) => call.method == 'play' && call.arguments == 'gather',
      ),
      isTrue,
    );
  });

  testWidgets('dragging away cancels a burn without scoring', (tester) async {
    final session = GardenSession(seed: 7);
    await tester.pumpWidget(
      MaterialApp(
        theme: GardenTheme.data(),
        home: GardenScreen(
          session: session,
          autoAdvance: false,
          showStartSign: false,
        ),
      ),
    );
    await tester.pump();
    final origin = tester.getCenter(find.byKey(const Key('cell-2-2')));
    final gesture = await tester.startGesture(origin);
    await tester.pump();
    await gesture.moveBy(const Offset(120, 0));
    await gesture.up();
    await tester.pump();

    expect(session.state.score, 0);
    expect(find.byKey(const Key('burn-preview')), findsNothing);
  });

  testWidgets('imminent border growth shows the loss and rescue action', (
    tester,
  ) async {
    final session = GardenSession(seed: 7);
    while (session.state.isActive &&
        session.state.forecast?.target.isOuterRing != true) {
      session.elapse(growthStepDuration);
    }
    expect(session.state.isActive, isTrue);

    await tester.pumpWidget(
      MaterialApp(
        theme: GardenTheme.data(),
        home: GardenScreen(
          session: session,
          autoAdvance: false,
          showStartSign: false,
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));

    expect(find.byKey(const Key('urgent-warning')), findsOneWidget);
    expect(find.textContaining('RED EDGE NEXT'), findsOneWidget);
    expect(find.textContaining(RegExp(r'^GATHER [A-Z]+  •')), findsOneWidget);
  });

  testWidgets('new danger and terminal loss each dispatch one sound cue', (
    tester,
  ) async {
    final session = GardenSession(seed: 7);
    final feedbackCalls = <MethodCall>[];
    const feedbackChannel = MethodChannel(
      'com.polarthread.fuse_garden/feedback',
    );
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(feedbackChannel, (call) async {
          feedbackCalls.add(call);
          return null;
        });
    addTearDown(
      () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(feedbackChannel, null),
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: GardenTheme.data(),
        home: GardenScreen(
          session: session,
          autoAdvance: false,
          showStartSign: false,
        ),
      ),
    );
    await tester.pump();

    while (session.state.isActive &&
        session.state.forecast?.target.isOuterRing != true) {
      session.elapse(growthStepDuration);
    }
    await tester.pump();
    session.elapse(const Duration(milliseconds: 400));
    await tester.pump();
    expect(
      feedbackCalls.where(
        (call) => call.method == 'play' && call.arguments == 'danger',
      ),
      hasLength(1),
    );

    session.elapse(growthStepDuration);
    await tester.pump();
    expect(session.state.outcome, SeasonOutcome.breach);
    expect(
      feedbackCalls.where(
        (call) => call.method == 'play' && call.arguments == 'loss',
      ),
      hasLength(1),
    );
  });

  testWidgets('safe no-gain state recommends gathering without false benefit', (
    tester,
  ) async {
    final session = _safeNoGainSession();
    expect(session.outlook.waitCausesBreach, isFalse);
    expect(session.outlook.potentialGain, lessThanOrEqualTo(0));

    await tester.pumpWidget(
      MaterialApp(
        theme: GardenTheme.data(),
        home: GardenScreen(
          session: session,
          autoAdvance: false,
          showStartSign: false,
        ),
      ),
    );
    await tester.pump();

    expect(find.byKey(const Key('urgent-warning')), findsNothing);
  });

  testWidgets('gathering one color leaves the other bed and next choice', (
    tester,
  ) async {
    final session = GardenSession(seed: 7);
    expect(session.burn(const GardenPosition(2, 2)), isTrue);
    expect(session.outlook.budsOpening, 3);
    expect(session.outlook.forecastWillPlant, isFalse);
    expect(session.outlook.rootsSprouting, 0);

    await tester.pumpWidget(
      MaterialApp(
        theme: GardenTheme.data(),
        home: GardenScreen(
          session: session,
          autoAdvance: false,
          showStartSign: false,
        ),
      ),
    );
    await tester.pump();

    expect(session.state.score, 1);

    session.elapse(growthStepDuration);
    await tester.pump();

    expect(session.canBurn, isTrue);
    expect(session.outlook.currentPrunePoints, 16);
    expect(find.byKey(const Key('garden-board')), findsOneWidget);
  });

  testWidgets('help is reachable, pauses the session, and has sized actions', (
    tester,
  ) async {
    final session = GardenSession(seed: 7);
    await tester.pumpWidget(
      MaterialApp(
        theme: GardenTheme.data(),
        home: GardenScreen(
          session: session,
          autoAdvance: false,
          showStartSign: false,
        ),
      ),
    );
    await tester.pump();

    await tester.tap(find.byTooltip('How to play'));
    await tester.pump(const Duration(milliseconds: 200));
    expect(session.active, isFalse);
    expect(find.byType(Dialog), findsNothing);
    expect(find.byKey(const Key('rule-sign')), findsOneWidget);
    expect(find.text('BACK TO GARDEN'), findsOneWidget);
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));

    await tester.tap(find.text('BACK TO GARDEN'));
    await tester.pump(const Duration(milliseconds: 200));
    expect(session.active, isTrue);
    expect(find.byKey(const Key('rule-sign')), findsNothing);
  });

  testWidgets('pause freezes growth until explicit resume', (tester) async {
    final session = GardenSession(seed: 7);
    await tester.pumpWidget(
      MaterialApp(
        theme: GardenTheme.data(),
        home: GardenScreen(
          session: session,
          autoAdvance: false,
          showStartSign: false,
        ),
      ),
    );
    await tester.pump();

    await tester.tap(find.byTooltip('Pause garden'));
    await tester.pump();
    expect(session.active, isFalse);
    expect(find.byKey(const Key('pause-overlay')), findsOneWidget);
    expect(find.text('GARDEN PAUSED'), findsOneWidget);

    session.elapse(growthStepDuration * 2);
    expect(session.state.step, 0);
    await tester.tap(find.byKey(const Key('resume-garden')));
    await tester.pump();
    expect(session.active, isTrue);
    expect(find.byKey(const Key('pause-overlay')), findsNothing);
  });

  testWidgets('backgrounding cancels a held prune before resume', (
    tester,
  ) async {
    final session = GardenSession(seed: 7);
    await tester.pumpWidget(
      MaterialApp(
        theme: GardenTheme.data(),
        home: GardenScreen(
          session: session,
          autoAdvance: false,
          showStartSign: false,
        ),
      ),
    );
    await tester.pump();
    final gesture = await tester.startGesture(
      tester.getCenter(find.byKey(const Key('cell-2-2'))),
    );
    await tester.pump();
    expect(find.byKey(const Key('burn-preview')), findsOneWidget);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    await gesture.up();
    await tester.pump();

    expect(session.active, isFalse);
    expect(session.state.score, 0);
    expect(find.byKey(const Key('pause-overlay')), findsOneWidget);
    expect(find.byKey(const Key('burn-preview')), findsNothing);
  });

  testWidgets('cold restore is paused before growth continues', (tester) async {
    final saved = GardenSession(seed: 19);
    saved.elapse(const Duration(milliseconds: 850));
    final storage = _MemoryGardenStorage(saved.snapshot());

    await tester.pumpWidget(
      MaterialApp(
        theme: GardenTheme.data(),
        home: GardenScreen(storage: storage, autoAdvance: false),
      ),
    );
    await tester.pump();
    await tester.pump();

    expect(find.byKey(const Key('pause-overlay')), findsOneWidget);
    expect(
      find.textContaining('completed growth step was restored'),
      findsOneWidget,
    );
    expect(find.byKey(const Key('resume-garden')), findsOneWidget);
  });

  testWidgets('corrupt save falls back to a visible fresh garden', (
    tester,
  ) async {
    final storage = _MemoryGardenStorage('{not valid json');
    await tester.pumpWidget(
      MaterialApp(
        theme: GardenTheme.data(),
        home: GardenScreen(storage: storage, autoAdvance: false),
      ),
    );
    await tester.pump();
    await tester.pump();

    expect(storage.cleared, isTrue);
    expect(find.textContaining('damaged save was cleared'), findsOneWidget);
    expect(find.byKey(const Key('resume-garden')), findsOneWidget);
  });

  testWidgets('result reports the deterministic seed', (tester) async {
    final session = GardenSession(seed: 7);
    while (session.state.isActive) {
      session.elapse(growthStepDuration);
    }
    await tester.pumpWidget(
      MaterialApp(
        theme: GardenTheme.data(),
        home: GardenScreen(
          session: session,
          autoAdvance: false,
          showStartSign: false,
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Seed'), findsOneWidget);
    expect(find.text('7'), findsWidgets);
  });

  testWidgets('compact and wide layouts render without overflow', (
    tester,
  ) async {
    Future<void> render(Size size, double textScale) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      await tester.pumpWidget(
        MediaQuery(
          data: MediaQueryData(
            size: size,
            textScaler: TextScaler.linear(textScale),
          ),
          child: MaterialApp(
            theme: GardenTheme.data(),
            home: GardenScreen(
              session: GardenSession(seed: 19),
              autoAdvance: false,
              showStartSign: false,
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 16));
      expect(tester.takeException(), isNull);
      expect(find.byKey(const Key('garden-board')), findsOneWidget);
    }

    addTearDown(tester.view.reset);
    await render(const Size(320, 700), 1);
    await render(const Size(900, 500), 1);
    await render(const Size(390, 844), 2);
  });

  testWidgets('start action stays visible on compact and large-text signs', (
    tester,
  ) async {
    Future<void> render(Size size, double textScale) async {
      final session = GardenSession(seed: 23);
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      await tester.pumpWidget(
        MediaQuery(
          data: MediaQueryData(
            size: size,
            textScaler: TextScaler.linear(textScale),
          ),
          child: MaterialApp(
            theme: GardenTheme.data(),
            home: GardenScreen(
              key: ValueKey<String>('$size-$textScale'),
              session: session,
              autoAdvance: false,
            ),
          ),
        ),
      );
      await tester.pump();

      final action = find.byKey(const Key('start-season'));
      final rect = tester.getRect(action);
      expect(rect.top, greaterThanOrEqualTo(0));
      expect(rect.bottom, lessThanOrEqualTo(size.height));
      expect(tester.takeException(), isNull);
      await tester.tap(action);
      await tester.pump();
      expect(session.active, isTrue);
    }

    addTearDown(tester.view.reset);
    await render(const Size(320, 700), 1);
    await render(const Size(390, 844), 2);
    await render(const Size(900, 500), 1);
  });

  testWidgets('application entrypoint renders the playable board', (
    tester,
  ) async {
    await tester.pumpWidget(const FuseGardenApp());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));

    expect(find.byKey(const Key('garden-board')), findsOneWidget);
    expect(find.byKey(const Key('rule-sign')), findsOneWidget);
    expect(find.text('START THE SEASON'), findsOneWidget);
  });
}

final class _MemoryGardenStorage implements GardenStorage {
  _MemoryGardenStorage(this.value);

  String? value;
  bool cleared = false;

  @override
  Future<void> clear() async {
    cleared = true;
    value = null;
  }

  @override
  Future<String?> read() async => value;

  @override
  Future<void> write(String value) async {
    this.value = value;
  }
}

GardenSession _safeNoGainSession() {
  for (var seed = 1; seed <= 100; seed++) {
    final session = GardenSession(seed: seed);
    while (session.state.isActive) {
      final outlook = session.outlook;
      if (session.canBurn &&
          !outlook.waitCausesBreach &&
          outlook.currentPrunePoints > 0 &&
          outlook.potentialGain <= 0) {
        return session;
      }
      if (outlook.waitCausesBreach) {
        final source = session.state.forecast?.source;
        if (source != null) session.burn(source);
      }
      session.elapse(growthStepDuration);
    }
  }
  throw StateError('No deterministic safe no-gain state was reachable.');
}
