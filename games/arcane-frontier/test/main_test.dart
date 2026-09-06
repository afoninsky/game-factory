import 'package:arcane_frontier/ui/lab_screen.dart';
import 'package:arcane_frontier/ui/atlas_theme.dart';
import 'package:arcane_frontier/game/lab_game.dart';
import 'package:arcane_frontier/input/semantic_input.dart';
import 'package:flame/game.dart';
import 'package:flame/flame.dart';
import 'package:arcane_frontier/game/fixtures.dart';
import 'package:arcane_frontier/game/laboratory.dart';
import 'package:arcane_frontier/platform/presentation.dart';
import 'package:arcane_frontier/session.dart';
import 'package:flutter/material.dart' hide Form;
import 'package:flutter/services.dart';

import 'dart:ui' show DisplayFeature, DisplayFeatureType, DisplayFeatureState;

import 'package:flutter_test/flutter_test.dart';

class TestPresentation extends SilentPlatform {
  PadSnapshot? pad;
  @override
  PadSnapshot? readPad() => pad;
  @override
  Future<String?> readPreferences() async =>
      '{"version":1,"onboardingSeen":true,"onboardingRevision":3}';
}

class RecoveryStore extends MemorySaveStore {
  bool fail = false;
  @override
  Future<String?> read() async {
    if (fail) throw StateError('unreadable');
    return super.read();
  }

  @override
  Future<void> write(String value) async {
    if (fail) throw StateError('unwritable');
    return super.write(value);
  }
}

