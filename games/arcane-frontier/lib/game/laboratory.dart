import 'dart:convert';
import 'dart:math' as math;

enum Direction {
  north(0, -1),
  east(1, 0),
  south(0, 1),
  west(-1, 0),
  northEast(1, -1),
  southEast(1, 1),
  southWest(-1, 1),
  northWest(-1, -1);

  const Direction(this.dx, this.dy);
  final int dx, dy;
  static const cardinals = [north, east, south, west];
  bool get diagonal => dx != 0 && dy != 0;
  String get label =>
      name.replaceAllMapped(RegExp(r'[A-Z]'), (m) => '-${m[0]!.toLowerCase()}');
  Direction get artFacing => diagonal ? (dx > 0 ? east : west) : this;
}

class Cell {
  const Cell(this.x, this.y);
  final int x, y;
  Cell toward(Direction d) => Cell(x + d.dx, y + d.dy);
  int distance(Cell other) => (x - other.x).abs() + (y - other.y).abs();
  List<int> toJson() => [x, y];
  factory Cell.fromJson(dynamic value) {
    final list = value as List<dynamic>;
    if (list.length != 2 || list.any((v) => v is! int || v.abs() > 64)) {
      throw const FormatException('Invalid cell');
    }
    return Cell(list[0] as int, list[1] as int);
  }
  @override
  bool operator ==(Object other) =>
      other is Cell && x == other.x && y == other.y;
  @override
  int get hashCode => Object.hash(x, y);
  @override
  String toString() => '$x,$y';
}

enum Terrain { ground, water, ice, fuel, roots, fire, spent, wall }

enum Magic { heat, cold, force }

enum Form { touch, line }

enum ActionKind { move, cast, strike, wait, interact }

enum Behavior { hero, defender, walker }

enum SampleStatus { ground, carried, destroyed, returned }

enum Outcome { exploring, success, defeat, sampleLost }

class Spell {
  const Spell(this.magic, this.form);
  final Magic magic;
  final Form form;
  int get cost => form == Form.touch ? 1 : 2;
  String get name => '${title(magic.name)} ${title(form.name)}';
  String get key => '${magic.name}/${form.name}';
  static List<Spell> get all => [
    for (final m in Magic.values)
      for (final f in Form.values) Spell(m, f),
  ];
  factory Spell.parse(String value) {
    final parts = value.split('/');
    return Spell(Magic.values.byName(parts[0]), Form.values.byName(parts[1]));
  }
  @override
  bool operator ==(Object other) =>
      other is Spell && magic == other.magic && form == other.form;
  @override
  int get hashCode => Object.hash(magic, form);
}

String title(String text) => '${text[0].toUpperCase()}${text.substring(1)}';

class Intent {
  const Intent(this.kind, {this.direction, this.spell, this.target});
  const Intent.wait() : this(ActionKind.wait);
  final ActionKind kind;
  final Direction? direction;
  final Spell? spell;
  final Cell? target;
  Map<String, dynamic> toJson() => {
    'kind': kind.name,
    'direction': direction?.name,
    'spell': spell?.key,
    'target': target?.toJson(),
  };
  factory Intent.fromJson(dynamic json) => Intent(
    ActionKind.values.byName(json['kind'] as String),
    direction: json['direction'] == null
        ? null
        : Direction.values.byName(json['direction'] as String),
    spell: json['spell'] == null ? null : Spell.parse(json['spell'] as String),
    target: json['target'] == null ? null : Cell.fromJson(json['target']),
  );
}

