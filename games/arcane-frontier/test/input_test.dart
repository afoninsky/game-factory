import 'package:arcane_frontier/game/lab_game.dart';
import 'package:arcane_frontier/game/fixtures.dart';
import 'package:arcane_frontier/game/laboratory.dart';
import 'package:arcane_frontier/input/field_controller.dart';
import 'package:arcane_frontier/input/semantic_input.dart';
import 'package:arcane_frontier/platform/presentation.dart';
import 'package:arcane_frontier/session.dart';
import 'package:flutter_test/flutter_test.dart';

PadSnapshot pad({
  int? button,
  double value = 1,
  double x = 0,
  double y = 0,
  double rx = 0,
  double ry = 0,
}) => PadSnapshot(
  'standard',
  [for (var i = 0; i < 17; i++) i == button ? value : 0],
  [x, y, rx, ry],
);

class ThrowingSound extends SilentPlatform {
  @override
  void sound(String cue, double gain) => throw StateError('audio unavailable');
}

void main() {
  test('reduced-motion commit retains a stationary outcome cue through a Flame frame', () async {
    final session = LabSession(MemorySaveStore());
    await session.start(studies.first, studies.first.spells);
    final game = LabGame(session, (_) {})..reducedMotion = true;
    await session.commit(
      const Intent(ActionKind.wait),
      animation: Duration.zero,
    );
    expect(session.previous, isNull);
    game.update(.016);
    expect(game.showingOutcomeHighlight, isTrue);
    game.update(.5);
    expect(game.showingOutcomeHighlight, isFalse);
    game.onDispose();
    session.dispose();
  });
  test('compact aiming view contains hero and all line cells', () {
    final state = createStudy('water', runId: 'camera');
    const spell = Spell(Magic.cold, Form.line);
    final cells = [state.hero.cell, ...footprint(state, spell, Direction.east)];
    final layout = BoardLayout(state, 300, 200, reveal: cells);
    for (final cell in cells) {
      expect(layout.rect(cell).left, greaterThanOrEqualTo(0));
      expect(layout.rect(cell).right, lessThanOrEqualTo(300));
      expect(layout.rect(cell).top, greaterThanOrEqualTo(0));
      expect(layout.rect(cell).bottom, lessThanOrEqualTo(200));
    }
    expect(layout.side, greaterThanOrEqualTo(32));
  });

  test('audio failure cannot throw through UI input', () {
    final prefs = AtlasPreferences(ThrowingSound())..soundReady = true;
    expect(() => prefs.cue('ui'), returnsNormally);
    expect(prefs.soundReady, isFalse);
    prefs.dispose();
  });
  test('controller requires neutral after connection and interruption', () {
    final mapper = PadMapper();
    expect(mapper.sample(pad(button: 7)), isEmpty);
    mapper.sample(pad());
    expect(mapper.sample(pad(button: 7)), [AtlasAction.cast]);
    expect(mapper.sample(pad(button: 7)), isEmpty);
    mapper.requireNeutral();
    expect(mapper.sample(pad(button: 7)), isEmpty);
    mapper.sample(pad());
    expect(mapper.sample(pad(button: 7)), [AtlasAction.cast]);
    mapper.sample(null);
    expect(mapper.sample(pad(button: 0)), isEmpty);
  });
  test('movement is one step per gesture; aim can adjust without neutral', () {
    final mapper = PadMapper()..sample(pad());
    expect(mapper.sample(pad(x: 1)), [AtlasAction.east]);
    expect(mapper.sample(pad(x: 1)), isEmpty);
    expect(mapper.sample(pad(y: 1)), isEmpty);
    mapper.sample(pad());
    expect(mapper.sample(pad(y: 1)), [AtlasAction.south]);
    mapper.sample(pad());
    expect(mapper.sample(pad(rx: 1)), [AtlasAction.aimEast]);
    expect(mapper.sample(pad(ry: 1)), [AtlasAction.aimSouth]);
  });
  test(
    'trigger noise and direction boundaries do not generate repeated casts',
    () {
      final mapper = PadMapper()..sample(pad());
      expect(mapper.sample(pad(button: 7, value: .59)), isEmpty);
      expect(mapper.sample(pad(button: 7, value: .61)), [AtlasAction.cast]);
      expect(mapper.sample(pad(button: 7, value: .45)), isEmpty);
      expect(mapper.sample(pad(button: 7, value: .61)), isEmpty);
      mapper.sample(pad(button: 7, value: .39));
      expect(mapper.sample(pad(button: 7, value: .61)), [AtlasAction.cast]);
    },
  );
  test(
    'all input routes preserve free preparation and paid blocked Force',
    () async {
      final session = LabSession(MemorySaveStore());
      final prefs = AtlasPreferences(SilentPlatform())..reducedMotion = true;
      final field = FieldController(session, prefs);
      await session.start(
        studies.firstWhere((s) => s.id == 'force-wall'),
        createStudy('force-wall', runId: 'kit').prepared,
      );
      field.presentationReady = false;
      field.handle(AtlasAction.cast);
      field.handle(AtlasAction.confirm);
      expect(session.state!.step, 0);
      field.presentationReady = true;
      final prepared = List<Spell>.of(session.state!.prepared);
      field.inspect(const Cell(1, 0));
      field.handle(AtlasAction.aimWest);
      expect(field.mode, FieldMode.inspect);
      field.handle(AtlasAction.cast);
      expect(session.state!.step, 0);
      field.cancel();
      field.selectSpell(prepared.indexOf(const Spell(Magic.force, Form.touch)));
      field.direction(Direction.east, aim: true);
      expect(session.state!.focus, 12);
      expect(
        previewDescription(session.state!, field.preview!),
        contains('Landing blocked'),
      );
      await field.submit(field.preview!);
      expect(session.state!.focus, 11);
      expect(session.state!.outcome, Outcome.defeat);
      expect(session.state!.prepared, prepared);
      field.dispose();
      session.dispose();
      prefs.dispose();
    },
  );
  test(
    'touch board taps preview adjacent moves and inspect distant cells',
    () async {
      final session = LabSession(MemorySaveStore());
      final prefs = AtlasPreferences(SilentPlatform())..reducedMotion = true;
      final field = FieldController(session, prefs);
      await session.start(studies.first, studies.first.spells);
      field.selectCell(const Cell(0, 1));
      expect(session.state!.step, 0);
      expect(field.preview!.kind, ActionKind.move);
      await field.submit(field.preview!);
      expect(session.state!.step, 1);
      field.selectCell(const Cell(2, 4));
      expect(field.mode, FieldMode.inspect);
      expect(session.state!.step, 1);
      field.dispose();
      session.dispose();
      prefs.dispose();
    },
  );
}
