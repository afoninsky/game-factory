import '../../location_framework/grid_location.dart';
import '../core/geometry.dart';

/// Read-only bridge. No biome choice, placement, or navigation derivation here.
SceneGeometry sceneGeometryFromGrid(
  GridLocation location, {
  Map<String, Set<Cell>> objectFootprints = const {},
  Set<Cell> interactionClearance = const {},
}) => SceneGeometry(
  columns: location.columns,
  rows: location.rows,
  ground: location.floor,
  structure: location.wall,
  walk: location.walk,
  collision: location.collision,
  routes: {
    ...location.reserved,
    location.entry,
    location.exit,
    ...location.path(location.entry, location.exit),
  },
  interactionClearance: {
    ...interactionClearance,
    for (final f in location.fixtures) f.approach,
  },
  objectFootprints: objectFootprints,
  doors: [
    for (final d in location.doors)
      SceneDoorway(
        id: d.id,
        direction: d.direction,
        bankA: d.cellsA,
        bankB: d.cellsB,
      ),
  ],
);
