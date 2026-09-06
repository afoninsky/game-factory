import 'dart:async';

import 'package:flutter/foundation.dart';

import '../game/laboratory.dart';
import '../game/content_catalog.dart';
import '../game/pathfinding.dart';
import '../game/presentation_timing.dart';
import '../platform/presentation.dart';
import '../session.dart';
import 'semantic_input.dart';

enum FieldMode { explore, aim, inspect, interact }

class FieldController extends ChangeNotifier {
  FieldController(
    this.session,
    this.preferences, {
    Future<void> Function(Duration)? pause,
  }) : _pause = pause ?? Future<void>.delayed {
    session.addListener(_changed);
    _changed();
  }
  final LabSession session;
  final AtlasPreferences preferences;
  final Future<void> Function(Duration) _pause;
  FieldMode mode = FieldMode.explore;
  Direction facing = Direction.east;
  int spellIndex = 0;
  Intent? preview;
  Cell? inspected;
  String? notice;
  String _stateKey = '';
  int journeyRevision = 0;
  Cell? spottedCell;
  bool presentationReady = true;
  bool _disposed = false, walking = false;
  int _walkGeneration = 0;
  List<Cell> route = const [];
  Cell? destination, _pendingTarget;
  String? _pendingKey;
  bool get available =>
      !_disposed &&
      presentationReady &&
      session.state?.outcome == Outcome.exploring &&
      !session.suspended &&
      !session.recoveryRequired;
  bool get active => available && !session.busy;
  Spell? get spell => session.state?.prepared[spellIndex];

  void _clearRoute({String? message}) {
    _walkGeneration++;
    walking = false;
    route = const [];
    destination = _pendingTarget = null;
    _pendingKey = null;
    if (message != null) notice = message;
  }

  void stopWalking({String? message}) {
    _clearRoute(message: message);
    if (!_disposed) notifyListeners();
  }

  void _changed() {
    final s = session.state;
    final key = s == null ? '' : '${s.runId}:${s.revision}';
    if (_stateKey != key) {
      final newRun = !_stateKey.startsWith('${s?.runId}:');
      _stateKey = key;
      preview = null;
      notice = null;
      spottedCell = null;
      _pendingTarget = null;
      if (!walking) {
        route = const [];
        destination = null;
      }
      if (newRun) {
        _clearRoute();
        facing = Direction.east;
        mode = FieldMode.explore;
        spellIndex = 0;
        inspected = null;
      }
    }
    if (session.suspended ||
        session.recoveryRequired ||
        session.error != null ||
        s?.outcome != Outcome.exploring) {
      _clearRoute();
    }
    notifyListeners();
  }

  void selectSpell(int index, {bool aim = true}) {
    _clearRoute();
    if (!available) return;
    spellIndex = index % 3;
    if (aim) mode = FieldMode.aim;
    inspected = null;
    notice = null;
    spottedCell = null;
    preview = null;
    notifyListeners();
  }

  void cancel() {
    _clearRoute();
    mode = FieldMode.explore;
    preview = null;
    inspected = null;
    notice = null;
    spottedCell = null;
    notifyListeners();
  }

  void selectInteract() {
    cancel();
    if (!available) return;
    mode = FieldMode.interact;
    notice = session.state!.training
        ? 'Use a nearby device, or take the specimen beneath you.'
        : 'Tap the specimen or entrance beneath you.';
    notifyListeners();
  }

  void inspect(Cell cell) {
    _clearRoute();
    if (!available) return;
    mode = FieldMode.inspect;
    inspected = cell;
    preview = null;
    notice = null;
    spottedCell = null;
    notifyListeners();
  }

