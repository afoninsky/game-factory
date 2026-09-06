import 'package:arcane_frontier/game/content_catalog.dart';
import 'package:arcane_frontier/game/laboratory.dart';
import 'package:arcane_frontier/game/lab_game.dart';
import 'package:arcane_frontier/game/training.dart';
import 'package:arcane_frontier/input/field_controller.dart';
import 'package:arcane_frontier/platform/presentation.dart';
import 'package:arcane_frontier/session.dart';
import 'package:arcane_frontier/ui/atlas_theme.dart';
import 'package:arcane_frontier/ui/lab_screen.dart';
import 'package:flame/flame.dart';
import 'package:flame/game.dart';

import 'dart:ui' show DisplayFeature, DisplayFeatureType, DisplayFeatureState;

import 'package:flutter/material.dart' hide Form, Intent;
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/services.dart';

class TrainingPresentation extends SilentPlatform {
  @override
  Future<String?> readPreferences() async =>
      '{"version":1,"onboardingSeen":true,"onboardingRevision":3,"reducedMotion":true}';
}

class AudibleTrainingPresentation extends TrainingPresentation {
  int enableCalls = 0;
  final cues = <String>[];
  @override
  Future<bool> enableSound() async {
    enableCalls++;
    return true;
  }

  @override
  void sound(String cue, double gain) => cues.add(cue);
}

