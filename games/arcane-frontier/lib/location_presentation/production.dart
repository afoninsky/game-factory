import 'dart:ui' as ui;

import '../location_framework/conservatory_layers.dart';
import 'adapters/grid_scene_geometry.dart';
import 'biomes/field_sites.dart';
import 'biomes/field_sites_plan.dart';
import 'biomes/glasshouse.dart';
import 'biomes/glasshouse_plan.dart';
import 'core/biome.dart';
import 'core/geometry.dart';
import 'core/renderer.dart';
export 'core/biome.dart';
export 'core/geometry.dart';
export 'core/plan.dart';
export 'core/renderer.dart';

/// Inventory of production-reviewed biome definitions. Selection is mandatory.
final productionBiomes = BiomeRegistry([
  refugeBiome,
  glasshouseBiome,
  serviceCourtBiome,
]);

/// Current location adapter. Future adapters supply geometry and their own plan
/// directly to LocationRenderer; they must not copy its compositor.
LocationRenderer createGlasshousePresentation({
  required String biomeId,
  required ConservatoryLayers layers,
  required Map<String, Set<Cell>> objectFootprints,
  required Map<String, ui.Image> images,
}) {
  final biome = productionBiomes.require(biomeId);
  if (biome.id != glasshouseBiome.id) {
    throw ArgumentError(
      'This location plan requires the explicit buried-glasshouse biome.',
    );
  }
  final geometry = sceneGeometryFromGrid(
    layers.location,
    objectFootprints: objectFootprints,
  );
  return LocationRenderer(
    geometry: geometry,
    biome: biome,
    plan: planGlasshouse(geometry, layers),
    images: images,
  );
}

/// Creates a presentation only after the caller explicitly chooses a registered
/// biome. Generated navigation, clearance, and object footprints are preserved.
LocationRenderer createCampaignLocationPresentation({
  required String biomeId,
  required ConservatoryLayers layers,
  required Map<String, Set<Cell>> objectFootprints,
  required Map<String, ui.Image> images,
}) {
  final biome = productionBiomes.require(biomeId);
  final geometry = sceneGeometryFromGrid(
    layers.location,
    objectFootprints: objectFootprints,
  );
  final plan = biome.id == glasshouseBiome.id
      ? planGlasshouse(geometry, layers)
      : planFieldSite(geometry, layers, biome);
  return LocationRenderer(
    geometry: geometry,
    biome: biome,
    plan: plan,
    images: images,
  );
}
