import 'content_catalog.dart';
import 'laboratory.dart';

class TrainingRoom {
  const TrainingRoom(
    this.id,
    this.name,
    this.subtitle,
    this.x,
    this.y,
    this.width,
    this.height,
    this.start,
  );
  final String id, name, subtitle;
  final int x, y, width, height;
  final Cell start;
  bool contains(Cell c) =>
      c.x >= x && c.y >= y && c.x < x + width && c.y < y + height;
  Cell get center => Cell(x + width ~/ 2, y + height ~/ 2);
}

const trainingRooms = [
  TrainingRoom(
    'hub',
    'The Hearth',
    'Prepare. Materialize. Experiment.',
    14,
    14,
    11,
    9,
    Cell(19, 19),
  ),
  TrainingRoom(
    'objects',
    'Matter workshop',
    'Wood, stone and the space between.',
    0,
    0,
    11,
    11,
    Cell(5, 9),
  ),
  TrainingRoom(
    'range',
    'Spell gallery',
    'A mark. A movement. A different result.',
    28,
    0,
    11,
    11,
    Cell(33, 9),
  ),
  TrainingRoom(
    'traps',
    'The Waterworks',
    'Make the world part of your plan.',
    0,
    27,
    11,
    11,
    Cell(5, 36),
  ),
  TrainingRoom(
    'arena',
    'The Proving Ground',
    'Read the intention. Choose your answer.',
    28,
    25,
    15,
    13,
    Cell(34, 36),
  ),
  TrainingRoom(
    'course',
    'Field course',
    'Bring the specimen home intact.',
    12,
    31,
    13,
    25,
    Cell(18, 33),
  ),
];
TrainingRoom trainingRoom(String id) => trainingRooms.firstWhere(
  (r) => r.id == id,
  orElse: () => throw ArgumentError('Choose an available training room.'),
);
TrainingRoom? roomAt(Cell cell) {
  for (final room in trainingRooms) {
    if (room.contains(cell)) return room;
  }
  return null;
}

const trainingEntrance = Cell(19, 19), courseSpecimen = Cell(20, 53);