class Actor {
  Actor({
    required this.id,
    required this.cell,
    required this.hp,
    this.behavior = Behavior.defender,
    this.intent = const Intent.wait(),
    List<Intent> script = const [],
    this.cursor = 0,
  }) : script = List.unmodifiable(script);
  final String id;
  final Cell cell;
  final int hp;
  final Behavior behavior;
  final Intent intent;
  final List<Intent> script;
  final int cursor;
  Actor copy({Cell? cell, int? hp, Intent? intent, int? cursor}) => Actor(
    id: id,
    cell: cell ?? this.cell,
    hp: hp ?? this.hp,
    behavior: behavior,
    intent: intent ?? this.intent,
    script: script,
    cursor: cursor ?? this.cursor,
  );
  Map<String, dynamic> toJson() => {
    'id': id,
    'cell': cell.toJson(),
    'hp': hp,
    'behavior': behavior.name,
    'intent': intent.toJson(),
    'script': script.map((i) => i.toJson()).toList(),
    'cursor': cursor,
  };
  factory Actor.fromJson(dynamic j) => Actor(
    id: j['id'] as String,
    cell: Cell.fromJson(j['cell']),
    hp: j['hp'] as int,
    behavior: Behavior.values.byName(j['behavior'] as String),
    intent: Intent.fromJson(j['intent']),
    script: (j['script'] as List).map(Intent.fromJson).toList(),
    cursor: j['cursor'] as int,
  );
}

class LabState {
  LabState({
    required this.fixture,
    required this.runId,
    required Map<Cell, Terrain> tiles,
    required Map<String, Actor> actors,
    required this.entrance,
    required this.sampleOrigin,
    required List<Spell> prepared,
    this.focus = 12,
    this.step = 0,
    this.sample = SampleStatus.ground,
    this.outcome = Outcome.exploring,
    this.clearThreat = false,
    Map<Cell, int> fire = const {},
    Set<String> observations = const {},
    List<String> events = const [],
    this.lastAction = '',
  }) : tiles = Map.unmodifiable(tiles),
       actors = Map.unmodifiable(actors),
       prepared = List.unmodifiable(prepared),
       fire = Map.unmodifiable(fire),
       observations = Set.unmodifiable(observations),
       events = List.unmodifiable(events);
  final String fixture, runId, lastAction;
  final Map<Cell, Terrain> tiles;
  final Map<String, Actor> actors;
  final Map<Cell, int> fire;
  final Cell entrance, sampleOrigin;
  final List<Spell> prepared;
  final int focus, step;
  final SampleStatus sample;
  final Outcome outcome;
  final bool clearThreat;
  final Set<String> observations;
  final List<String> events;
  Actor get hero => actors['hero']!;
  Iterable<Actor> get creatures => actors.values.where((a) => a.id != 'hero');
  Terrain at(Cell cell) => tiles[cell] ?? Terrain.wall;
  Actor? occupant(Cell cell) {
    for (final actor in actors.values) {
      if (actor.cell == cell && actor.hp > 0) return actor;
    }
    return null;
  }

  Cell? get sampleCell =>
      clearThreat ||
          sample == SampleStatus.destroyed ||
          sample == SampleStatus.returned
      ? null
      : sample == SampleStatus.carried
      ? hero.cell
      : sampleOrigin;
  String get actionId => '$runId:${step + 1}';
  Map<String, dynamic> toJson() {
    final cells = tiles.keys.toList()
      ..sort((a, b) => a.y == b.y ? a.x.compareTo(b.x) : a.y.compareTo(b.y));
    final ids = actors.keys.toList()..sort();
    return {
      'version': 1,
      'fixture': fixture,
      'runId': runId,
      'lastAction': lastAction,
      'tiles': [
        for (final c in cells) [c.x, c.y, at(c).name, fire[c]],
      ],
      'actors': [for (final id in ids) actors[id]!.toJson()],
      'entrance': entrance.toJson(),
      'sampleOrigin': sampleOrigin.toJson(),
      'prepared': prepared.map((s) => s.key).toList(),
      'focus': focus,
      'step': step,
      'sample': sample.name,
      'outcome': outcome.name,
      'clearThreat': clearThreat,
      'observations': observations.toList()..sort(),
      'events': events,
    };
  }

