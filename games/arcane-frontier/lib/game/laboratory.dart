import 'dart:convert';
import 'dart:collection';
import 'dart:math' as math;

part 'inhabitants.dart';
part 'ordered_cycle.dart';

const simultaneousRulesVersion = 'simultaneous-v1';
const orderedRulesVersion = 'ordered-v1';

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

enum ActionKind {
  move,
  cast,
  strike,
  wait,
  interact,
  windup,
  charge,
  sweep,
  recover,
}

enum Behavior {
  hero,
  defender,
  walker,
  pursuer,
  charger,
  sentinel,
  territorial,
}

enum FeatureKind {
  crate,
  stone,
  plate,
  gate,
  spellDevice,
  summonDevice,
  materialDevice,
  studyDevice,
}

class Feature {
  const Feature(
    this.kind, {
    this.link,
    this.open = false,
    this.room = '',
    this.floor,
  });
  final FeatureKind kind;
  final Cell? link;
  final bool open;
  final String room;
  final Feature? floor;
  Feature? get gate => kind == FeatureKind.gate
      ? this
      : floor?.kind == FeatureKind.gate
      ? floor
      : null;
  bool get movable => kind == FeatureKind.crate || kind == FeatureKind.stone;
  bool get solid =>
      kind != FeatureKind.plate && !(kind == FeatureKind.gate && open);
  bool get device => switch (kind) {
    FeatureKind.spellDevice ||
    FeatureKind.summonDevice ||
    FeatureKind.materialDevice ||
    FeatureKind.studyDevice => true,
    _ => false,
  };
  Feature withOpen(bool value) => Feature(
    kind,
    link: link,
    open: kind == FeatureKind.gate ? value : open,
    room: room,
    floor: floor?.kind == FeatureKind.gate ? floor!.withOpen(value) : floor,
  );
  Feature onFloor(Feature? base) =>
      Feature(kind, link: link, open: open, room: room, floor: base);
  Map<String, dynamic> toJson() => {
    'kind': kind.name,
    'link': link?.toJson(),
    'open': open,
    'room': room,
    if (floor != null) 'floor': floor!.toJson(),
  };
  factory Feature.fromJson(dynamic j) {
    if (j['floor'] != null && j['floor']['floor'] != null) {
      throw const FormatException('Nested objects');
    }
    final kind = FeatureKind.values.byName(j['kind'] as String);
    final floor = j['floor'] == null ? null : Feature.fromJson(j['floor']);
    if (floor != null &&
        kind != FeatureKind.crate &&
        kind != FeatureKind.stone) {
      throw const FormatException('Only movable objects cover mechanisms');
    }
    if (floor != null &&
        floor.kind != FeatureKind.gate &&
        floor.kind != FeatureKind.plate) {
      throw const FormatException('Invalid object floor');
    }
    return Feature(
      kind,
      link: j['link'] == null ? null : Cell.fromJson(j['link']),
      open: j['open'] as bool,
      room: j['room'] as String,
      floor: floor,
    );
  }
}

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
    this.phase = 0,
    this.heading,
    this.home,
    this.memory,
    this.memoryAge = 0,
    this.group = '',
  }) : script = List.unmodifiable(script);
  final String id;
  final Cell cell;
  final int hp;
  final Behavior behavior;
  final Intent intent;
  final List<Intent> script;
  final int cursor;
  final int phase, memoryAge;
  final Direction? heading;
  final Cell? home, memory;
  final String group;
  Actor copy({
    Cell? cell,
    int? hp,
    Intent? intent,
    int? cursor,
    int? phase,
    Direction? heading,
    Cell? memory,
    int? memoryAge,
    bool forget = false,
  }) => Actor(
    id: id,
    cell: cell ?? this.cell,
    hp: hp ?? this.hp,
    behavior: behavior,
    intent: intent ?? this.intent,
    script: script,
    cursor: cursor ?? this.cursor,
    phase: phase ?? this.phase,
    heading: heading ?? this.heading,
    home: home,
    memory: forget ? null : memory ?? this.memory,
    memoryAge: memoryAge ?? this.memoryAge,
    group: group,
  );
  Map<String, dynamic> toJson() => {
    'id': id,
    'cell': cell.toJson(),
    'hp': hp,
    'behavior': behavior.name,
    'intent': intent.toJson(),
    'script': script.map((i) => i.toJson()).toList(),
    'cursor': cursor,
    if (group.isNotEmpty || behavior.index >= Behavior.pursuer.index) ...{
      'phase': phase,
      'heading': heading?.name,
      'home': home?.toJson(),
      'memory': memory?.toJson(),
      'memoryAge': memoryAge,
      'group': group,
    },
  };
  factory Actor.fromJson(dynamic j) => Actor(
    id: j['id'] as String,
    cell: Cell.fromJson(j['cell']),
    hp: j['hp'] as int,
    behavior: Behavior.values.byName(j['behavior'] as String),
    intent: Intent.fromJson(j['intent']),
    script: (j['script'] as List).map(Intent.fromJson).toList(),
    cursor: j['cursor'] as int,
    phase: j['phase'] as int? ?? 0,
    heading: j['heading'] == null
        ? null
        : Direction.values.byName(j['heading'] as String),
    home: j['home'] == null ? null : Cell.fromJson(j['home']),
    memory: j['memory'] == null ? null : Cell.fromJson(j['memory']),
    memoryAge: j['memoryAge'] as int? ?? 0,
    group: j['group'] as String? ?? '',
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
    Map<Cell, Feature> features = const {},
    this.activeRoom = '',
    this.rulesVersion = simultaneousRulesVersion,
    List<String>? enemyOrder,
    int? revision,
  }) : tiles = Map.unmodifiable(tiles),
       actors = Map.unmodifiable(actors),
       prepared = List.unmodifiable(prepared),
       fire = Map.unmodifiable(fire),
       observations = Set.unmodifiable(observations),
       events = List.unmodifiable(events),
       features = Map.unmodifiable(features),
       enemyOrder = List.unmodifiable(
         enemyOrder ?? actors.keys.where((id) => id != 'hero'),
       ),
       revision = revision ?? step;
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
  final Map<Cell, Feature> features;
  final String activeRoom;
  final int revision;
  final String rulesVersion;
  final List<String> enemyOrder;
  bool get ordered => rulesVersion == orderedRulesVersion;
  bool get training => fixture == 'training-annex';
  bool blocked(Cell cell) =>
      !walkable(at(cell)) || (features[cell]?.solid ?? false);
  bool stoneBlocks(Cell cell) =>
      at(cell) == Terrain.wall || features[cell]?.gate?.open == false;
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
  String get actionId => '$runId:${revision + 1}';
  LabState copy({
    Map<Cell, Terrain>? tiles,
    Map<String, Actor>? actors,
    Map<Cell, Feature>? features,
    Map<Cell, int>? fire,
    List<Spell>? prepared,
    int? focus,
    int? step,
    int? revision,
    String? lastAction,
    String? activeRoom,
    SampleStatus? sample,
    Outcome? outcome,
    Set<String>? observations,
    List<String>? events,
  }) => LabState(
    fixture: fixture,
    runId: runId,
    tiles: tiles ?? this.tiles,
    actors: actors ?? this.actors,
    entrance: entrance,
    sampleOrigin: sampleOrigin,
    prepared: prepared ?? this.prepared,
    focus: focus ?? this.focus,
    step: step ?? this.step,
    revision: revision ?? this.revision,
    sample: sample ?? this.sample,
    outcome: outcome ?? this.outcome,
    clearThreat: clearThreat,
    fire: fire ?? this.fire,
    observations: observations ?? this.observations,
    events: events ?? this.events,
    lastAction: lastAction ?? this.lastAction,
    features: features ?? this.features,
    activeRoom: activeRoom ?? this.activeRoom,
    rulesVersion: rulesVersion,
    enemyOrder: [
      for (final id in enemyOrder)
        if ((actors ?? this.actors).containsKey(id)) id,
      ...((actors ?? this.actors).keys
          .where((id) => id != 'hero' && !enemyOrder.contains(id))
          .toList()
        ..sort()),
    ],
  );
  Map<String, dynamic> toJson() {
    final cells = tiles.keys.toList()
      ..sort((a, b) => a.y == b.y ? a.x.compareTo(b.x) : a.y.compareTo(b.y));
    final ids = actors.keys.toList()..sort();
    return {
      'version': ordered
          ? 3
          : training
          ? 2
          : 1,
      if (ordered) ...{'rulesVersion': rulesVersion, 'enemyOrder': enemyOrder},
      if (training) ...{
        'revision': revision,
        'activeRoom': activeRoom,
        'features': [
          for (final c in cells.where(features.containsKey))
            [c.toJson(), features[c]!.toJson()],
        ],
      },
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
    try {
      return _decode(raw);
    } on TypeError {
      throw const FormatException('Invalid save structure');
    } on ArgumentError {
      throw const FormatException('Invalid save value');
    }
  }

  static LabState _decode(String raw) {
    if (raw.length > 524288) throw const FormatException('Save too large');
    final j = jsonDecode(raw) as Map<String, dynamic>;
    if (j['version'] != 1 && j['version'] != 2 && j['version'] != 3) {
      throw const FormatException('Unsupported save version');
    }
    if (j['fixture'] is! String ||
        [
          'tiles',
          'actors',
          'prepared',
          'observations',
          'events',
        ].any((key) => j[key] is! List) ||
        ((j['version'] == 2 || j['version'] == 3) &&
            (j['fixture'] != 'training-annex' ||
                j['features'] is! List ||
                j['revision'] is! int ||
                j['activeRoom'] is! String))) {
      throw const FormatException('Incomplete save structure');
    }
    if (j['version'] == 3 &&
        (j['rulesVersion'] != orderedRulesVersion ||
            j['enemyOrder'] is! List)) {
      throw const FormatException('Unsupported training rules');
    }
    if (j['version'] != 3 &&
        (j.containsKey('rulesVersion') || j.containsKey('enemyOrder'))) {
      throw const FormatException('Rules do not match save version');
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
    final features = <Cell, Feature>{};
    for (final f in j['features'] as List? ?? []) {
      final cell = Cell.fromJson(f[0]);
      if (features.containsKey(cell)) {
        throw const FormatException('Duplicate object');
      }
      features[cell] = Feature.fromJson(f[1]);
    }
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
      revision: j['revision'] as int?,
      features: features,
      activeRoom: j['activeRoom'] as String? ?? '',
      rulesVersion: j['version'] == 3
          ? orderedRulesVersion
          : simultaneousRulesVersion,
      enemyOrder: j['version'] == 3
          ? (j['enemyOrder'] as List).cast<String>()
          : null,
    );
    if (state.runId.isEmpty ||
        state.runId.length > 100 ||
        state.step < 0 ||
        state.step > 1000000 ||
        state.focus < 0 ||
        state.focus > 12 ||
        tiles.isEmpty ||
        tiles.length > (state.training ? 4096 : 1024) ||
        (state.training != (j['version'] != 1)) ||
        (state.ordered &&
            (state.enemyOrder.length != state.creatures.length ||
                state.enemyOrder.toSet().length != state.enemyOrder.length ||
                state.enemyOrder.any(
                  (id) => id == 'hero' || !state.actors.containsKey(id),
                ))) ||
        state.revision < state.step ||
        state.revision > 2000000 ||
        (!state.training &&
            (features.isNotEmpty ||
                state.activeRoom.isNotEmpty ||
                state.revision != state.step ||
                actorList.any(
                  (a) =>
                      a.behavior.index >= Behavior.pursuer.index ||
                      a.group.isNotEmpty,
                ))) ||
        (state.activeRoom.isNotEmpty &&
            (state.activeRoom == 'hub' ||
                !features.values.any(
                  (f) =>
                      f.kind == FeatureKind.summonDevice &&
                      f.room == state.activeRoom,
                ))) ||
        features.entries.any(
          (e) =>
              !tiles.containsKey(e.key) ||
              !walkable(state.at(e.key)) ||
              !_validFeature(e.value, features),
        ) ||
        !state.actors.containsKey('hero') ||
        actorList.length != state.actors.length ||
        actorList.map((a) => a.cell).toSet().length != actorList.length ||
        actorList.any(
          (a) =>
              a.hp < 0 ||
              a.hp > 6 ||
              a.cursor < 0 ||
              a.cursor > state.step ||
              a.phase < 0 ||
              a.phase > 2 ||
              a.memoryAge < 0 ||
              a.memoryAge > 2 ||
              (a.home != null && !tiles.containsKey(a.home)) ||
              (a.memory != null && !tiles.containsKey(a.memory)) ||
              (a.phase == 1 &&
                  (a.behavior == Behavior.charger ||
                      a.behavior == Behavior.sentinel) &&
                  a.heading == null) ||
              (state.features[a.cell]?.solid ?? false) ||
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
        (state.revision == 0 && state.lastAction.isNotEmpty) ||
        (state.revision > 0 &&
            state.lastAction != '${state.runId}:${state.revision}')) {
      throw const FormatException('Inconsistent save');
    }
    final expected = state.hero.hp == 0
        ? Outcome.defeat
        : !state.training &&
              !state.clearThreat &&
              state.sample == SampleStatus.destroyed
        ? Outcome.sampleLost
        : !state.training && state.clearThreat && state.creatures.isEmpty
        ? Outcome.success
        : !state.training &&
              !state.clearThreat &&
              state.sample == SampleStatus.returned
        ? Outcome.success
        : Outcome.exploring;
    final intents = chooseIntents(
      state.actors,
      state.tiles,
      features: state.features,
    );
    if (state.outcome != expected ||
        (!state.training &&
            state.sample == SampleStatus.returned &&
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

bool _validFeature(Feature feature, Map<Cell, Feature> features) {
  if (feature.room.length > 40 || (!feature.movable && feature.floor != null)) {
    return false;
  }
  if (feature.kind == FeatureKind.gate) {
    final plate = features[feature.link];
    return feature.link != null &&
        (plate?.kind == FeatureKind.plate ||
            plate?.floor?.kind == FeatureKind.plate);
  }
  return feature.link == null &&
      !feature.open &&
      (feature.floor == null || _validFeature(feature.floor!, features));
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
  Map<Cell, Feature> features = const {},
}) {
  bool blocked(Cell cell) =>
      !walkable(tiles[cell] ?? Terrain.wall) ||
      (features[cell]?.solid ?? false) ||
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
  features: state.features,
);

bool validCreatureIntent(Intent intent) => switch (intent.kind) {
  ActionKind.move =>
    intent.direction != null && intent.target == null && intent.spell == null,
  ActionKind.strike =>
    intent.target != null && intent.direction == null && intent.spell == null,
  ActionKind.wait =>
    intent.direction == null && intent.target == null && intent.spell == null,
  ActionKind.windup || ActionKind.charge || ActionKind.sweep =>
    intent.direction != null && intent.target == null && intent.spell == null,
  ActionKind.recover =>
    intent.direction == null && intent.target == null && intent.spell == null,
  _ => false,
};

List<Cell> footprint(LabState state, Spell spell, Direction direction) {
  final cells = <Cell>[];
  var c = state.hero.cell;
  for (var n = 0; n < (spell.form == Form.touch ? 1 : 3); n++) {
    if (!clearCorner(c, direction, state.stoneBlocks)) break;
    c = c.toward(direction);
    if (state.stoneBlocks(c)) break;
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
      if (state.blocked(c)) return 'The route is blocked.';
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
      if (state.ordered && action.target != null) {
        return 'Use Force to move an object.';
      }
      if (state.training &&
          action.target != null &&
          state.features[action.target]?.movable == true) {
        if (state.hero.cell.distance(action.target!) != 1) {
          return 'Stand beside the object to push it.';
        }
        final d = Direction.cardinals.firstWhere(
          (d) => state.hero.cell.toward(d) == action.target,
        );
        if (!canPushFeature(state, action.target!, d)) {
          return 'The object has no open landing.';
        }
        break;
      }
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
    case ActionKind.windup:
    case ActionKind.charge:
    case ActionKind.sweep:
    case ActionKind.recover:
      return 'Use a prepared spell.';
  }
  return null;
}

Map<String, Actor> chooseIntents(
  Map<String, Actor> actors,
  Map<Cell, Terrain> tiles, {
  Map<Cell, Feature> features = const {},
}) {
  final hero = actors['hero']!;
  final next = <String, Actor>{};
  for (final actor in actors.values) {
    var intent = const Intent.wait();
    if (actor.behavior.index >= Behavior.pursuer.index &&
        actor.hp > 0 &&
        hero.hp > 0) {
      next[actor.id] = actor.copy(
        intent: inhabitantIntent(actor, actors, tiles, features),
      );
      continue;
    }
    if (actor.hp > 0 &&
        hero.hp > 0 &&
        actor.behavior == Behavior.defender &&
        actor.cell.distance(hero.cell) == 1) {
      intent = Intent(ActionKind.strike, target: hero.cell);
    } else if (actor.behavior == Behavior.walker &&
        actor.script.isNotEmpty &&
        (actor.cursor < actor.script.length || actor.group.isNotEmpty)) {
      final planned = actor.script[actor.cursor % actor.script.length];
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
          features: features,
        )) {
          intent = planned;
        }
      }
    }
    next[actor.id] = actor.copy(intent: intent);
  }
  return next;
}

class CycleBeat {
  const CycleBeat({
    required this.actorId,
    this.action,
    required this.before,
    required this.after,
  });
  final String actorId;
  final Intent? action;
  final LabState before, after;
}

class StepResult {
  const StepResult(
    this.state, {
    this.error,
    this.accepted = false,
    this.beats = const [],
  });
  final LabState state;
  final String? error;
  final bool accepted;
  final List<CycleBeat> beats;
}

StepResult resolve(LabState before, Intent action, {required String actionId}) {
  if (before.ordered) {
    return _resolveOrdered(before, action, actionId: actionId);
  }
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
  final features = Map<Cell, Feature>.of(before.features);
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
    if (!before.creatures.any((a) => cells.contains(a.cell)) &&
        !before.features.entries.any(
          (e) => cells.contains(e.key) && e.value.movable,
        )) {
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
  }
  if (action.kind == ActionKind.interact &&
      action.target != null &&
      before.features[action.target]?.movable == true) {
    final d = Direction.cardinals.firstWhere(
      (d) => before.hero.cell.toward(d) == action.target,
    );
    final object = features[action.target]!;
    moveFeature(features, action.target!, action.target!.toward(d));
    observe('You push the ${object.kind.name}; the world takes one step.');
  }
  final moves = <String, Cell>{};
  final charges = <String, ChargePath>{};
  for (final actor in before.actors.values) {
    final intent = actor.id == 'hero' ? action : actor.intent;
    if (!pushed.contains(actor.id) && intent.kind == ActionKind.charge) {
      final path = chargePath(
        actor,
        before.tiles,
        before.actors,
        before.features,
      );
      charges[actor.id] = path;
      final reachable = chargePath(actor, tiles, actors, features);
      if (path.destination != actor.cell &&
          reachable.destination == path.destination &&
          reachable.cells.length == path.cells.length) {
        moves[actor.id] = path.destination;
      }
      continue;
    }
    if (pushed.contains(actor.id) || intent.kind != ActionKind.move) continue;
    final dest = actor.cell.toward(intent.direction!);
    if (canStep(before, actor.cell, intent.direction!, movingId: actor.id) &&
        stepIsOpen(
          tiles,
          actors.values,
          actor.cell,
          intent.direction!,
          movingId: actor.id,
          features: features,
        )) {
      moves[actor.id] = dest;
    }
  }
  for (final move in moves.entries) {
    if (moves.entries.any(
      (other) =>
          other.key != move.key &&
          (other.value == move.value ||
              (charges[move.key]?.cells.contains(other.value) ?? false) ||
              (charges[other.key]?.cells.contains(move.value) ?? false) ||
              (charges.containsKey(move.key) &&
                  charges.containsKey(other.key) &&
                  charges[move.key]!.cells.any(
                    charges[other.key]!.cells.contains,
                  ))),
    )) {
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
        if (combustible(terrain) || features[cell]?.kind == FeatureKind.crate) {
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
    if (!pushed.contains(old.id) && old.intent.kind == ActionKind.sweep) {
      for (final cell in actorRay(old, before.tiles, before.features)) {
        for (final target in actors.values.where((a) => a.cell == cell)) {
          harm(target.id, 2);
        }
      }
      observe('The sentinel fires along its committed lane, then recovers.');
      continue;
    }
    if (!pushed.contains(old.id) && old.intent.kind == ActionKind.charge) {
      final path = charges[old.id]!;
      if (actors[old.id]!.cell == path.destination &&
          path.contact != null &&
          physicalContact(
            actors[old.id]!.cell,
            path.contact!,
            tiles,
            features,
            actors: actors,
          )) {
        for (final target in actors.values.where(
          (a) => a.id != old.id && a.cell == path.contact,
        )) {
          harm(target.id, 2);
        }
      }
      observe('The charge commits to its path, then leaves a recovery window.');
      continue;
    }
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
  for (final entry in features.entries.toList()) {
    if (entry.value.kind == FeatureKind.crate &&
        tiles[entry.key] == Terrain.fire) {
      removeMovable(features, entry.key);
      observe(
        'Active fire consumes the wooden crate without refreshing its flames.',
      );
    }
  }
  updateGates(features, actors);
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
      if (combustible(tiles[target] ?? Terrain.wall) ||
          features[target]?.kind == FeatureKind.crate) {
        spread.add(target);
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
  // Hazards can remove a doorway occupant or a weight. This cleanup changes
  // only the next step's blockers; this step used the gates at its start.
  updateGates(features, actors);
  var outcome = Outcome.exploring;
  final hero = actors['hero']!;
  if (hero.hp == 0) {
    outcome = Outcome.defeat;
    events.add('You fall. Restart this study to try another plan.');
  } else if (!before.training &&
      sample == SampleStatus.destroyed &&
      !before.clearThreat) {
    outcome = Outcome.sampleLost;
  } else if (!before.training && before.clearThreat && actors.length == 1) {
    outcome = Outcome.success;
    events.add('Threat cleared. No experience points awarded.');
  } else if (action.kind == ActionKind.interact && action.target == null) {
    if (sample == SampleStatus.ground && hero.cell == before.sampleOrigin) {
      sample = SampleStatus.carried;
      events.add('Sample collected. Return to the entrance.');
    } else if (sample == SampleStatus.carried && hero.cell == before.entrance) {
      sample = SampleStatus.returned;
      outcome = before.training ? Outcome.exploring : Outcome.success;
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
  actors = advanceInhabitants(before, actors, tiles, features, pushed);
  actors = chooseIntents(actors, tiles, features: features);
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
    features: features,
    activeRoom: before.activeRoom,
    revision: before.revision + 1,
  );
  return StepResult(next, accepted: true);
}

bool canPushFeature(LabState state, Cell from, Direction direction) =>
    state.features[from]?.movable == true && canStep(state, from, direction);

void updateGates(Map<Cell, Feature> features, Map<String, Actor> actors) {
  for (final entry in features.entries.toList()) {
    if (entry.value.gate == null) continue;
    final plate = entry.value.gate!.link;
    final weighted = plate != null && features[plate]?.movable == true;
    final occupied =
        entry.value.movable || actors.values.any((a) => a.cell == entry.key);
    features[entry.key] = entry.value.withOpen(weighted || occupied);
  }
}

void removeMovable(Map<Cell, Feature> features, Cell cell) {
  final floor = features[cell]?.floor;
  features.remove(cell);
  if (floor != null) features[cell] = floor;
}

void moveFeature(Map<Cell, Feature> features, Cell from, Cell to) {
  final item = features[from]!, base = features[to];
  removeMovable(features, from);
  features[to] = item.onFloor(base);
}