void main() {
  Future<void>? artwork;
  Future<void> mount(
    WidgetTester tester,
    MemorySaveStore store, {
    Size size = const Size(900, 1000),
    double scale = 1,
    TrainingPresentation? platform,
  }) async {
    await tester.runAsync(() async {
      artwork ??= () async {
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
            for (final direction in Direction.cardinals)
              '${kind}_${direction.name}_motion.png',
          for (final kind in ['pursuer', 'charger', 'sentinel', 'warden'])
            'training_$kind.png',
        ]);
      }();
      await artwork;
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
          platform: platform ?? TrainingPresentation(),
          training: true,
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 64));
  }

  Future<void> tick(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
  }

  Future<void> openInstrument(WidgetTester tester, String name) async {
    await tester.tap(find.byTooltip('Use'));
    await tick(tester);
    await tester.tap(find.text(name));
    await tick(tester);
  }

  testWidgets(
    'training starts directly and lectern saves the chosen registry kit',
    (tester) async {
      final store = MemorySaveStore();
      await mount(tester, store);
      expect(find.text('THE HEARTH'), findsOneWidget);
      expect(find.text('Start a field study'), findsNothing);
      final before = LabState.decode(store.value!);
      await openInstrument(tester, 'Spell lectern');
      for (final spell in GameContent.spells) {
        expect(
          find.byKey(ValueKey('training-prepare-${spell.key}')),
          findsOneWidget,
        );
      }
      await tester.tap(
        find.byKey(const ValueKey('training-prepare-heat/touch')),
      );
      await tick(tester);
      await tester.tap(
        find.byKey(const ValueKey('training-prepare-heat/line')),
      );
      await tick(tester);
      await tester.ensureVisible(
        find.byKey(const ValueKey('training-prepare-confirm')),
      );
      await tester.tap(find.byKey(const ValueKey('training-prepare-confirm')));
      await tick(tester);
      final after = LabState.decode(store.value!);
      expect(after.step, before.step);
      expect(after.revision, before.revision + 1);
      expect(after.prepared, contains(const Spell(Magic.heat, Form.line)));
      expect(
        after.prepared,
        isNot(contains(const Spell(Magic.heat, Form.touch))),
      );
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets(
    'prism lists every creature and materializes the selected exercise',
    (tester) async {
      final store = MemorySaveStore();
      await mount(tester, store);
      await openInstrument(tester, 'Materialization prism');
      for (final creature in GameContent.monsters) {
        await tester.scrollUntilVisible(
          find.text(creature.name),
          200,
          scrollable: find.byType(Scrollable).last,
        );
        expect(find.text(creature.name), findsOneWidget);
        if (creature.kind == Behavior.pursuer ||
            creature.kind == Behavior.sentinel) {
          final add = find.byTooltip('Add ${creature.name}');
          await tester.ensureVisible(add);
          await tester.tap(add);
          await tick(tester);
        }
      }
      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('training-summon-confirm')),
        200,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.tap(find.byKey(const ValueKey('training-summon-confirm')));
      await tick(tester);
      final state = LabState.decode(store.value!);
      expect(state.activeRoom, 'arena');
      expect(
        state.creatures.where((a) => a.group == 'arena').map((a) => a.behavior),
        unorderedEquals([Behavior.pursuer, Behavior.sentinel]),
      );
      expect(state.hero.cell, trainingRoom('arena').start);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets(
    'matter plan refuses reserved tile and places a registry material',
    (tester) async {
      final semantics = tester.ensureSemantics();
      try {
        final store = MemorySaveStore();
        await mount(tester, store);
        await openInstrument(tester, 'Matter cabinet');
        await tester.ensureVisible(
          find.byKey(const ValueKey('training-material-terrain/water')),
        );
        await tester.tap(
          find.byKey(const ValueKey('training-material-terrain/water')),
        );
        await tick(tester);
        final before = store.value;
        final reserved = find.bySemanticsLabel(
          RegExp(r'Workshop tile 5,9\. That tile is reserved'),
        );
        await tester.ensureVisible(reserved);
        await tester.tap(reserved);
        await tick(tester);
        expect(find.text('That tile is reserved or occupied.'), findsOneWidget);
        expect(store.value, before);
        final available = find.bySemanticsLabel(
          RegExp(r'Workshop tile 2,3\. Available'),
        );
        await tester.ensureVisible(available);
        await tester.tap(available);
        await tick(tester);
        expect(store.value, before, reason: 'Selecting a tile is only a draft');
        await tester.ensureVisible(
          find.byKey(const ValueKey('training-material-confirm')),
        );
        await tester.tap(
          find.byKey(const ValueKey('training-material-confirm')),
        );
        await tick(tester);
        final state = LabState.decode(store.value!);
        expect(state.at(const Cell(2, 3)), Terrain.water);
        expect(state.hero.cell, trainingRoom('objects').start);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
      } finally {
        semantics.dispose();
      }
    },
  );

  testWidgets('returning a specimen takes priority over nearby instruments', (
    tester,
  ) async {
    final state = createTraining(runId: 'return-at-hearth')
        .copy(sample: SampleStatus.carried);
    final store = MemorySaveStore()..value = state.encode();
    await mount(tester, store);
    await tester.tap(find.byTooltip('Return'));
    await tick(tester);
    expect(find.text('Nearby instruments'), findsNothing);
    expect(LabState.decode(store.value!).sample, SampleStatus.returned);
    expect(LabState.decode(store.value!).step, 1);
    expect(find.text('Nearby instruments'), findsNothing);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets(
    'corrupt annex stays intact until explicit replacement is confirmed',
    (tester) async {
      const corrupt = '{unreadable annex';
      final store = MemorySaveStore()..value = corrupt;
      await mount(tester, store);
      expect(find.text('Retry saved annex'), findsOneWidget);
      expect(store.value, corrupt);
      await tester.tap(find.text('Start a new annex'));
      await tick(tester);
      expect(find.text('Replace the saved annex?'), findsOneWidget);
      expect(store.value, corrupt);
      await tester.tap(find.text('Keep saved annex'));
      await tick(tester);
      expect(store.value, corrupt);
      await tester.tap(find.text('Start a new annex'));
      await tick(tester);
      await tester.tap(find.text('Replace annex'));
      await tick(tester);
      final restored = LabState.decode(store.value!);
      expect(restored.training, isTrue);
      expect(restored.step, 0);
      expect(restored.hero.cell, trainingEntrance);
      expect(find.text('THE HEARTH'), findsOneWidget);
      expect(find.text('Retry saved annex'), findsNothing);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    },
  );

  for (final withHinge in [false, true]) {
    testWidgets(
      'training controls fit large text in a narrow pane, hinge=$withHinge',
      (tester) async {
        final size = withHinge ? const Size(720, 720) : const Size(320, 568);
        const hinge = Rect.fromLTWH(354, 0, 12, 720);
        if (withHinge) {
          tester.view.displayFeatures = [
            const DisplayFeature(
              bounds: hinge,
              type: DisplayFeatureType.hinge,
              state: DisplayFeatureState.postureFlat,
            ),
          ];
          addTearDown(tester.view.resetDisplayFeatures);
        }
        await mount(tester, MemorySaveStore(), size: size, scale: 2);
        for (final label in [
          'Field guide',
          'Character and conditions',
          'Wait one step',
          'Use',
        ]) {
          final rect = tester.getRect(find.byTooltip(label));
          expect(rect.width, greaterThanOrEqualTo(48));
          expect(rect.height, greaterThanOrEqualTo(48));
          expect(rect.left, greaterThanOrEqualTo(0));
          expect(rect.right, lessThanOrEqualTo(size.width));
          expect(rect.bottom, lessThanOrEqualTo(size.height));
          if (withHinge) expect(rect.overlaps(hinge), isFalse);
        }
        final game = tester
            .widget<GameWidget<LabGame>>(find.byType(GameWidget<LabGame>))
            .game!;
        if (withHinge) expect(game.viewRegion!.overlaps(hinge), isFalse);
        expect(find.byTooltip('Field journal'), findsNothing);
        expect(tester.takeException(), isNull);
        await tester.tap(find.byTooltip('Field guide'));
        await tick(tester);
        await tester.scrollUntilVisible(
          find.text('Field journal').hitTestable(),
          200,
          scrollable: find.byType(Scrollable).last,
        );
        await tester.tap(find.text('Field journal'));
        await tick(tester);
        expect(find.byTooltip('Close Field journal'), findsOneWidget);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
      },
    );
  }

  testWidgets('browser utilities retain 48 pixel semantic targets on Linux', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    try {
      await mount(tester, MemorySaveStore(), size: const Size(320, 568));
      for (final entry in {
        'Inspect': 'Inspect',
        'Use': 'Use',
        'Wait': 'Wait one step',
      }.entries) {
        final node = tester.getSemantics(find.text(entry.key));
        expect(node.getSemanticsData().label, entry.value);
        expect(node.rect.width, greaterThanOrEqualTo(48));
        expect(node.rect.height, greaterThanOrEqualTo(48));
      }
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    } finally {
      semantics.dispose();
    }
  }, variant: TargetPlatformVariant({TargetPlatform.linux}));

  testWidgets('pinch and remaining-finger drag change only the camera', (
    tester,
  ) async {
    final store = MemorySaveStore();
    await mount(tester, store, size: const Size(390, 844));
    final game = tester
        .widget<GameWidget<LabGame>>(find.byType(GameWidget<LabGame>))
        .game!;
    final before = store.value;
    final controls = tester.getRect(find.byKey(const ValueKey('spell-0')));
    await tester.tap(find.byKey(const ValueKey('spell-2')));
    await tick(tester);
    final first = await tester.startGesture(const Offset(160, 350), pointer: 1);
    final second = await tester.startGesture(
      const Offset(230, 350),
      pointer: 2,
    );
    await tester.pump();
    await second.moveTo(const Offset(275, 350));
    await tester.pump();
    await first.moveTo(const Offset(130, 350));
    await tester.pump();
    expect(game.zoom, greaterThan(1));
    final pinched = game.zoom;
    await second.up();
    await tester.pump();
    await first.moveTo(const Offset(145, 375));
    await tester.pump();
    await first.up();
    await tick(tester);
    expect(store.value, before);
    expect(game.zoom, closeTo(pinched, .001));
    expect(game.manualCamera, isTrue);
    expect(tester.getRect(find.byKey(const ValueKey('spell-0'))), controls);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets(
    'portrait describes real conditions and guide reads without spending',
    (tester) async {
      final state = createTraining(runId: 'character-water');
      final store = MemorySaveStore()
        ..value = state
            .copy(tiles: {...state.tiles, state.hero.cell: Terrain.water})
            .encode();
      await mount(tester, store, size: const Size(390, 844));
      final before = store.value;
      await tester.tap(find.byTooltip('Character and conditions'));
      await tick(tester);
      expect(find.text('In water'), findsOneWidget);
      expect(
        find.text('Lose 1 health each action cycle while you remain in water.'),
        findsOneWidget,
      );
      expect(find.textContaining('Wet'), findsNothing);
      expect(store.value, before);
      await tester.tap(find.byTooltip('Close The researcher'));
      await tick(tester);
      await tester.tap(find.byTooltip('Field guide'));
      await tick(tester);
      expect(find.text('Connected room guide'), findsOneWidget);
      expect(find.text('Preferences'), findsOneWidget);
      expect(store.value, before);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets(
    'training sound activates on a gesture and later movement emits a cue',
    (tester) async {
      final platform = AudibleTrainingPresentation();
      await mount(tester, MemorySaveStore(), platform: platform);
      expect(platform.enableCalls, 0);
      await tester.tap(find.byTooltip('Wait one step'));
      await tick(tester);
      expect(platform.enableCalls, 1);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
      await tick(tester);
      expect(platform.enableCalls, 1);
      expect(platform.cues, contains('step'));
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    },
  );

  test(
    'props move only through Force and inspection preserves creature intent',
    () async {
      var state = createTraining(runId: 'input-props');
      state = state.copy(
        actors: {
          ...state.actors,
          'hero': state.hero.copy(cell: const Cell(3, 7)),
        },
      );
      final store = MemorySaveStore()..value = state.encode();
      final session = LabSession(store, training: true);
      await session.load();
      final preferences = AtlasPreferences(TrainingPresentation())
        ..reducedMotion = true;
      final field = FieldController(session, preferences);
      field.selectInteract();
      await field.selectCell(const Cell(4, 7));
      expect(
        session.state!.features[const Cell(4, 7)]?.kind,
        FeatureKind.crate,
      );
      expect(session.state!.step, 0);
      field.selectSpell(2);
      await field.selectCell(const Cell(4, 7));
      expect(
        session.state!.features[const Cell(5, 7)]?.kind,
        FeatureKind.crate,
      );
      expect(session.state!.step, 1);
      expect(field.mode, FieldMode.explore);
      expect(
        describeCell(session.state!, const Cell(5, 7)),
        contains('Timber crate'),
      );
      expect(
        intentDescription(
          Actor(
            id: 'boar',
            cell: const Cell(1, 1),
            hp: 4,
            behavior: Behavior.charger,
            intent: const Intent(ActionKind.charge, direction: Direction.east),
          ),
        ),
        contains('2 damage'),
      );
      field.dispose();
      preferences.dispose();
      session.dispose();
    },
  );

  test(
    'distant gallery target does not interrupt a safe walk inside the hub',
    () async {
      final store = MemorySaveStore()
        ..value = createTraining(runId: 'walk-hub').encode();
      final session = LabSession(store, training: true);
      await session.load();
      final preferences = AtlasPreferences(TrainingPresentation())
        ..reducedMotion = true;
      final field = FieldController(session, preferences, pause: (_) async {});
      await field.selectCell(const Cell(19, 16));
      expect(session.state!.hero.cell, const Cell(19, 16));
      expect(session.state!.step, 3);
      field.dispose();
      preferences.dispose();
      session.dispose();
    },
  );
}