  String encode() => jsonEncode(toJson());
  static LabState decode(String raw) {
    if (raw.length > 262144) throw const FormatException('Save too large');
    final j = jsonDecode(raw) as Map<String, dynamic>;
    if (j['version'] != 1) {
      throw const FormatException('Unsupported save version');
    }
    final tiles = <Cell, Terrain>{};
    final fire = <Cell, int>{};
    for (final row in j['tiles'] as List) {
      final c = Cell.fromJson([row[0], row[1]]);
      if (tiles.containsKey(c)) throw const FormatException('Duplicate cell');
      tiles[c] = Terrain.values.byName(row[2] as String);
      if (row[3] != null) fire[c] = row[3] as int;
    }
    final actorList = (j['actors'] as List).map(Actor.fromJson).toList();
    final state = LabState(
      fixture: j['fixture'] as String,
      runId: j['runId'] as String,
      tiles: tiles,
      actors: {for (final a in actorList) a.id: a},
      entrance: Cell.fromJson(j['entrance']),
      sampleOrigin: Cell.fromJson(j['sampleOrigin']),
      prepared: (j['prepared'] as List)
          .map((s) => Spell.parse(s as String))
          .toList(),
      focus: j['focus'] as int,
      step: j['step'] as int,
      sample: SampleStatus.values.byName(j['sample'] as String),
      outcome: Outcome.values.byName(j['outcome'] as String),
      clearThreat: j['clearThreat'] as bool,
      fire: fire,
      observations: (j['observations'] as List).cast<String>().toSet(),
      events: (j['events'] as List).cast<String>(),
      lastAction: j['lastAction'] as String,
    );
    if (state.runId.isEmpty ||
        state.runId.length > 100 ||
        state.step < 0 ||
        state.step > 1000000 ||
        state.focus < 0 ||
        state.focus > 12 ||
        tiles.isEmpty ||
        tiles.length > 1024 ||
        !state.actors.containsKey('hero') ||
        actorList.length != state.actors.length ||
        actorList.map((a) => a.cell).toSet().length != actorList.length ||
        actorList.any(
          (a) =>
              a.hp < 0 ||
              a.hp > 6 ||
              a.cursor < 0 ||
              a.cursor > state.step ||
              (a.id != 'hero' && (a.hp == 0 || a.behavior == Behavior.hero)) ||
              !validCreatureIntent(a.intent) ||
              a.script.any((i) => !validCreatureIntent(i)) ||
              !tiles.containsKey(a.cell) ||
              !walkable(state.at(a.cell)),
        ) ||
        state.hero.behavior != Behavior.hero ||
        state.prepared.length != 3 ||
        state.prepared.toSet().length != 3 ||
        fire.entries.any(
          (e) => state.at(e.key) != Terrain.fire || e.value < 1 || e.value > 3,
        ) ||
        tiles.entries.any(
          (e) => e.value == Terrain.fire && !fire.containsKey(e.key),
        ) ||
        !tiles.containsKey(state.entrance) ||
        !tiles.containsKey(state.sampleOrigin) ||
        (state.step == 0 && state.lastAction.isNotEmpty) ||
        (state.step > 0 &&
            state.lastAction != '${state.runId}:${state.step}')) {
      throw const FormatException('Inconsistent save');
    }
    final expected = state.hero.hp == 0
        ? Outcome.defeat
        : !state.clearThreat && state.sample == SampleStatus.destroyed
        ? Outcome.sampleLost
        : state.clearThreat && state.creatures.isEmpty
        ? Outcome.success
        : !state.clearThreat && state.sample == SampleStatus.returned
        ? Outcome.success
        : Outcome.exploring;
    final intents = chooseIntents(state.actors, state.tiles);
    if (state.outcome != expected ||
        (state.sample == SampleStatus.returned &&
            state.hero.cell != state.entrance) ||
        (state.clearThreat && state.sample != SampleStatus.ground) ||
        state.actors.values.any(
          (a) =>
              jsonEncode(a.intent.toJson()) !=
              jsonEncode(intents[a.id]!.intent.toJson()),
        )) {
      throw const FormatException('Inconsistent saved outcome or intention');
    }
    return state;
  }
}

bool walkable(Terrain t) => t != Terrain.wall && t != Terrain.roots;
bool combustible(Terrain t) => t == Terrain.fuel || t == Terrain.roots;