LabState createTraining({required String runId, List<Spell>? prepared}) {
  if (prepared != null) _validateSpells(prepared);
  final tiles = <Cell, Terrain>{}, features = <Cell, Feature>{};
  void rectangle(int x, int y, int w, int h) {
    for (var dy = 0; dy < h; dy++) {
      for (var dx = 0; dx < w; dx++) {
        tiles[Cell(x + dx, y + dy)] = Terrain.ground;
      }
    }
  }

  for (final r in trainingRooms.where((r) => r.id != 'course')) {
    rectangle(r.x, r.y, r.width, r.height);
  }
  for (final y in [31, 40, 49]) {
    rectangle(12, y, 13, 7);
  }
  rectangle(18, 38, 2, 2);
  rectangle(18, 47, 2, 2);
  rectangle(5, 5, 29, 2);
  rectangle(19, 5, 2, 10);
  rectangle(5, 18, 30, 2);
  rectangle(5, 9, 2, 19);
  rectangle(34, 9, 2, 17);
  rectangle(19, 22, 2, 10);
  rectangle(10, 33, 19, 2);
  features[const Cell(18, 18)] = const Feature(
    FeatureKind.spellDevice,
    room: 'hub',
  );
  features[const Cell(20, 18)] = const Feature(
    FeatureKind.summonDevice,
    room: 'arena',
  );
  features[const Cell(18, 20)] = const Feature(
    FeatureKind.materialDevice,
    room: 'objects',
  );
  features[const Cell(20, 20)] = const Feature(
    FeatureKind.studyDevice,
    room: 'hub',
  );
  for (final r in trainingRooms.where((r) => r.id != 'hub')) {
    features[Cell(r.x + 1, r.y + 1)] = Feature(
      FeatureKind.summonDevice,
      room: r.id,
    );
    features[Cell(r.x + 3, r.y + 1)] = Feature(
      FeatureKind.spellDevice,
      room: r.id,
    );
  }
  features[const Cell(8, 1)] = const Feature(
    FeatureKind.materialDevice,
    room: 'objects',
  );
  for (var i = 0; i < Terrain.values.length; i++) {
    tiles[Cell(1 + i, 4)] = Terrain.values[i];
  }
  features[const Cell(4, 7)] = const Feature(
    FeatureKind.crate,
    room: 'objects',
  );
  features[const Cell(7, 7)] = const Feature(
    FeatureKind.stone,
    room: 'objects',
  );
  for (final cell in [
    const Cell(2, 29),
    const Cell(3, 29),
    const Cell(4, 29),
    const Cell(4, 30),
  ]) {
    tiles[cell] = Terrain.fuel;
  }
  features[const Cell(3, 30)] = const Feature(FeatureKind.crate, room: 'traps');
  for (var y = 28; y < 36; y++) {
    tiles[Cell(7, y)] = Terrain.wall;
  }
  tiles[const Cell(7, 32)] = Terrain.ground;
  features[const Cell(7, 32)] = const Feature(
    FeatureKind.gate,
    link: Cell(4, 32),
    room: 'traps',
  );
  features[const Cell(4, 32)] = const Feature(FeatureKind.plate, room: 'traps');
  features[const Cell(3, 32)] = const Feature(FeatureKind.stone, room: 'traps');
  for (var y = 29; y < 35; y++) {
    tiles[Cell(9, y)] = Terrain.water;
  }
  for (final cell in [
    const Cell(31, 29),
    const Cell(31, 30),
    const Cell(38, 31),
    const Cell(38, 32),
  ]) {
    tiles[cell] = Terrain.wall;
  }
  for (final cell in [
    const Cell(39, 28),
    const Cell(40, 28),
    const Cell(40, 29),
  ]) {
    tiles[cell] = Terrain.water;
  }
  for (var x = 15; x <= 21; x++) {
    tiles[Cell(x, 44)] = x >= 18 && x <= 19 ? Terrain.water : Terrain.roots;
  }
  tiles[const Cell(13, 44)] = Terrain.ground;
  tiles[const Cell(14, 44)] = Terrain.ground;
  features[const Cell(14, 44)] = const Feature(
    FeatureKind.gate,
    link: Cell(14, 42),
    room: 'course',
  );
  features[const Cell(14, 42)] = const Feature(
    FeatureKind.plate,
    room: 'course',
  );
  features[const Cell(13, 42)] = const Feature(
    FeatureKind.stone,
    room: 'course',
  );
  for (final cell in [const Cell(19, 52), const Cell(20, 52), courseSpecimen]) {
    tiles[cell] = Terrain.fuel;
  }
  final actors = <String, Actor>{
    'hero': Actor(
      id: 'hero',
      cell: trainingEntrance,
      hp: 6,
      behavior: Behavior.hero,
    ),
    'range-defender': Behavior.defender.definition!.materialize(
      'range-defender',
      const Cell(34, 4),
      'range',
    ),
    'range-walker': Behavior.walker.definition!.materialize(
      'range-walker',
      const Cell(33, 7),
      'range',
    ),
  };
  return LabState(
    fixture: 'training-annex',
    rulesVersion: orderedRulesVersion,
    runId: runId,
    tiles: tiles,
    actors: chooseIntents(actors, tiles, features: features),
    features: features,
    entrance: trainingEntrance,
    sampleOrigin: courseSpecimen,
    prepared:
        prepared ??
        const [
          Spell(Magic.heat, Form.touch),
          Spell(Magic.cold, Form.line),
          Spell(Magic.force, Form.touch),
        ],
    fire: {
      for (final e in tiles.entries.where((e) => e.value == Terrain.fire))
        e.key: 3,
    },
    events: const [
      'Welcome to the Hearth. Inspect a device, or walk into a room and experiment.',
    ],
  );
}

void _requireTraining(LabState state) {
  if (!state.training) throw ArgumentError('Open the training annex first.');
}

void _validateSpells(List<Spell> spells) {
  if (spells.length != 3 ||
      spells.toSet().length != 3 ||
      spells.any((s) => !GameContent.spells.contains(s))) {
    throw ArgumentError('Prepare three available spells.');
  }
}

LabState _setup(LabState before, LabState next, String event) => next.copy(
  revision: before.revision + 1,
  lastAction: before.actionId,
  events: [event],
  actors: chooseIntents(next.actors, next.tiles, features: next.features),
);

