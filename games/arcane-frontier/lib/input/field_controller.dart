import 'dart:async';

import 'package:flutter/foundation.dart';

import '../game/laboratory.dart';
import '../platform/presentation.dart';
import '../session.dart';
import 'semantic_input.dart';

enum FieldMode { explore, aim, inspect }

class FieldController extends ChangeNotifier {
  FieldController(this.session, this.preferences) {
    session.addListener(_changed);
  }
  final LabSession session;
  final AtlasPreferences preferences;
  FieldMode mode = FieldMode.explore;
  Direction facing = Direction.east;
  int spellIndex = 0;
  Intent? preview;
  Cell? inspected;
  String? notice;
  String _stateKey = '';
  bool presentationReady = true;
  bool get active =>
      presentationReady &&
      session.state?.outcome == Outcome.exploring &&
      !session.busy &&
      !session.suspended &&
      !session.recoveryRequired;
  Spell? get spell => session.state?.prepared[spellIndex];

  void _changed() {
    final s = session.state;
    final key = s == null ? '' : '${s.runId}:${s.step}';
    if (_stateKey != key) {
      final newRun = !_stateKey.startsWith('${s?.runId}:');
      _stateKey = key;
      preview = null;
      notice = null;
      if (newRun) {
        facing = Direction.east;
        mode = FieldMode.explore;
        spellIndex = 0;
        inspected = null;
      }
      if (mode == FieldMode.aim && s?.outcome == Outcome.exploring) {
        preview = Intent(ActionKind.cast, spell: spell, direction: facing);
      }
    }
    notifyListeners();
  }

  void selectSpell(int index, {bool aim = true}) {
    if (!active) return;
    spellIndex = index % 3;
    if (aim) mode = FieldMode.aim;
    inspected = null;
    notice = null;
    preview = mode == FieldMode.aim
        ? Intent(ActionKind.cast, spell: spell, direction: facing)
        : null;
    notifyListeners();
  }

  void cancel() {
    mode = FieldMode.explore;
    preview = null;
    inspected = null;
    notice = null;
    notifyListeners();
  }

  void inspect(Cell cell) {
    if (session.busy) return;
    mode = FieldMode.inspect;
    inspected = cell;
    preview = null;
    notice = null;
    notifyListeners();
  }

  void selectCell(Cell cell) {
    if (!active) return;
    final s = session.state!;
    if (mode == FieldMode.inspect) {
      inspect(cell);
      return;
    }
    if (mode == FieldMode.explore) {
      if (s.hero.cell.distance(cell) != 1) {
        inspect(cell);
        return;
      }
      final d = Direction.values.firstWhere(
        (d) => s.hero.cell.toward(d) == cell,
      );
      preview = Intent(ActionKind.move, direction: d);
      facing = d;
      notifyListeners();
      return;
    }
    final directions = Direction.values.where(
      (d) => footprint(s, spell!, d).contains(cell),
    );
    if (directions.isNotEmpty) {
      direction(directions.first, aim: true);
    } else {
      notice = 'Choose a marked cell in a cardinal direction.';
      notifyListeners();
    }
  }

  void direction(Direction d, {bool aim = false}) {
    if (!active) return;
    if (mode == FieldMode.inspect) {
      final next = (inspected ?? session.state!.hero.cell).toward(d);
      // Keep inspection bounded to the study and one border cell.
      final cells = session.state!.tiles.keys;
      if (cells.any((c) => c.distance(next) <= 1)) inspect(next);
      return;
    }
    facing = d;
    if (aim) mode = FieldMode.aim;
    notice = null;
    if (mode == FieldMode.aim) {
      preview = Intent(ActionKind.cast, spell: spell, direction: d);
    } else if (preferences.confirmMovement) {
      preview = Intent(ActionKind.move, direction: d);
    } else {
      unawaited(submit(Intent(ActionKind.move, direction: d)));
    }
    notifyListeners();
  }

  Future<bool> submit(Intent intent) async {
    if (!active) return false;
    final accepted = await session.commit(
      intent,
      animation: preferences.reducedMotion
          ? Duration.zero
          : const Duration(milliseconds: 240),
    );
    return accepted;
  }

  bool handle(AtlasAction action) {
    if (!active) return false;
    if (action.index < 4) {
      direction(Direction.values[action.index]);
      return true;
    }
    if (action.index < 8) {
      direction(Direction.values[action.index - 4], aim: true);
      return true;
    }
    switch (action) {
      case AtlasAction.cast:
        if (mode == FieldMode.inspect) return true;
        if (mode != FieldMode.aim) {
          selectSpell(spellIndex);
        } else if (preview != null) {
          unawaited(submit(preview!));
        }
      case AtlasAction.confirm:
        if (mode == FieldMode.inspect) return false;
        unawaited(submit(preview ?? const Intent(ActionKind.interact)));
      case AtlasAction.cancel:
        cancel();
      case AtlasAction.inspect:
        inspect(session.state!.hero.cell);
      case AtlasAction.wait:
        if (mode == FieldMode.explore) unawaited(submit(const Intent.wait()));
      case AtlasAction.previousSpell:
        selectSpell(spellIndex + 2, aim: mode == FieldMode.aim);
      case AtlasAction.nextSpell:
        selectSpell(spellIndex + 1, aim: mode == FieldMode.aim);
      default:
        return false;
    }
    return true;
  }

  @override
  void dispose() {
    session.removeListener(_changed);
    super.dispose();
  }
}

String describeCell(LabState s, Cell c) {
  final material = switch (s.at(c)) {
    Terrain.ground => 'Dry sandstone',
    Terrain.wall => 'Solid stone',
    Terrain.water => 'Floodwater · 1 damage per occupied step',
    Terrain.ice => 'Ice · safe passage',
    Terrain.fuel => 'Dry litter · combustible',
    Terrain.roots => 'Briar roots · blocks movement',
    Terrain.fire => 'Fire · ${s.fire[c]} active phases left',
    Terrain.spent => 'Spent fuel · safe passage',
  };
  final a = s.occupant(c);
  final actor = a == null
      ? ''
      : a.id == 'hero'
      ? '\nYou · ${a.hp} health'
      : '\n${a.behavior == Behavior.walker ? 'Walker' : 'Guardian'} · ${a.hp} health · ${a.intent.kind == ActionKind.strike
            ? 'Strike at ${a.intent.target} next step'
            : a.intent.kind == ActionKind.move
            ? 'Move ${a.intent.direction!.name} next step'
            : 'Wait next step'}';
  return '$material$actor${s.sampleCell == c ? '\nFragile specimen' : ''}${s.entrance == c ? '\nEntrance · return point' : ''}';
}

String previewDescription(LabState s, Intent intent) {
  final invalid = invalidReason(s, intent);
  if (invalid != null) return invalid;
  if (intent.spell?.magic == Magic.force) {
    final cells = footprint(s, intent.spell!, intent.direction!);
    final targets = s.creatures.where((a) => cells.contains(a.cell));
    if (targets.isNotEmpty) {
      return targets
          .map((a) {
            final dest = a.cell.toward(intent.direction!);
            return walkable(s.at(dest)) && s.occupant(dest) == null
                ? 'Push to $dest · interrupts its action.'
                : 'Landing blocked · its action continues. Casting still spends focus.';
          })
          .join('\n');
    }
  }
  return '${intent.spell?.name ?? 'Move'} ${intent.direction!.name} · ${intent.spell == null ? 'one shared step' : '${intent.spell!.cost} focus'}';
}