bool clearCorner(Cell from, Direction direction, bool Function(Cell) blocked) =>
    !direction.diagonal ||
    !blocked(Cell(from.x + direction.dx, from.y)) &&
        !blocked(Cell(from.x, from.y + direction.dy));

/// The same start-state physical graph governs navigation, movement and Force.
bool stepIsOpen(
  Map<Cell, Terrain> tiles,
  Iterable<Actor> actors,
  Cell from,
  Direction direction, {
  String? movingId,
}) {
  bool blocked(Cell cell) =>
      !walkable(tiles[cell] ?? Terrain.wall) ||
      actors.any((a) => a.id != movingId && a.cell == cell);
  return !blocked(from.toward(direction)) &&
      clearCorner(from, direction, blocked);
}

bool canStep(
  LabState state,
  Cell from,
  Direction direction, {
  String? movingId,
}) => stepIsOpen(
  state.tiles,
  state.actors.values,
  from,
  direction,
  movingId: movingId,
);

bool validCreatureIntent(Intent intent) => switch (intent.kind) {
  ActionKind.move =>
    intent.direction != null && intent.target == null && intent.spell == null,
  ActionKind.strike =>
    intent.target != null && intent.direction == null && intent.spell == null,
  ActionKind.wait =>
    intent.direction == null && intent.target == null && intent.spell == null,
  _ => false,
};

List<Cell> footprint(LabState state, Spell spell, Direction direction) {
  final cells = <Cell>[];
  var c = state.hero.cell;
  for (var n = 0; n < (spell.form == Form.touch ? 1 : 3); n++) {
    if (!clearCorner(c, direction, (p) => state.at(p) == Terrain.wall)) break;
    c = c.toward(direction);
    if (state.at(c) == Terrain.wall) break;
    cells.add(c);
  }
  return cells;
}

String? invalidReason(LabState state, Intent action) {
  if (state.outcome != Outcome.exploring) {
    return 'This study is complete. Restart or choose another.';
  }
  switch (action.kind) {
    case ActionKind.move:
      if (action.direction == null) return 'Choose a direction.';
      final c = state.hero.cell.toward(action.direction!);
      if (!walkable(state.at(c))) return 'The route is blocked.';
      if (state.occupant(c) != null) return 'That cell is occupied.';
      if (!canStep(
        state,
        state.hero.cell,
        action.direction!,
        movingId: 'hero',
      )) {
        return 'The diagonal corner is blocked.';
      }
    case ActionKind.cast:
      if (action.spell == null ||
          action.direction == null ||
          !state.prepared.contains(action.spell)) {
        return 'Prepare and choose a spell first.';
      }
      if (state.focus < action.spell!.cost) {
        return 'Not enough focus. Try another plan or restart.';
      }
      if (footprint(state, action.spell!, action.direction!).isEmpty) {
        return 'The spell cannot reach a cell in that direction.';
      }
    case ActionKind.interact:
      if (state.clearThreat ||
          !((state.sample == SampleStatus.ground &&
                  state.hero.cell == state.sampleOrigin) ||
              (state.sample == SampleStatus.carried &&
                  state.hero.cell == state.entrance))) {
        return 'Stand on the sample to collect it, or return it to the entrance.';
      }
    case ActionKind.wait:
      break;
    case ActionKind.strike:
      return 'Use a prepared spell.';
  }
  return null;
}

Map<String, Actor> chooseIntents(
  Map<String, Actor> actors,
  Map<Cell, Terrain> tiles,
) {
  final hero = actors['hero']!;
  final next = <String, Actor>{};
  for (final actor in actors.values) {
    var intent = const Intent.wait();
    if (actor.hp > 0 &&
        hero.hp > 0 &&
        actor.behavior == Behavior.defender &&
        actor.cell.distance(hero.cell) == 1) {
      intent = Intent(ActionKind.strike, target: hero.cell);
    } else if (actor.behavior == Behavior.walker &&
        actor.cursor < actor.script.length) {
      final planned = actor.script[actor.cursor];
      if (planned.kind == ActionKind.wait) intent = planned;
      if (planned.kind == ActionKind.strike &&
          planned.target != null &&
          actor.cell.distance(planned.target!) == 1) {
        intent = planned;
      }
      if (planned.kind == ActionKind.move && planned.direction != null) {
        if (stepIsOpen(
          tiles,
          actors.values,
          actor.cell,
          planned.direction!,
          movingId: actor.id,
        )) {
          intent = planned;
        }
      }
    }
    next[actor.id] = actor.copy(intent: intent);
  }
  return next;
}

