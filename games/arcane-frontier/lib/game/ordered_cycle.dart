part of 'laboratory.dart';

StepResult _resolveOrdered(
  LabState before,
  Intent action, {
  required String actionId,
}) {
  if (actionId == before.lastAction) return StepResult(before);
  if (actionId != before.actionId) {
    return StepResult(before, error: 'The world has changed. Choose again.');
  }
  final invalid = invalidReason(before, action);
  if (invalid != null) return StepResult(before, error: invalid);

  final tiles = Map<Cell, Terrain>.of(before.tiles);
  final fire = Map<Cell, int>.of(before.fire);
  final features = Map<Cell, Feature>.of(before.features);
  var actors = Map<String, Actor>.of(before.actors);
  var focus = before.focus, sample = before.sample;
  final events = <String>[];
  final seen = Set<String>.of(before.observations);
  final displaced = <String>{}, acted = <String>{};
  final beats = <CycleBeat>[];

  void observe(String message) {
    events.add(message);
    seen.add(message);
  }

  void harm(String id, int amount) {
    final actor = actors[id];
    if (actor == null || actor.hp == 0) return;
    final hp = math.max(0, actor.hp - amount);
    if (hp == 0 && id != 'hero') {
      actors.remove(id);
      events.add('A creature falls.');
    } else {
      actors[id] = actor.copy(hp: hp);
    }
  }

  LabState snapshot() => before.copy(
    actors: actors,
    tiles: tiles,
    fire: fire,
    features: features,
    focus: focus,
    sample: sample,
    observations: seen,
    events: events,
  );

  if (action.kind == ActionKind.move) {
    actors['hero'] = before.hero.copy(
      cell: before.hero.cell.toward(action.direction!),
    );
  } else if (action.kind == ActionKind.cast) {
    final spell = action.spell!;
    final cells = footprint(before, spell, action.direction!);
    focus -= spell.cost;
    events.add(spell.name);
    if (spell.magic == Magic.force) {
      for (final actor in before.creatures.where(
        (a) => cells.contains(a.cell),
      )) {
        // All displacement in one spell uses its start board: no push chains.
        if (canStep(
          before,
          actor.cell,
          action.direction!,
          movingId: actor.id,
        )) {
          actors[actor.id] = actor.copy(
            cell: actor.cell.toward(action.direction!),
          );
          displaced.add(actor.id);
          observe('Force moves its target and interrupts its action.');
        } else {
          observe('Blocked Force does not interrupt a committed action.');
        }
      }
      for (final entry in before.features.entries.where(
        (e) => e.value.movable && cells.contains(e.key),
      )) {
        if (canPushFeature(before, entry.key, action.direction!)) {
          moveFeature(features, entry.key, entry.key.toward(action.direction!));
          observe('Force moves the ${entry.value.kind.name} one tile.');
        } else {
          observe('The object cannot move into a blocked landing.');
        }
      }
    } else {
      for (final cell in cells) {
        final terrain = tiles[cell]!;
        if (spell.magic == Magic.heat) {
          for (final actor
              in actors.values.where((a) => a.cell == cell).toList()) {
            harm(actor.id, 2);
            observe('Heat harms actors in its marked cells at impact.');
          }
          if (combustible(terrain) ||
              features[cell]?.kind == FeatureKind.crate) {
            if (features[cell]?.kind == FeatureKind.crate) {
              removeMovable(features, cell);
              observe(
                'Heat consumes the wooden crate; its tile burns and opens.',
              );
            }
            if (terrain != Terrain.fire) {
              tiles[cell] = Terrain.fire;
              fire[cell] = 3;
            }
            observe('Heat ignites fuel and opens rooted overgrowth.');
          } else if (terrain == Terrain.ice) {
            tiles[cell] = Terrain.water;
            observe('Heat melts ice back into hazardous water.');
          }
        } else if (terrain == Terrain.water) {
          tiles[cell] = Terrain.ice;
          observe('Frozen water is safe to cross.');
        } else if (terrain == Terrain.fire) {
          tiles[cell] = Terrain.spent;
          fire.remove(cell);
          observe('Cold extinguishes fire before it spreads.');
        }
      }
    }
    if (events.length == 1) events.add('The spell has no effect here.');
  } else if (action.kind == ActionKind.interact) {
    if (sample == SampleStatus.ground) {
      sample = SampleStatus.carried;
      events.add('Sample collected. Return to the entrance.');
    } else if (sample == SampleStatus.carried) {
      sample = SampleStatus.returned;
      events.add('Sample returned intact.');
    }
  }
  updateGates(features, actors);
  if (action.kind != ActionKind.wait) {
    beats.add(
      CycleBeat(
        actorId: 'hero',
        action: action,
        before: before,
        after: snapshot(),
      ),
    );
  }

  for (final id in before.enemyOrder) {
    if (actors['hero']!.hp == 0) break;
    final actor = actors[id];
    if (actor == null) continue;
    acted.add(id);
    final old = before.actors[id]!, intent = old.intent;
    final start = snapshot();
    if (!displaced.contains(id)) {
      switch (intent.kind) {
        case ActionKind.move:
          if (stepIsOpen(
            tiles,
            actors.values,
            actor.cell,
            intent.direction!,
            movingId: id,
            features: features,
          )) {
            actors[id] = actor.copy(cell: actor.cell.toward(intent.direction!));
          }
        case ActionKind.strike:
          final target = intent.target!;
          if (actor.cell.distance(target) == 1 &&
              physicalContact(
                actor.cell,
                target,
                tiles,
                features,
                actors: actors,
              )) {
            for (final victim
                in actors.values.where((a) => a.cell == target).toList()) {
              harm(victim.id, 1);
              events.add('A committed strike lands.');
            }
          }
        case ActionKind.charge:
          final promised = chargePath(
            old,
            before.tiles,
            before.actors,
            before.features,
          );
          var reachable = true;
          var position = actor.cell;
          for (final cell in promised.cells) {
            if (!stepIsOpen(
              tiles,
              actors.values,
              position,
              intent.direction!,
              movingId: id,
              features: features,
            )) {
              reachable = false;
              break;
            }
            position = cell;
          }
          if (reachable) {
            actors[id] = actor.copy(cell: promised.destination);
            if (promised.contact != null &&
                physicalContact(
                  promised.destination,
                  promised.contact!,
                  tiles,
                  features,
                  actors: actors,
                )) {
              for (final victim
                  in actors.values
                      .where((a) => a.id != id && a.cell == promised.contact)
                      .toList()) {
                harm(victim.id, 2);
              }
            }
          }
          observe(
            'The charge commits to its path, then leaves a recovery window.',
          );
        case ActionKind.sweep:
          final current = actorRay(actor, tiles, features).toSet();
          for (final cell in actorRay(
            old,
            before.tiles,
            before.features,
          ).where(current.contains)) {
            for (final victim
                in actors.values.where((a) => a.cell == cell).toList()) {
              harm(victim.id, 2);
            }
          }
          observe(
            'The sentinel fires along its committed lane, then recovers.',
          );
        case ActionKind.wait:
        case ActionKind.windup:
        case ActionKind.recover:
          break;
        case ActionKind.cast:
        case ActionKind.interact:
          throw StateError('An enemy cannot perform a player action.');
      }
    }
    if (actors[id]?.behavior == Behavior.walker) {
      actors[id] = actors[id]!.copy(cursor: actor.cursor + 1);
    }
    updateGates(features, actors);
    if (!displaced.contains(id) && intent.kind != ActionKind.wait) {
      beats.add(
        CycleBeat(
          actorId: id,
          action: intent,
          before: start,
          after: snapshot(),
        ),
      );
    }
  }

  final environmentStart = snapshot();
  for (final entry in features.entries.toList()) {
    if (entry.value.kind == FeatureKind.crate &&
        tiles[entry.key] == Terrain.fire) {
      removeMovable(features, entry.key);
      observe(
        'Active fire consumes the wooden crate without refreshing its flames.',
      );
    }
  }
  for (final actor in actors.values.toList()) {
    if (tiles[actor.cell] == Terrain.water ||
        tiles[actor.cell] == Terrain.fire) {
      harm(actor.id, 1);
      observe(
        tiles[actor.cell] == Terrain.water
            ? 'Floodwater harms occupants once per step.'
            : 'Active fire harms occupants once per step.',
      );
    }
  }
  final sampleCell = sample == SampleStatus.carried
      ? actors['hero']!.cell
      : before.sampleOrigin;
  if (!before.clearThreat &&
      (sample == SampleStatus.ground || sample == SampleStatus.carried) &&
      tiles[sampleCell] == Terrain.fire) {
    sample = SampleStatus.destroyed;
    observe('Fire destroys exposed samples, including carried ones.');
  }
  final spread = <Cell>{};
  for (final source in before.fire.keys) {
    if (tiles[source] != Terrain.fire) continue;
    for (final direction in Direction.cardinals) {
      final cell = source.toward(direction);
      if (combustible(tiles[cell] ?? Terrain.wall) ||
          features[cell]?.kind == FeatureKind.crate) {
        spread.add(cell);
      }
    }
  }
  for (final cell in fire.keys.toList()) {
    final remaining = fire[cell]! - 1;
    if (remaining == 0) {
      fire.remove(cell);
      tiles[cell] = Terrain.spent;
    } else {
      fire[cell] = remaining;
    }
  }
  for (final cell in spread) {
    if (features[cell]?.kind == FeatureKind.crate) {
      removeMovable(features, cell);
    }
    tiles[cell] = Terrain.fire;
    fire[cell] = 3;
  }
  if (spread.isNotEmpty) {
    observe(
      'Fire spreads one cell outward; new flames become dangerous next step.',
    );
  }
  updateGates(features, actors);
  actors = advanceInhabitants(
    before,
    actors,
    tiles,
    features,
    displaced,
    acted: acted,
  );
  actors = chooseIntents(actors, tiles, features: features);
  final outcome = actors['hero']!.hp == 0 ? Outcome.defeat : Outcome.exploring;
  if (outcome == Outcome.defeat) {
    events.add('You fall. Reset the room to try again.');
  }
  if (events.isEmpty) {
    events.add(action.kind == ActionKind.wait ? 'You wait.' : 'You move.');
  }
  final next = snapshot().copy(
    step: before.step + 1,
    revision: before.revision + 1,
    lastAction: actionId,
    outcome: outcome,
  );
  beats.add(
    CycleBeat(actorId: 'environment', before: environmentStart, after: next),
  );
  return StepResult(next, accepted: true, beats: List.unmodifiable(beats));
}