  Future<void> selectCell(Cell cell) async {
    // An interrupting tap is consumed even during an in-flight durable step.
    if (walking) {
      stopWalking(message: 'Walking stopped. Choose your next action.');
      return;
    }
    if (!active) return;
    final s = session.state!;
    if (mode == FieldMode.inspect) {
      inspect(cell);
      return;
    }
    if (mode == FieldMode.interact) {
      final intent = const Intent(ActionKind.interact);
      final invalid = cell != s.hero.cell
          ? 'Stand on the specimen or entrance to take or return it.'
          : invalidReason(s, intent);
      if (invalid != null) {
        notice = invalid;
        notifyListeners();
      } else {
        final generation = _walkGeneration;
        if (await submit(intent) &&
            !_disposed &&
            generation == _walkGeneration) {
          cancel();
        }
      }
      return;
    }
    if (mode == FieldMode.aim) {
      final directions = Direction.values.where(
        (d) => footprint(s, spell!, d).contains(cell),
      );
      if (directions.isEmpty) {
        notice = 'Choose a target within this spell’s reach.';
        notifyListeners();
        return;
      }
      facing = directions.first;
      preview = Intent(ActionKind.cast, spell: spell, direction: facing);
      final generation = _walkGeneration;
      notifyListeners();
      if (await submit(preview!) &&
          !_disposed &&
          generation == _walkGeneration) {
        cancel();
      }
      return;
    }
    if (cell == s.hero.cell) {
      _clearRoute();
      notice = 'Choose Take or Return when a specimen is here.';
      notifyListeners();
      return;
    }
    final safe = findPath(s, cell);
    final path = safe ?? findPath(s, cell, allowHazards: true);
    if (path == null) {
      _clearRoute();
      notice = s.occupant(cell) != null
          ? 'That tile is occupied. Choose a spell or Inspect.'
          : s.blocked(cell)
          ? 'The way is blocked. Try changing the terrain.'
          : 'No route reaches that tile from here.';
      notifyListeners();
      return;
    }
    final confirmed = _pendingTarget == cell && _pendingKey == _stateKey;
    if ((safe == null || preferences.confirmMovement) && !confirmed) {
      route = path;
      destination = _pendingTarget = cell;
      _pendingKey = _stateKey;
      notice = safe == null
          ? 'Danger on this route. Tap the destination again to risk it.'
          : 'Tap the destination again to walk ${path.length} steps.';
      notifyListeners();
      return;
    }
    await _walk(path);
  }

  bool _threatens(LabState state, Cell cell) {
    for (final actor in perceivedCreatures(state)) {
      if (actor.cell.distance(cell) == 1 && !state.blocked(cell)) {
        return true;
      }
      if (actor.intent.kind == ActionKind.strike &&
          actor.intent.target == cell) {
        return true;
      }
      if (actor.intent.kind == ActionKind.charge) {
        final trace = chargePath(
          actor,
          state.tiles,
          state.actors,
          state.features,
        );
        if (trace.cells.contains(cell) || trace.contact == cell) return true;
      }
      if (actor.intent.kind == ActionKind.sweep &&
          actorRay(actor, state.tiles, state.features).contains(cell)) {
        return true;
      }
    }
    return false;
  }

  Future<void> _walk(List<Cell> path) async {
    final generation = ++_walkGeneration;
    _pendingTarget = null;
    route = List.of(path);
    destination = path.last;
    walking = true;
    journeyRevision++;
    spottedCell = null;
    notice = null;
    final approvedHazards = path
        .where((c) => hazardous(session.state!, c))
        .toSet();
    notifyListeners();
    try {
      while (route.isNotEmpty && generation == _walkGeneration && active) {
        final before = session.state!, next = route.first;
        final direction = directionTo(before.hero.cell, next);
        if (!canStep(before, before.hero.cell, direction, movingId: 'hero')) {
          notice = 'The route changed. Choose a new destination.';
          break;
        }
        if (hazardous(before, next) && !approvedHazards.contains(next)) {
          notice = 'Danger appeared on the route. Walking stopped.';
          break;
        }
        final known = perceivedCreatures(before).map((a) => a.id).toSet();
        final threatened =
            _threatens(before, before.hero.cell) ||
            _threatens(before, next) ||
            hazardous(before, before.hero.cell);
        facing = direction;
        final accepted = await session.commit(
          Intent(ActionKind.move, direction: direction),
          animation: preferences.reducedMotion ? Duration.zero : walkDuration,
        );
        if (_disposed || generation != _walkGeneration) return;
        if (!accepted || !available) break;
        final after = session.state!;
        if (after.hero.cell != next) {
          notice = 'The movement was contested. Walking stopped.';
          break;
        }
        route = route.skip(1).toList(growable: false);
        final newDanger = [
          ...route,
          after.hero.cell,
        ].any((c) => hazardous(after, c) && !approvedHazards.contains(c));
        final newlySeen = perceivedCreatures(after)
            .where((actor) => !known.contains(actor.id))
            .toList();
        if (newlySeen.isNotEmpty) {
          final actor = newlySeen.first;
          spottedCell = actor.cell;
          notice =
              '${actor.behavior.definition?.name ?? 'Creature'} spotted. Walking stopped.';
          break;
        }
        if (after.hero.hp < before.hero.hp ||
            newDanger ||
            threatened ||
            _threatens(after, after.hero.cell) ||
            (route.isNotEmpty && _threatens(after, route.first))) {
          notice = 'Danger close. Walking stopped.';
          break;
        }
        if (route.isNotEmpty) {
          notifyListeners();
          // Motion already provides a cancellable interval in the normal mode.
          if (preferences.reducedMotion) await _pause(reducedTravelDuration);
        }
      }
    } finally {
      if (!_disposed && generation == _walkGeneration) {
        _clearRoute();
        notifyListeners();
      }
    }
  }

