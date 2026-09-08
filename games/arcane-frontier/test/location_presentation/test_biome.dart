import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:arcane_frontier/location_presentation/production.dart';

// Test fixture only: opaque rust/salt flats, low angular basalt construction,
// hard red light pools and inset mineral plates; no production registration.
BiomeDefinition testBiome({
  SceneProjection projection = SceneProjection.orthographicSouth,
}) => BiomeDefinition(
  id: 'test-salt-foundry',
  assets: const {},
  projection: projection,
  ground: const WorldMaterial.solid(ui.Color(0xffaa6147)),
  structure: const WorldMaterial.solid(ui.Color(0xff343245)),
  backdrop: const WorldMaterial.solid(ui.Color(0xff271a39)),
  backdropTint: const ui.Color(0x00ffffff),
  capabilities: SceneCapability.values.toSet(),
  visibility: const VisibilityStyle(
    inwardWidth: 8,
    edgeBlur: 1,
    memoryColor: ui.Color(0x99201a33),
    memoryBlur: 1,
  ),
  architecture: const ArchitectureStyle(
    rise: 5,
    foregroundCapDepth: 3,
    doorHeight: 24,
    doorCurve: 0,
    doorCurveSkew: 0,
    jambWidth: 6,
    jambExtension: 0,
    jambRadius: 0,
    contact: StrokeStyle(ui.Color(0xff24162b), 6, blur: 1),
    capEdge: StrokeStyle(ui.Color(0xffbcd0e2), 2),
    capHighlight: StrokeStyle(ui.Color(0xffeaba9f), 1),
    faceTop: ui.Color(0xff635369),
    faceBottom: ui.Color(0xff201723),
    faceEdge: StrokeStyle(ui.Color(0xffd59572), 1),
    jambEdge: StrokeStyle(ui.Color(0xffcb9092), 1),
    threshold: StrokeStyle(ui.Color(0xffe8d8aa), 3),
    thresholdEdge: StrokeStyle(ui.Color(0xffed8844), 1),
    lintel: StrokeStyle(ui.Color(0xff82879e), 4),
    lintelShadow: StrokeStyle(ui.Color(0xff151322), 3, offset: ui.Offset(2, 2)),
    lintelHighlight: StrokeStyle(ui.Color(0xffdfc3af), 1),
  ),
);

// A different planner and drawing implementation use the public interface.
class MineralPlate extends SceneDrawing {
  const MineralPlate(this.at);
  final ui.Offset at;
  @override
  void paint(ui.Canvas c, Map<String, ui.Image> images) {
    c.drawPath(
      ui.Path()..addPolygon([
        at + const ui.Offset(-9, -4),
        at + const ui.Offset(1, -20),
        at + const ui.Offset(10, -6),
        at + const ui.Offset(3, 3),
      ], true),
      ui.Paint()..color = const ui.Color(0xffe4b8f2),
    );
  }
}

LocationVisualPlan testPlan(SceneGeometry geometry, int seed) {
  final rng = math.Random(seed);
  return LocationVisualPlan(
    biomeId: testBiome().id,
    surfaces: [
      SurfaceDrawing(
        SurfaceRole.ground,
        SceneStage.base,
        CompoundDrawing([
          for (var i = 0; i < 12; i++)
            RadialDrawing(
              center: ui.Offset(
                rng.nextDouble() * geometry.columns * 32,
                rng.nextDouble() * geometry.rows * 32,
              ),
              radius: 80 + rng.nextDouble() * 60,
              color: const ui.Color(0x99ea3525),
            ),
        ]),
      ),
    ],
    paths: const [],
    decorations: [
      for (final c
          in geometry.collision
              .difference(geometry.protectedFootprints)
              .take(4))
        DecorationPlacement(
          id: 'mineral-${c.x}-${c.y}',
          footprint: [c],
          supports: [c],
          drawing: MineralPlate(SceneGeometry.center(c)),
        ),
    ],
    objects: [
      for (final p in geometry.objectFootprints.entries)
        ObjectPlacement(
          id: p.key,
          footprint: p.value,
          anchor: SceneGeometry.center(p.value.first),
        ),
    ],
  );
}
