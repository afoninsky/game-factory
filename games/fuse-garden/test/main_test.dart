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
        home: GardenScreen(session: GardenSession(seed: 7), autoAdvance: false),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));

    expect(
      find.bySemanticsLabel(RegExp('^Fuse Garden game ready')),
      findsOneWidget,
    );
    expect(find.text('GROWTH IS AUTOMATIC'), findsOneWidget);
    expect(find.byKey(const Key('growth-cause-story')), findsOneWidget);
    expect(find.text('BEST NOW'), findsOneWidget);
    expect(find.text('NEXT GROWTH'), findsOneWidget);
    expect(find.text('BEST AFTER'), findsOneWidget);
    expect(
      find.textContaining(RegExp(r'^WAIT [0-9]\.[0-9]s FOR \+')),
      findsOneWidget,
    );
    expect(find.textContaining('THEN GATHER UP TO'), findsOneWidget);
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

  testWidgets('press previews the component and release commits one burn', (
    tester,
  ) async {
    final session = GardenSession(seed: 7);
    final platformCalls = <MethodCall>[];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
          platformCalls.add(call);
          return null;
        });
    addTearDown(
      () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null),
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: GardenTheme.data(),
        home: GardenScreen(session: session, autoAdvance: false),
      ),
    );
    await tester.pump();
    final gesture = await tester.startGesture(
      tester.getCenter(find.byKey(const Key('cell-2-2'))),
    );
    await tester.pump();

    expect(find.byKey(const Key('burn-preview')), findsOneWidget);
    expect(find.text('RELEASE TO GATHER • 4 PETALS'), findsOneWidget);

    await gesture.up();
    await tester.pump();
    expect(session.state.score, 4);
    expect(find.byKey(const Key('burn-preview')), findsNothing);
    expect(find.text('GATHER USED THIS GROWTH'), findsOneWidget);
    expect(find.text('NO PLANT CHANGE'), findsOneWidget);
    expect(find.textContaining('NEXT CHOICE AFTER'), findsOneWidget);
    expect(
      platformCalls.any(
        (call) =>
            call.method == 'HapticFeedback.vibrate' &&
            call.arguments == 'HapticFeedbackType.mediumImpact',
      ),
      isTrue,
    );
    expect(
      platformCalls.any(
        (call) =>
            call.method == 'SystemSound.play' &&
            call.arguments == 'SystemSoundType.click',
      ),
      isTrue,
    );
  });

  testWidgets('dragging away cancels a burn without scoring', (tester) async {
    final session = GardenSession(seed: 7);
    await tester.pumpWidget(
      MaterialApp(
        theme: GardenTheme.data(),
        home: GardenScreen(session: session, autoAdvance: false),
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
        home: GardenScreen(session: session, autoAdvance: false),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));

    expect(find.text('IF YOU WAIT'), findsOneWidget);
    expect(find.text('RUN ENDS'), findsOneWidget);
    expect(find.text('GATHER NOW — TAP GLOWING FLOWER'), findsOneWidget);
    expect(find.textContaining('BORDER GROWS IN'), findsOneWidget);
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
        home: GardenScreen(session: session, autoAdvance: false),
      ),
    );
    await tester.pump();

    expect(find.text('GATHER NOW — WAIT ADDS NO VALUE'), findsOneWidget);
    expect(find.textContaining('PETALS READY'), findsOneWidget);
  });

  testWidgets('gathered garden reports the exact quiet step and next choice', (
    tester,
  ) async {
    final session = GardenSession(seed: 7);
    expect(session.burn(const GardenPosition(2, 2)), isTrue);
    expect(session.outlook.budsOpening, 0);
    expect(session.outlook.forecastWillPlant, isFalse);
    expect(session.outlook.rootsSprouting, 0);

    await tester.pumpWidget(
      MaterialApp(
        theme: GardenTheme.data(),
        home: GardenScreen(session: session, autoAdvance: false),
      ),
    );
    await tester.pump();

    expect(find.text('GATHER USED THIS GROWTH'), findsOneWidget);
    expect(find.text('NO PLANT CHANGE'), findsOneWidget);

    session.elapse(growthStepDuration);
    await tester.pump();

    expect(session.canBurn, isTrue);
    expect(session.outlook.currentPrunePoints, 0);
    expect(find.textContaining('WAIT 2.0s — NO HARVEST YET'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const Key('growth-cause-story')),
        matching: find.text('1 NEW'),
      ),
      findsOneWidget,
    );
    expect(find.textContaining('GATHER NOW'), findsNothing);
  });

  testWidgets('help is reachable, pauses the session, and has sized actions', (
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

    await tester.tap(find.byTooltip('How to play'));
    await tester.pump(const Duration(milliseconds: 200));
    expect(session.active, isFalse);
    expect(find.byType(Dialog), findsOneWidget);
    expect(find.text('BACK TO THE GARDEN'), findsOneWidget);
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));

    await tester.tap(find.text('BACK TO THE GARDEN'));
    await tester.pump(const Duration(milliseconds: 200));
    expect(session.active, isTrue);
    expect(find.byType(Dialog), findsNothing);
  });

  testWidgets('pause freezes growth until explicit resume', (tester) async {
    final session = GardenSession(seed: 7);
    await tester.pumpWidget(
      MaterialApp(
        theme: GardenTheme.data(),
        home: GardenScreen(session: session, autoAdvance: false),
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
        home: GardenScreen(session: session, autoAdvance: false),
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
        home: GardenScreen(session: session, autoAdvance: false),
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

  testWidgets('application entrypoint renders the playable board', (
    tester,
  ) async {
    await tester.pumpWidget(const FuseGardenApp());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));

    expect(find.byKey(const Key('garden-board')), findsOneWidget);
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