// A reset can restore a wall beneath a visitor from another room. Preserve
// that creature, moving only invalid/overlapping occupants to nearby safe floor.
Map<String, Actor> _settleActors(
  Map<String, Actor> actors,
  Map<Cell, Terrain> tiles,
  Map<Cell, Feature> features,
) {
  final settled = <String, Actor>{};
  final ids = actors.keys.where((id) => id != 'hero').toList()..sort();
  bool free(Cell c) =>
      walkable(tiles[c] ?? Terrain.wall) &&
      !(features[c]?.solid ?? false) &&
      !settled.values.any((a) => a.cell == c);
  for (final id in ['hero', ...ids]) {
    final actor = actors[id]!;
    if (free(actor.cell)) {
      settled[id] = actor;
      continue;
    }
    final room = roomAt(actor.cell);
    final candidates =
        tiles.keys
            .where(
              (c) =>
                  free(c) &&
                  tiles[c] != Terrain.fire &&
                  tiles[c] != Terrain.water,
            )
            .toList()
          ..sort((a, b) {
            final localA = room?.contains(a) == true ? 0 : 1;
            final localB = room?.contains(b) == true ? 0 : 1;
            if (localA != localB) return localA.compareTo(localB);
            final distance = actor.cell
                .distance(a)
                .compareTo(actor.cell.distance(b));
            return distance != 0
                ? distance
                : a.y != b.y
                ? a.y.compareTo(b.y)
                : a.x.compareTo(b.x);
          });
    if (candidates.isEmpty) {
      throw ArgumentError('The room has no safe space to reset.');
    }
    settled[id] = actor.copy(cell: candidates.first);
  }
  return settled;
}

LabState _restoreRoom(LabState before, String id, {required bool relocate}) {
  final room = trainingRoom(id);
  final original = createTraining(
    runId: before.runId,
    prepared: before.prepared,
  );
  final tiles = Map<Cell, Terrain>.of(before.tiles);
  final features = Map<Cell, Feature>.of(before.features);
  final fire = Map<Cell, int>.of(before.fire);
  final actors = Map<String, Actor>.of(before.actors)
    ..removeWhere((key, a) => key != 'hero' && a.group == id);
  tiles.addEntries(original.tiles.entries.where((e) => room.contains(e.key)));
  features.removeWhere((cell, _) => room.contains(cell));
  fire.removeWhere((cell, _) => room.contains(cell));
  features.addEntries(
    original.features.entries.where((e) => room.contains(e.key)),
  );
  fire.addEntries(original.fire.entries.where((e) => room.contains(e.key)));
  for (final a in original.creatures.where((a) => a.group == id)) {
    actors[a.id] = a;
  }
  if (relocate) actors['hero'] = before.hero.copy(cell: room.start, hp: 6);
  final settled = _settleActors(actors, tiles, features);
  updateGates(features, settled);
  return before.copy(
    tiles: tiles,
    features: features,
    fire: fire,
    actors: settled,
    focus: relocate ? 12 : before.focus,
    outcome: settled['hero']!.hp > 0 ? Outcome.exploring : Outcome.defeat,
    activeRoom: '',
    sample: id == 'course' ? SampleStatus.ground : before.sample,
  );
}

LabState resetTrainingRoom(
  LabState before,
  String id, {
  bool relocate = true,
  bool record = true,
}) {
  _requireTraining(before);
  final room = trainingRoom(id);
  final ended = before.activeRoom.isNotEmpty && before.activeRoom != id
      ? _endExercise(before)
      : before;
  final next = _restoreRoom(ended, id, relocate: relocate);
  return record
      ? _setup(
          before,
          next,
          '${room.name} restored. Live exercises ended; earlier observations are kept.',
        )
      : next;
}

LabState _endExercise(LabState before) => before.activeRoom.isEmpty
    ? before
    : _restoreRoom(before, before.activeRoom, relocate: false);

LabState prepareTraining(LabState before, List<Spell> spells) {
  _requireTraining(before);
  _validateSpells(spells);
  var next = _endExercise(before);
  final actors = Map<String, Actor>.of(next.actors)
    ..['hero'] = next.hero.copy(cell: trainingEntrance, hp: 6);
  next = next.copy(
    actors: _settleActors(actors, next.tiles, next.features),
    prepared: spells,
    focus: 12,
    outcome: Outcome.exploring,
    activeRoom: '',
  );
  return _setup(
    before,
    next,
    'Your repertoire is ready. The previous exercise has ended.',
  );
}