  void direction(Direction d, {bool aim = false}) {
    _clearRoute();
    if (!active) return;
    if (mode == FieldMode.inspect) {
      final next = (inspected ?? session.state!.hero.cell).toward(d);
      if (session.state!.tiles.keys.any((c) => c.distance(next) <= 1)) {
        inspect(next);
      }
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
    if (walking) _clearRoute();
    if (!active) return false;
    return session.commit(
      intent,
      animation: preferences.reducedMotion
          ? Duration.zero
          : intent.kind == ActionKind.move
          ? walkDuration
          : actionDuration,
    );
  }

  bool handle(AtlasAction action) {
    if (walking) {
      stopWalking(message: 'Walking stopped.');
      return true;
    }
    if (action == AtlasAction.cancel) {
      cancel();
      return true;
    }
    if (!active) return false;
    if (action.index < 4) {
      direction(Direction.cardinals[action.index]);
      return true;
    }
    if (action.index < 8) {
      direction(Direction.cardinals[action.index - 4], aim: true);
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
    _disposed = true;
    _clearRoute();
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
  final a = playerCanPerceive(s, c) ? s.occupant(c) : null;
  final actor = a == null
      ? ''
      : a.id == 'hero'
      ? '\nYou · ${a.hp} health'
      : '\n${a.behavior.definition?.name ?? 'Creature'} · ${a.hp} health · ${intentDescription(a)}${responseOrderDescription(s, a)}';
  final feature = s.features[c];
  final object = feature == null
      ? ''
      : '\n${feature.kind.label}${feature.gate == null
            ? ''
            : feature.gate!.open
            ? ' · gate open'
            : ' · gate closed'} · ${feature.kind.description}';
  return '$material$object$actor${s.sampleCell == c ? '\nFragile specimen' : ''}${s.entrance == c ? '\nEntrance · return point' : ''}';
}

String responseOrderDescription(LabState state, Actor actor) {
  if (!state.ordered || !playerCanPerceive(state, actor.cell)) return '';
  final visible = perceivedCreatures(state).map((a) => a.id).toSet();
  final order = state.enemyOrder.where(visible.contains).toList();
  return '\nResponse ${order.indexOf(actor.id) + 1} of ${order.length} visible creatures';
}

String intentDescription(Actor a) => switch (a.intent.kind) {
  ActionKind.strike => 'Strike at ${a.intent.target} next step · 1 damage',
  ActionKind.move => 'Moving next cycle',
  ActionKind.windup => 'Preparing an attack · impact follows next cycle',
  ActionKind.charge => 'Charge next cycle · up to 3 tiles, 2 damage',
  ActionKind.sweep => 'Ray next cycle · 3 tiles, 2 damage',
  ActionKind.recover => 'Recover next step · cannot attack',
  _ =>
    a.behavior == Behavior.territorial && a.phase == 0
        ? 'Warning before engaging; defending its home'
        : 'Wait next step',
};

String previewDescription(LabState s, Intent intent) {
  final invalid = invalidReason(s, intent);
  if (invalid != null) return invalid;
  if (intent.spell?.magic == Magic.force) {
    final cells = footprint(s, intent.spell!, intent.direction!);
    final targets = s.creatures.where((a) => cells.contains(a.cell));
    final props = cells.where((c) => s.features[c]?.movable ?? false);
    if (targets.isEmpty && props.isNotEmpty) {
      return props
          .map(
            (c) => canPushFeature(s, c, intent.direction!)
                ? 'Displace ${s.features[c]!.kind.label} with Force.'
                : 'Landing blocked · object stays. Casting still spends focus.',
          )
          .join('\n');
    }
    if (targets.isNotEmpty) {
      return targets
          .map((a) {
            return canStep(s, a.cell, intent.direction!, movingId: a.id)
                ? 'Force displaces it and interrupts its action.'
                : 'Landing blocked · its action continues. Casting still spends focus.';
          })
          .join('\n');
    }
  }
  return intent.spell == null
      ? 'Move'
      : '${intent.spell!.name} · ${intent.spell!.cost} focus';
}
