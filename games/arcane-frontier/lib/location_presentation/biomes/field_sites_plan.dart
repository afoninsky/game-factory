import 'dart:math' as math;
import 'dart:ui' as ui;

import '../../location_framework/conservatory_layers.dart';
import '../core/biome.dart';
import '../core/geometry.dart';
import '../core/plan.dart';
import 'field_sites.dart';

/// Distinct deterministic dressing for the two non-Glasshouse campaign sites.
/// It only reads generated geometry; collision and interaction placement remain
/// authoritative game data.
LocationVisualPlan planFieldSite(
  SceneGeometry geometry,
  ConservatoryLayers layers,
  BiomeDefinition biome,
) {
  if (biome.id != refugeBiome.id && biome.id != serviceCourtBiome.id) {
    throw ArgumentError('No field-site plan exists for ${biome.id}.');
  }
  final refuge = biome.id == refugeBiome.id;
  final random = math.Random(layers.location.seed ^ (refuge ? 0x193d : 0x72a1));
  final wear = <SceneDrawing>[];
  for (var i = 0; i < 72; i++) {
    wear.add(
      RadialDrawing(
        center: ui.Offset(
          random.nextDouble() * geometry.bounds.right,
          random.nextDouble() * geometry.bounds.bottom,
        ),
        radius: 34 + random.nextDouble() * 96,
        color: refuge
            ? (i.isEven
                  ? const ui.Color(0x2d5f6d45)
                  : const ui.Color(0x247c693e))
            : (i.isEven
                  ? const ui.Color(0x2d394c4b)
                  : const ui.Color(0x245f432d)),
      ),
    );
  }

  final availableWalls =
      geometry.collision
          .where((cell) => !geometry.protectedFootprints.contains(cell))
          .toList()
        ..sort((a, b) => a.y == b.y ? a.x.compareTo(b.x) : a.y.compareTo(b.y));
  final decorations = <DecorationPlacement>[];
  if (availableWalls.isNotEmpty) {
    final count = math.min(refuge ? 8 : 7, availableWalls.length);
    for (var i = 0; i < count; i++) {
      final index = ((i + .5) * availableWalls.length / count).floor().clamp(
        0,
        availableWalls.length - 1,
      );
      final cell = availableWalls[index];
      final alternate = i.isOdd;
      final asset = refuge
          ? (alternate ? 'refuge_lantern' : 'refuge_boulders')
          : (alternate ? 'court_column' : 'court_pipes');
      decorations.add(
        DecorationPlacement(
          id: '${biome.id}-dressing-$i',
          footprint: [cell],
          supports: [cell],
          drawing: SpriteDrawing(
            asset: asset,
            anchor:
                SceneGeometry.center(cell) +
                ui.Offset(random.nextDouble() * 8 - 4, 2),
            height: refuge ? (alternate ? 35 : 28) : (alternate ? 34 : 42),
            rotation: random.nextDouble() * .18 - .09,
            mirror: i.isEven,
            lift: 1,
            bottomOverlap: 7,
            shadowColor: const ui.Color(0x65121b17),
            shadowWidthFactor: .72,
            shadowHeight: 8,
            shadowOffset: const ui.Offset(0, 4),
            shadowBlur: 4,
          ),
        ),
      );
    }
  }

  return LocationVisualPlan(
    biomeId: biome.id,
    surfaces: [
      SurfaceDrawing(
        SurfaceRole.ground,
        SceneStage.base,
        CompoundDrawing(wear),
      ),
    ],
    paths: const [],
    decorations: decorations,
    objects: [
      for (final entry in geometry.objectFootprints.entries)
        ObjectPlacement(
          id: entry.key,
          footprint: entry.value,
          anchor: SceneGeometry.center(entry.value.first),
        ),
    ],
  )..validate(geometry, biome);
}
