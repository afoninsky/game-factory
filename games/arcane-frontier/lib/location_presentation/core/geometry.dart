import 'dart:ui' as ui;

import '../../game/laboratory.dart' show Cell, Direction;
export '../../game/laboratory.dart' show Cell, Direction;

/// Unioned topology: internal cell edges do not survive into painted contours.
class CellRegion {
  CellRegion(Iterable<Cell> source) : cells = Set.unmodifiable(source) {
    final rows = <int, List<int>>{};
    for (final cell in cells) {
      rows.putIfAbsent(cell.y, () => []).add(cell.x);
    }
    var joined = ui.Path();
    for (final entry in rows.entries) {
      final xs = entry.value..sort();
      var start = xs.first, end = start;
      void addRun() {
        joined = ui.Path.combine(
          ui.PathOperation.union,
          joined,
          ui.Path()..addRect(
            ui.Rect.fromLTWH(
              start * unit,
              entry.key * unit,
              (end - start + 1) * unit,
              unit,
            ),
          ),
        );
      }

      for (final x in xs.skip(1)) {
        if (x != end + 1) {
          addRun();
          start = x;
        }
        end = x;
      }
      addRun();
    }
    _path = joined..fillType = ui.PathFillType.evenOdd;
  }
  static const unit = 32.0;
  final Set<Cell> cells;
  late final ui.Path _path;
  ui.Path get path => ui.Path.from(_path);

  /// Maximal exposed south faces, including endings and recesses around holes.
  List<(ui.Offset, ui.Offset)> get southRuns {
    final rows = <int, List<int>>{};
    for (final c in cells) {
      if (!cells.contains(c.toward(Direction.south))) {
        rows.putIfAbsent(c.y + 1, () => []).add(c.x);
      }
    }
    final result = <(ui.Offset, ui.Offset)>[];
    for (final entry in rows.entries) {
      final xs = entry.value..sort();
      var start = xs.first, end = start;
      void add() => result.add((
        ui.Offset(start * unit, entry.key * unit),
        ui.Offset((end + 1) * unit, entry.key * unit),
      ));
      for (final x in xs.skip(1)) {
        if (x != end + 1) {
          add();
          start = x;
        }
        end = x;
      }
      add();
    }
    return result;
  }
}

/// A read-only presentation snapshot; it never derives or repairs navigation.
class SceneGeometry {
  SceneGeometry({
    required this.columns,
    required this.rows,
    required Iterable<Cell> ground,
    required Iterable<Cell> structure,
    required Iterable<Cell> walk,
    required Iterable<Cell> collision,
    required Iterable<Cell> routes,
    required Iterable<Cell> interactionClearance,
    required Iterable<SceneDoorway> doors,
    Map<String, Set<Cell>> objectFootprints = const {},
  }) : ground = Set.unmodifiable(ground),
       structure = Set.unmodifiable(structure),
       walk = Set.unmodifiable(walk),
       collision = Set.unmodifiable(collision),
       routes = Set.unmodifiable(routes),
       interactionClearance = Set.unmodifiable(interactionClearance),
       doors = List.unmodifiable(doors),
       objectFootprints = Map.unmodifiable(
         objectFootprints.map((k, v) => MapEntry(k, Set<Cell>.unmodifiable(v))),
       ) {
    if (columns < 1 || rows < 1 || columns > 128 || rows > 128) {
      throw UnsupportedError(
        'Presentation supports 1..128 columns/rows at one elevation.',
      );
    }
    final all = cells;
    if (this.ground.intersection(this.structure).isNotEmpty ||
        all.any((c) => c.x < 0 || c.y < 0 || c.x >= columns || c.y >= rows) ||
        !this.ground.containsAll(this.walk) ||
        !all.containsAll(this.collision) ||
        this.walk.intersection(this.collision).isNotEmpty ||
        !all.containsAll(this.routes) ||
        !all.containsAll(this.interactionClearance)) {
      throw ArgumentError(
        'Inconsistent presentation geometry; authoritative masks must be preserved.',
      );
    }
    if (this.doors.map((d) => d.id).toSet().length != this.doors.length) {
      throw ArgumentError('Doorway IDs must be unique.');
    }
    for (final d in this.doors) {
      if (!this.walk.containsAll(d.supports)) {
        throw ArgumentError('Doorway ${d.id} is not a walkable aperture.');
      }
    }
    for (final entry in this.objectFootprints.entries) {
      if (entry.key.isEmpty ||
          entry.value.isEmpty ||
          !all.containsAll(entry.value)) {
        throw ArgumentError(
          'Invalid authoritative object footprint: ${entry.key}',
        );
      }
    }
  }
  final int columns, rows;
  final Set<Cell> ground,
      structure,
      walk,
      collision,
      routes,
      interactionClearance;
  final List<SceneDoorway> doors;
  final Map<String, Set<Cell>> objectFootprints;
  Set<Cell> get cells => {...ground, ...structure};
  Set<Cell> get protectedFootprints => {
    ...routes,
    ...interactionClearance,
    for (final d in doors) ...d.supports,
    for (final footprint in objectFootprints.values) ...footprint,
  };
  ui.Rect get bounds =>
      ui.Rect.fromLTWH(-320, -320, columns * 32 + 640, rows * 32 + 640);
  static ui.Offset center(Cell cell) =>
      ui.Offset((cell.x + .5) * 32, (cell.y + .5) * 32);
}

/// One reciprocal straight aperture, in authored cell coordinates.
class SceneDoorway {
  SceneDoorway({
    required this.id,
    required this.direction,
    required Iterable<Cell> bankA,
    required Iterable<Cell> bankB,
  }) : bankA = List.unmodifiable(bankA),
       bankB = List.unmodifiable(bankB) {
    if (id.isEmpty ||
        !Direction.cardinals.contains(direction) ||
        this.bankA.isEmpty ||
        this.bankA.length != this.bankB.length ||
        this.bankA.toSet().length != this.bankA.length ||
        this.bankB.toSet().length != this.bankB.length ||
        !this.bankA.every((c) => this.bankB.contains(c.toward(direction)))) {
      throw UnsupportedError(
        'Doorways require unique reciprocal straight cardinal banks.',
      );
    }
    final horizontal =
        direction == Direction.north || direction == Direction.south;
    final axis = this.bankA.map((c) => horizontal ? c.x : c.y).toList()..sort();
    if (axis.last - axis.first + 1 != axis.length ||
        !this.bankA.every(
          (c) => horizontal
              ? c.y == this.bankA.first.y
              : c.x == this.bankA.first.x,
        )) {
      throw UnsupportedError(
        'Curved or discontinuous doorways are not supported.',
      );
    }
  }
  final String id;
  final Direction direction;
  final List<Cell> bankA, bankB;
  Set<Cell> get supports => {...bankA, ...bankB};

  /// A construction is depth-sorted at the southern end of its authored bank.
  /// Bank iteration order is not geometry.
  int get depthRow => bankA.map((c) => c.y).reduce((a, b) => a > b ? a : b);
}
