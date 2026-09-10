import '../game/laboratory.dart';
import '../game/location_construction.dart';
import 'conservatory_layers.dart';
import 'grid_location.dart';

/// Converts accepted authoring truth into game-facing geometry without
/// selecting it as the production location or constructing gameplay state.
abstract final class ConservatoryGameLocationAdapter {
  static GameLocationConstruction generate({
    required LocationFamily family,
    int seed = 41,
  }) => fromLayers(ConservatoryLayers.generate(family: family, seed: seed));

  static GameLocationConstruction fromLayers(ConservatoryLayers layers) {
    final location = layers.location;
    final id = 'buried-conservatory-${location.family.name}-${location.seed}';
    final tiles = <Cell, Terrain>{
      for (final cell in location.floor) cell: Terrain.ground,
      for (final cell in location.wall) cell: Terrain.wall,
    };
    final features = <Cell, Feature>{
      for (final obstacle in location.obstacles)
        for (final cell in obstacle.cells)
          cell: Feature(FeatureKind.stone, room: id),
      for (final fixture in location.fixtures)
        fixture.cell: Feature(
          FeatureKind.studyDevice,
          link: fixture.approach,
          room: id,
        ),
    };
    final construction = GameLocationConstruction(
      id: id,
      family: location.family.name,
      seed: location.seed,
      tiles: tiles,
      features: features,
      walk: location.walk,
      collision: location.collision,
      entry: location.entry,
      exit: location.exit,
      interactions: [
        for (final fixture in location.fixtures)
          LocationInteractionPoint(
            id: fixture.id,
            cell: fixture.cell,
            approach: fixture.approach,
            mount: fixture.mount,
            direction: fixture.direction,
            systemId: fixture.systemId,
          ),
      ],
    );
    if (construction.walk.length != location.walk.length ||
        construction.collision.length != location.collision.length) {
      throw StateError('Game construction changed authored movement masks');
    }
    return construction;
  }
}