LabState materializeCreatures(
  LabState before,
  String id,
  List<Behavior> choices,
) {
  _requireTraining(before);
  if (choices.isEmpty ||
      choices.length > 3 ||
      choices.any((c) => c.definition == null)) {
    throw ArgumentError('Choose one to three creatures.');
  }
  final room = trainingRoom(id);
  if (id == 'hub') throw ArgumentError('Choose an exercise room.');
  var next = _restoreRoom(_endExercise(before), id, relocate: true);
  final actors = Map<String, Actor>.of(next.actors)
    ..removeWhere((key, a) => key != 'hero' && a.group == id);
  final candidates =
      <Cell>[
            for (var y = room.y + 3; y < room.y + room.height - 2; y++)
              for (var x = room.x + 2; x < room.x + room.width - 2; x++)
                Cell(x, y),
          ]
          .where(
            (c) =>
                !next.blocked(c) &&
                next.at(c) != Terrain.fire &&
                next.at(c) != Terrain.water &&
                c != courseSpecimen &&
                gridRange(c, next.hero.cell) >= 3 &&
                gridRange(c, next.hero.cell) <= 4 &&
                visibleTo(next.hero, c, next.tiles, next.features),
          )
          .toList()
        ..sort((a, b) {
          final range = gridRange(
            a,
            next.hero.cell,
          ).compareTo(gridRange(b, next.hero.cell));
          if (range != 0) return range;
          final column = (a.x - next.hero.cell.x).abs().compareTo(
            (b.x - next.hero.cell.x).abs(),
          );
          if (column != 0) return column;
          return a.y != b.y ? a.y.compareTo(b.y) : a.x.compareTo(b.x);
        });
  final placed = <Cell>[];
  for (var i = 0; i < choices.length; i++) {
    final cell = candidates.firstWhere(
      (c) =>
          !actors.values.any((a) => a.cell == c) &&
          placed.every((p) => gridRange(p, c) >= 2),
      orElse: () =>
          throw ArgumentError('The room has no safe materialization space.'),
    );
    final key = '$id-${before.revision + 1}-$i';
    actors[key] = choices[i].definition!.materialize(key, cell, id);
    placed.add(cell);
  }
  next = next.copy(actors: actors, activeRoom: id);
  return _setup(
    before,
    next,
    '${choices.map((c) => c.definition!.name).join(', ')} materialized in ${room.name}. Read their intentions.',
  );
}

String? invalidPlacement(
  LabState state,
  Cell cell,
  MaterialDefinition material,
) {
  if (!state.training) return 'Open the training annex first.';
  if (!GameContent.materials.any((entry) => entry.id == material.id)) {
    return 'Choose an available material.';
  }
  final room = trainingRoom('objects');
  if (!room.contains(cell) ||
      cell.x <= room.x ||
      cell.x >= room.x + room.width - 1 ||
      cell.y < room.y + 3 ||
      cell.y >= room.y + room.height - 1) {
    return 'Place it inside the marked workshop floor.';
  }
  if (cell == room.start ||
      cell == state.entrance ||
      cell == state.sampleOrigin ||
      state.occupant(cell) != null ||
      state.features[cell]?.movable == true ||
      state.features[cell]?.device == true ||
      state.features[cell]?.gate != null ||
      state.features[cell]?.kind == FeatureKind.plate) {
    return 'That tile is reserved or occupied.';
  }
  return null;
}

LabState placeTrainingMaterial(LabState before, Cell cell, String materialId) {
  _requireTraining(before);
  final material = GameContent.materials.firstWhere(
    (m) => m.id == materialId,
    orElse: () => throw ArgumentError('Choose an available material.'),
  );
  final error = invalidPlacement(before, cell, material);
  if (error != null) throw ArgumentError(error);
  var next = _endExercise(before);
  final restoredError = invalidPlacement(next, cell, material);
  if (restoredError != null) throw ArgumentError(restoredError);
  final features = Map<Cell, Feature>.of(next.features)..remove(cell);
  final tiles = Map<Cell, Terrain>.of(next.tiles);
  final fire = Map<Cell, int>.of(next.fire)..remove(cell);
  tiles[cell] = material.terrain ?? Terrain.ground;
  if (material.feature != null) {
    features[cell] = Feature(material.feature!, room: 'objects');
  }
  if (material.terrain == Terrain.fire) fire[cell] = 3;
  final actors = Map<String, Actor>.of(next.actors)
    ..['hero'] = next.hero.copy(cell: trainingRoom('objects').start, hp: 6);
  next = next.copy(
    features: features,
    tiles: tiles,
    fire: fire,
    actors: _settleActors(actors, tiles, features),
    focus: 12,
    activeRoom: '',
    outcome: Outcome.exploring,
  );
  return _setup(
    before,
    next,
    '${material.name} placed. The previous exercise has ended.',
  );
}
