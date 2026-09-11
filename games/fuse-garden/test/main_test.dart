import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fuse_garden/game/garden_rules.dart';
import 'package:fuse_garden/game/garden_session.dart';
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
    expect(find.text('WAIT — DO NOTHING'), findsOneWidget);
    expect(find.textContaining('POTENTIAL'), findsOneWidget);
    expect(find.text('4 PETALS NOW'), findsOneWidget);
    expect(
      find.bySemanticsLabel(
        RegExp('Row 3, column 3, mature, [a-z]+ flower, root bed'),
      ),
      findsOneWidget,
    );
    expect(find.byTooltip('How to play'), findsOneWidget);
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
    expect(find.text('RELEASE TO PRUNE • 4 PETALS'), findsOneWidget);

    await gesture.up();
    await tester.pump();
    expect(session.state.score, 4);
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

    expect(find.text('GARDEN LOST'), findsOneWidget);
    expect(find.text('TAP GLOWING FLOWER'), findsOneWidget);
    expect(find.textContaining('BORDER IN'), findsOneWidget);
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