class StepResult {
  const StepResult(this.state, {this.error, this.accepted = false});
  final LabState state;
  final String? error;
  final bool accepted;
}

StepResult resolve(LabState before, Intent action, {required String actionId}) {
  if (actionId == before.lastAction) return StepResult(before);
  if (actionId != before.actionId) {
    return StepResult(
      before,
      error: 'The world has changed. Choose the action again.',
    );
  }
  final invalid = invalidReason(before, action);
  if (invalid != null) return StepResult(before, error: invalid);
  final tiles = Map<Cell, Terrain>.of(before.tiles);
  final fire = Map<Cell, int>.of(before.fire);
  var actors = Map<String, Actor>.of(before.actors);
  final events = <String>[];
  final seen = Set<String>.of(before.observations);
  void observe(String text) {
    events.add(text);
    seen.add(text);
  }

  final pushed = <String>{};
  final damage = <String, int>{};
  void harm(String id, int amount) =>
      damage.update(id, (v) => v + amount, ifAbsent: () => amount);
  var focus = before.focus;
  final cast = action.kind == ActionKind.cast;
  final cells = cast
      ? footprint(before, action.spell!, action.direction!)
      : <Cell>[];
  if (cast) {
    focus -= action.spell!.cost;
    events.add('${action.spell!.name} · ${action.direction!.label}');
  }
  if (cast && action.spell!.magic == Magic.force) {
    if (!before.creatures.any((a) => cells.contains(a.cell))) {
      observe('Force finds no creature in its marked cells.');
    }
    for (final actor in before.creatures) {
      if (!cells.contains(actor.cell)) continue;
      final dest = actor.cell.toward(action.direction!);
      if (canStep(before, actor.cell, action.direction!, movingId: actor.id)) {
        actors[actor.id] = actor.copy(cell: dest);
        pushed.add(actor.id);
        observe('Force moves its target and interrupts its action.');
      } else {
        observe('Blocked Force does not interrupt a committed action.');
      }
    }
  }
  final moves = <String, Cell>{};
  for (final actor in before.actors.values) {
    final intent = actor.id == 'hero' ? action : actor.intent;
    if (pushed.contains(actor.id) || intent.kind != ActionKind.move) continue;
    final dest = actor.cell.toward(intent.direction!);
    if (canStep(before, actor.cell, intent.direction!, movingId: actor.id) &&
        stepIsOpen(
          tiles,
          actors.values,
          actor.cell,
          intent.direction!,
          movingId: actor.id,
        )) {
      moves[actor.id] = dest;
    }
  }
  for (final move in moves.entries) {
    if (moves.values.where((c) => c == move.value).length > 1) {
      observe('Two moves claim one cell; both stop.');
    } else {
      actors[move.key] = actors[move.key]!.copy(cell: move.value);
    }
  }
  if (cast && action.spell!.magic != Magic.force) {
    for (final cell in cells) {
      final terrain = tiles[cell]!;
      if (action.spell!.magic == Magic.heat) {
        for (final a in actors.values.where((a) => a.cell == cell)) {
          harm(a.id, 2);
          observe('Heat harms actors in its marked cells at impact.');
        }
        if (combustible(terrain)) {
          tiles[cell] = Terrain.fire;
          fire[cell] = 3;
          observe('Heat ignites fuel and opens rooted overgrowth.');
        }
        if (terrain == Terrain.ice) {
          tiles[cell] = Terrain.water;
          observe('Heat melts ice back into hazardous water.');
        }
      } else {
        if (terrain == Terrain.water) {
          tiles[cell] = Terrain.ice;
          observe('Frozen water is safe to cross.');
        }
        if (terrain == Terrain.fire) {
          tiles[cell] = Terrain.spent;
          fire.remove(cell);
          observe('Cold extinguishes fire before it spreads.');
        }
      }
    }
    if (action.spell!.magic == Magic.heat &&
        before.creatures.any(
          (a) => cells.contains(a.cell) && !cells.contains(actors[a.id]!.cell),
        )) {
      observe('A moving creature leaves Heat’s marked cells and evades it.');
    }
    if (events.length == 1) {
      observe('The spell causes no visible change in those cells.');
    }
  }
  for (final old in before.creatures) {
    if (pushed.contains(old.id) || old.intent.kind != ActionKind.strike) {
      continue;
    }
    if (!actors.values.any((a) => a.cell == old.intent.target)) {
      observe('The committed strike misses its now-empty cell.');
    }
    for (final target in actors.values.where(
      (a) => a.cell == old.intent.target,
    )) {
      harm(target.id, 1);
      events.add('A committed strike lands.');
    }
  }
  var sample = before.sample;
  final sampleCell = sample == SampleStatus.carried
      ? actors['hero']!.cell
      : before.sampleOrigin;
  for (final actor in actors.values) {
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
  if (!before.clearThreat &&
      (sample == SampleStatus.ground || sample == SampleStatus.carried) &&
      tiles[sampleCell] == Terrain.fire) {
    sample = SampleStatus.destroyed;
    observe('Fire destroys exposed samples, including carried ones.');
  }
  final spread = <Cell>{};
  for (final source in before.fire.keys) {
    if (tiles[source] != Terrain.fire) continue;
    for (final d in Direction.cardinals) {
      final target = source.toward(d);
      if (combustible(tiles[target] ?? Terrain.wall)) spread.add(target);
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
    tiles[cell] = Terrain.fire;
    fire[cell] = 3;
  }
  if (spread.isNotEmpty) {
    observe(
      'Fire spreads one cell outward; new flames become dangerous next step.',
    );
  }
  for (final old in actors.values.toList()) {
    final hp = math.max(0, old.hp - (damage[old.id] ?? 0));
    if (hp == 0 && old.id != 'hero') {
      actors.remove(old.id);
      events.add('A creature falls.');
    } else {
      actors[old.id] = old.copy(
        hp: hp,
        cursor: old.behavior == Behavior.walker ? old.cursor + 1 : old.cursor,
      );
    }
  }
  var outcome = Outcome.exploring;
  final hero = actors['hero']!;
  if (hero.hp == 0) {
    outcome = Outcome.defeat;
    events.add('You fall. Restart this study to try another plan.');
  } else if (sample == SampleStatus.destroyed && !before.clearThreat) {
    outcome = Outcome.sampleLost;
  } else if (before.clearThreat && actors.length == 1) {
    outcome = Outcome.success;
    events.add('Threat cleared. No experience points awarded.');
  } else if (action.kind == ActionKind.interact) {
    if (sample == SampleStatus.ground && hero.cell == before.sampleOrigin) {
      sample = SampleStatus.carried;
      events.add('Sample collected. Return to the entrance.');
    } else if (sample == SampleStatus.carried && hero.cell == before.entrance) {
      sample = SampleStatus.returned;
      outcome = Outcome.success;
      events.add('Sample returned intact.');
    }
  }
  if (events.isEmpty) {
    events.add(
      action.kind == ActionKind.wait
          ? 'You observe as the world takes one step.'
          : action.kind == ActionKind.move
          ? 'You move ${action.direction!.name}.'
          : 'The experiment has no visible effect.',
    );
  }
  actors = chooseIntents(actors, tiles);
  final next = LabState(
    fixture: before.fixture,
    runId: before.runId,
    tiles: tiles,
    actors: actors,
    entrance: before.entrance,
    sampleOrigin: before.sampleOrigin,
    prepared: before.prepared,
    focus: focus,
    step: before.step + 1,
    sample: sample,
    outcome: outcome,
    clearThreat: before.clearThreat,
    fire: fire,
    observations: seen,
    events: events.toSet().toList(),
    lastAction: actionId,
  );
  return StepResult(next, accepted: true);
}
