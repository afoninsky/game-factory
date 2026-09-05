import 'package:arcane_frontier/main.dart';
import 'package:arcane_frontier/game/fixtures.dart';
import 'package:arcane_frontier/game/laboratory.dart';
import 'package:arcane_frontier/game/lab_game.dart';
import 'package:flame/game.dart';
import 'package:arcane_frontier/session.dart';
import 'package:flutter/material.dart' hide Form;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<void> mount(
    WidgetTester tester,
    MemorySaveStore store,
    Size size,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = size;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(ArcaneFrontierApp(store: store));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));
  }

  testWidgets('library prepares a study and returning resumes it', (
    tester,
  ) async {
    final store = MemorySaveStore();
    await mount(tester, store, const Size(1000, 800));
    expect(
      find.text('A little magic.\nA different possibility.'),
      findsOneWidget,
    );
    await tester.tap(find.text(studies.first.title));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.byType(CheckboxListTile), findsNWidgets(6));
    await tester.ensureVisible(find.text('Begin study · 3/3 prepared'));
    await tester.tap(find.text('Begin study · 3/3 prepared'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(LabState.decode(store.value!).step, 0);
    expect(find.text('Step 0'), findsOneWidget);
    await tester.tap(find.byTooltip('Field studies'));
    await tester.pump();
    await tester.tap(find.text('Resume saved study'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));
    expect(find.text('Step 0'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
    'inspection and aiming pause; confirmed spell saves exactly one step',
    (tester) async {
      final store = MemorySaveStore()
        ..value = createStudy('briar', runId: 'ui').encode();
      await mount(tester, store, const Size(1000, 800));
      await tester.tap(find.text('Inspect · free'));
      await tester.pump(const Duration(seconds: 3));
      expect(LabState.decode(store.value!).step, 0);
      await tester.tap(find.text('Heat'));
      await tester.tap(find.byTooltip('Aim east'));
      await tester.pump();
      expect(find.text('Commit spell'), findsOneWidget);
      expect(LabState.decode(store.value!).focus, 12);
      await tester.tap(find.text('Commit spell'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      final saved = LabState.decode(store.value!);
      expect([saved.step, saved.focus], [1, 11]);
      expect(saved.at(const Cell(1, 2)), Terrain.fire);
      await tester.pumpWidget(const SizedBox.shrink());
      await mount(tester, store, const Size(1000, 800));
      expect(find.text('Step 1'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'long press inspects without committing; Force preview describes blocked landing',
    (tester) async {
      final state = createStudy('force-wall', runId: 'accessible');
      final store = MemorySaveStore()..value = state.encode();
      await mount(tester, store, const Size(1000, 900));
      final rect = tester.getRect(find.byType(GameWidget<LabGame>));
      final layout = BoardLayout(state, rect.width, rect.height);
      await tester.longPressAt(
        rect.topLeft + layout.rect(const Cell(1, 0)).center,
      );
      await tester.pump();
      expect(
        find.textContaining('Defender · 3 health · Strike'),
        findsOneWidget,
      );
      expect(LabState.decode(store.value!).step, 0);
      await tester.tap(find.text('Force'));
      await tester.tap(find.byTooltip('Aim east'));
      await tester.pump();
      expect(
        find.textContaining(
          'Push at 1,0 is blocked; its committed action continues.',
        ),
        findsOneWidget,
      );
      expect(LabState.decode(store.value!).focus, 12);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'focused controls retain Space and Enter activation without world actions',
    (tester) async {
      final store = MemorySaveStore()
        ..value = createStudy('briar', runId: 'focus').encode();
      await mount(tester, store, const Size(1000, 900));
      Focus.of(tester.element(find.byIcon(Icons.auto_stories_outlined)))
          .requestFocus();
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.text('Field notes'), findsOneWidget);
      expect(LabState.decode(store.value!).step, 0);
      Navigator.of(tester.element(find.text('Field notes'))).pop();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      await tester.tap(find.text('Heat'));
      await tester.tap(find.byTooltip('Aim east'));
      await tester.pump();
      Focus.of(tester.element(find.text('Inspect · free'))).requestFocus();
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump();
      expect(
        find.text('Choose a cell to inspect. No time passes.'),
        findsOneWidget,
      );
      expect(LabState.decode(store.value!).step, 0);
      expect(find.text('Commit spell'), findsNothing);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets('phone layout and enlarged text keep actions reachable', (
    tester,
  ) async {
    final store = MemorySaveStore()
      ..value = createStudy('force-water', runId: 'phone').encode();
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await mount(tester, store, const Size(360, 800));
    await tester.scrollUntilVisible(find.text('Observe'), 250);
    await tester.pump();
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
