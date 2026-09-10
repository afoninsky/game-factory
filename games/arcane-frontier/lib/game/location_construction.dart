import 'dart:collection';

import 'laboratory.dart';

/// Geometry and interaction data ready for a future game-location factory.
///
/// This does not create a [LabState] or select a production renderer. It is the
/// stable boundary at which an approved location can later gain actors,
/// objectives, persistence and presentation without rebuilding navigation.
final class GameLocationConstruction {
  GameLocationConstruction({
    required this.id,
    required this.family,
    required this.seed,
    required Map<Cell, Terrain> tiles,
    required Map<Cell, Feature> features,
    required Set<Cell> walk,
    required Set<Cell> collision,
    required this.entry,
    required this.exit,
    required List<LocationInteractionPoint> interactions,
  }) : tiles = Map.unmodifiable(tiles),
       features = Map.unmodifiable(features),
       walk = Set.unmodifiable(walk),
       collision = Set.unmodifiable(collision),
       interactions = List.unmodifiable(interactions) {
    final errors = diagnostics;
    if (errors.isNotEmpty) {
      throw StateError(
        'Rejected game location construction: ${errors.join('; ')}',
      );
    }
  }

  final String id;
  final String family;
  final int seed;
  final Map<Cell, Terrain> tiles;
  final Map<Cell, Feature> features;
  final Set<Cell> walk;
  final Set<Cell> collision;
  final Cell entry;
  final Cell exit;
  final List<LocationInteractionPoint> interactions;

  bool isWalkable(Cell cell) =>
      walkable(tiles[cell] ?? Terrain.wall) &&
      !(features[cell]?.solid ?? false);

  Set<Cell> floodFill([Cell? start]) {
    final origin = start ?? entry;
    if (!walk.contains(origin)) return {};
    final reached = <Cell>{origin};
    final pending = Queue<Cell>()..add(origin);
    while (pending.isNotEmpty) {
      final current = pending.removeFirst();
      for (final direction in Direction.cardinals) {
        final next = current.toward(direction);
        if (walk.contains(next) && reached.add(next)) pending.add(next);
      }
    }
    return reached;
  }

  List<String> get diagnostics {
    final errors = <String>[];
    if (!walk.contains(entry) || !walk.contains(exit)) {
      errors.add('Entry and exit must be walkable');
    }
    if (walk.intersection(collision).isNotEmpty) {
      errors.add('Walk and collision overlap');
    }
    if (floodFill().length != walk.length) {
      errors.add('Walk cells are disconnected');
    }
    for (final cell in walk) {
      if (!isWalkable(cell)) {
        errors.add('Walk cell $cell is blocked by game data');
      }
    }
    for (final cell in collision) {
      if (isWalkable(cell)) {
        errors.add('Collision cell $cell is game-walkable');
      }
    }
    for (final interaction in interactions) {
      if (!walk.contains(interaction.approach) ||
          !collision.contains(interaction.cell) ||
          tiles[interaction.mount] != Terrain.wall ||
          interaction.mount.toward(interaction.direction) != interaction.cell ||
          interaction.cell.distance(interaction.approach) != 1 ||
          features[interaction.cell]?.device != true) {
        errors.add(
          '${interaction.id} is not mounted with a reachable approach',
        );
      }
    }
    return errors;
  }
}

final class LocationInteractionPoint {
  const LocationInteractionPoint({
    required this.id,
    required this.cell,
    required this.approach,
    required this.mount,
    required this.direction,
    required this.systemId,
  });

  final String id;
  final Cell cell;
  final Cell approach;
  final Cell mount;
  final Direction direction;
  final String systemId;
}