void main() {
  Future<void>? artLoading;
  Future<void> mount(
    WidgetTester tester,
    MemorySaveStore store,
    Size size, {
    double scale = 1,
    TestPresentation? platform,
  }) async {
    await tester.runAsync(() async {
      artLoading ??= () async {
        Flame.images.prefix = 'assets/images/';
        await Flame.images.loadAll([
          for (final name in [
            'ground',
            'ground_alt',
            'wall',
            'water',
            'ice',
            'fuel',
            'roots',
            'spent',
            'paper',
            'fern',
            'bench',
            'briar',
            'specimen',
            'crates',
            'entrance',
          ])
            '$name.png',
          for (final kind in ['researcher', 'guardian'])
            for (final d in Direction.cardinals) '${kind}_${d.name}_motion.png',
          for (final kind in ['pursuer', 'charger', 'sentinel', 'warden'])
            'training_$kind.png',
        ]);
      }();
      await artLoading;
    });
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = size;
    tester.platformDispatcher.textScaleFactorTestValue = scale;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(
      MaterialApp(
        theme: atlasTheme(),
        home: LaboratoryScreen(
          store: store,
          platform: platform ?? TestPresentation(),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 32));
  }

  Future<void> tick(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
  }

  Future<void> continueStudy(WidgetTester tester) async {
    await tester.ensureVisible(find.text('Continue study'));
    await tick(tester);
    await tester.tap(find.text('Continue study'));
    await tick(tester);
  }

  testWidgets('cover, preparation and play form a complete touch path', (
    tester,
  ) async {
    final store = MemorySaveStore();
    await mount(tester, store, const Size(1000, 800));
    expect(find.text('The Field\nAtlas'), findsOneWidget);
    await tester.tap(find.text('Start a field study'));
    await tick(tester);
    await tester.tap(find.text(studies.first.title));
    await tick(tester);
    expect(find.byKey(const ValueKey('prepare-heat/touch')), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Begin study · 3/3 prepared'),
      240,
      scrollable: find.byType(Scrollable).last,
    );
    await tick(tester);
    await tester.ensureVisible(find.text('Begin study · 3/3 prepared'));
    await tick(tester);
    await tester.tap(find.text('Begin study · 3/3 prepared'));
    await tick(tester);
    expect(LabState.decode(store.value!).step, 0);
    expect(find.byKey(const ValueKey('spell-0')), findsOneWidget);
    expect(find.byTooltip('Inspect'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
    'aim is free, cast saves once, and journal consumes keyboard activation',
    (tester) async {
      final store = MemorySaveStore()
        ..value = createStudy('briar', runId: 'ui').encode();
      await mount(tester, store, const Size(1000, 800));
      await continueStudy(tester);
      await tester.tap(find.byKey(const ValueKey('spell-0')));
      await tick(tester);
      expect(LabState.decode(store.value!).focus, 12);
      final game = tester
          .widget<GameWidget<LabGame>>(find.byType(GameWidget<LabGame>))
          .game!;
      expect(game.assetsReady, isTrue);
      expect(game.targetSpell, const Spell(Magic.heat, Form.touch));
      expect(game.size.x, 1000);
      await tester.tapAt(
        game
            .layoutFor(1000, 800)
            .rect(game.session.state!.hero.cell.toward(Direction.east))
            .center,
      );
      await tick(tester);
      expect(LabState.decode(store.value!).focus, 11);
      expect(LabState.decode(store.value!).step, 1);
      Focus.of(tester.element(find.byIcon(Icons.auto_stories_outlined).first))
          .requestFocus();
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await tick(tester);
      expect(find.text('Field journal'), findsOneWidget);
      expect(LabState.decode(store.value!).step, 1);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'controller Confirm recovers a failed save instead of spending a world step',
    (tester) async {
      final store = RecoveryStore()
        ..value = createStudy('briar', runId: 'recovery').encode();
      final platform = TestPresentation();
      await mount(tester, store, const Size(1000, 800), platform: platform);
      await continueStudy(tester);
      store.fail = true;
      await tester.tap(find.byTooltip('Wait one step'));
      await tick(tester);
      expect(
        FocusManager.instance.primaryFocus?.debugLabel,
        'Retry saved study',
      );
      store.fail = false;
      platform.pad = PadSnapshot(
        'recovery-pad',
        List.filled(17, 0),
        List.filled(4, 0),
      );
      await tester.pump(const Duration(milliseconds: 32));
      platform.pad = PadSnapshot('recovery-pad', [
        1,
        ...List.filled(16, 0),
      ], List.filled(4, 0));
      await tick(tester);
      expect(find.text('Retry saved study'), findsNothing);
      expect(LabState.decode(store.value!).step, 0);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  for (final vertical in [true, false]) {
    testWidgets(
      'fold hinge keeps actions in an unobstructed pane: vertical=$vertical',
      (tester) async {
        final size = vertical ? const Size(720, 720) : const Size(800, 740);
        final hinge = vertical
            ? const Rect.fromLTWH(354, 0, 12, 720)
            : const Rect.fromLTWH(0, 364, 800, 12);
        tester.view.displayFeatures = [
          DisplayFeature(
            bounds: hinge,
            type: DisplayFeatureType.hinge,
            state: DisplayFeatureState.postureFlat,
          ),
        ];
        addTearDown(tester.view.resetDisplayFeatures);
        final store = MemorySaveStore()
          ..value = createStudy('briar', runId: 'hinge').encode();
        await mount(tester, store, size);
        await continueStudy(tester);
        final wait = tester.getRect(find.byTooltip('Wait one step'));
        final board = tester.getRect(find.byType(GameWidget<LabGame>));
        expect(wait.overlaps(hinge), isFalse);
        expect(board, Offset.zero & size);
        final game = tester
            .widget<GameWidget<LabGame>>(find.byType(GameWidget<LabGame>))
            .game!;
        expect(game.viewRegion!.overlaps(hinge), isFalse);
        expect(
          game
              .layoutFor(size.width, size.height)
              .rect(game.session.state!.hero.cell)
              .overlaps(hinge),
          isFalse,
        );
        expect(board.height, greaterThanOrEqualTo(200));
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox.shrink());
      },
    );
  }

  for (final size in [
    const Size(320, 568),
    const Size(360, 800),
    const Size(390, 844),
    const Size(800, 360),
    const Size(720, 720),
    const Size(768, 1024),
    const Size(1024, 768),
    const Size(1280, 800),
  ]) {
    for (final scale in [1.0, 2.0]) {
      testWidgets(
        'play actions fit ${size.width}x${size.height} at text $scale',
        (tester) async {
          final store = MemorySaveStore()
            ..value = createStudy('briar', runId: 'layout').encode();
          await mount(tester, store, size, scale: scale);
          await continueStudy(tester);
          expect(find.byTooltip('Wait one step'), findsOneWidget);
          final wait = tester.getRect(find.byTooltip('Wait one step'));
          expect(wait.bottom, lessThanOrEqualTo(size.height));
          expect(wait.left, greaterThanOrEqualTo(0));
          expect(tester.getSize(find.byType(GameWidget<LabGame>)), size);
          expect(tester.takeException(), isNull);
          await tester.pumpWidget(const SizedBox.shrink());
        },
      );
    }
  }
}
