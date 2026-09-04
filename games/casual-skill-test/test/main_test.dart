import 'package:casual_skill_test/main.dart';
import 'package:casual_skill_test/game/shardsway_game.dart';
import 'package:casual_skill_test/platform/game_progress_store.dart';
import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('launches into an accessible one-action game', (tester) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      ShardswayApp(progressStore: _MemoryProgressStore()),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));

    expect(find.text('SHARDSWAY'), findsOneWidget);
    expect(find.text('BEGIN'), findsOneWidget);
    expect(
      find.bySemanticsLabel(RegExp('^Shardsway game ready')),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const Key('begin-button')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));

    expect(find.byKey(const Key('score-value')), findsOneWidget);
    expect(find.byTooltip('Pause'), findsOneWidget);
    expect(find.text('HOLD TO CATCH  ·  RELEASE TO BANK'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('Halo control')), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('pauses and resumes without settling the live Flame loop', (
    tester,
  ) async {
    await tester.pumpWidget(
      ShardswayApp(progressStore: _MemoryProgressStore()),
    );
    await tester.pump();
    await tester.tap(find.byKey(const Key('begin-button')));
    await tester.pump(const Duration(milliseconds: 16));

    await tester.tap(find.byKey(const Key('pause-button')));
    await tester.pump();
    expect(find.text('PAUSED'), findsOneWidget);
    expect(find.text('RESUME'), findsOneWidget);

    await tester.tap(find.text('RESUME'));
    await tester.pump(const Duration(milliseconds: 16));
    expect(find.text('PAUSED'), findsNothing);
    expect(find.byKey(const Key('score-value')), findsOneWidget);
  });

  testWidgets('lifecycle pause cancels a held halo before resuming', (
    tester,
  ) async {
    await tester.pumpWidget(
      ShardswayApp(progressStore: _MemoryProgressStore()),
    );
    await tester.pump();
    await tester.tap(find.byKey(const Key('begin-button')));
    await tester.pump(const Duration(milliseconds: 16));

    final gameFinder = find.byWidgetPredicate(
      (widget) => widget is GameWidget<ShardswayGame>,
    );
    final game = tester.widget<GameWidget<ShardswayGame>>(gameFinder).game!;
    final gesture = await tester.startGesture(
      tester.getCenter(find.bySemanticsLabel(RegExp('Halo control'))),
    );
    await tester.pump(const Duration(milliseconds: 16));
    expect(game.session.haloActive, isTrue);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump();
    expect(game.session.haloActive, isFalse);
    expect(game.session.canPress, isTrue);
    expect(find.text('PAUSED'), findsOneWidget);
    expect(find.byKey(const Key('modal-semantics-blocker')), findsOneWidget);

    await gesture.cancel();
    await tester.tap(find.text('RESUME'));
    await tester.pump(const Duration(milliseconds: 16));
    expect(game.session.canPress, isTrue);
  });

  testWidgets('restores durable local progress on a cold launch', (
    tester,
  ) async {
    final store = _MemoryProgressStore(
      const GameProgress(bestScore: 120, runNumber: 8, tutorialComplete: true),
    );
    await tester.pumpWidget(ShardswayApp(progressStore: store));
    await tester.pump();

    expect(find.text('120'), findsOneWidget);
    await tester.tap(find.byKey(const Key('begin-button')));
    await tester.pump(const Duration(milliseconds: 16));
    expect(store.saved.single.runNumber, 9);
    expect(store.saved.single.bestScore, 120);
    expect(store.saved.single.tutorialComplete, isTrue);
  });

  testWidgets('fits a compact phone viewport at enlarged text scale', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
      tester.platformDispatcher.clearTextScaleFactorTestValue();
    });

    await tester.pumpWidget(
      ShardswayApp(progressStore: _MemoryProgressStore()),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);

    await tester.tap(find.byKey(const Key('begin-button')));
    await tester.pump(const Duration(milliseconds: 16));
    expect(tester.takeException(), isNull);
    expect(find.byKey(const Key('pause-button')), findsOneWidget);
  });
}

final class _MemoryProgressStore implements GameProgressStore {
  _MemoryProgressStore([this.progress = const GameProgress()]);

  final GameProgress progress;
  final List<GameProgress> saved = <GameProgress>[];

  @override
  Future<GameProgress> load() async => progress;

  @override
  Future<void> save(GameProgress progress) async {
    saved.add(progress);
  }
}
