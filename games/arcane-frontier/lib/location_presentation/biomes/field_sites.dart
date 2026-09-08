import 'dart:ui' as ui;

import '../core/biome.dart';

BiomeAsset _material(String path) =>
    BiomeAsset(path: path, use: AssetUse.material);
BiomeAsset _cutout(String path) => BiomeAsset(path: path, use: AssetUse.cutout);

ArchitectureStyle _architecture({
  required ui.Color edge,
  required ui.Color highlight,
  required ui.Color faceTop,
  required ui.Color faceBottom,
  required ui.Color threshold,
  required ui.Color lintel,
}) => ArchitectureStyle(
  rise: 12,
  foregroundCapDepth: 5,
  doorHeight: 62,
  doorCurve: 19,
  doorCurveSkew: -3,
  jambWidth: 9,
  jambExtension: 2,
  jambRadius: 2,
  contact: const StrokeStyle(ui.Color(0x8f141a17), 19, blur: 5),
  capEdge: StrokeStyle(edge, 1.4),
  capHighlight: StrokeStyle(
    highlight.withAlpha(125),
    .7,
    offset: const ui.Offset(0, -1),
  ),
  faceTop: faceTop,
  faceBottom: faceBottom,
  faceEdge: StrokeStyle(highlight, 1.2),
  jambEdge: StrokeStyle(highlight, 1),
  threshold: StrokeStyle(threshold, 5),
  thresholdEdge: StrokeStyle(edge, .8, offset: const ui.Offset(0, 2)),
  lintel: StrokeStyle(lintel, 6, cap: ui.StrokeCap.round),
  lintelShadow: const StrokeStyle(
    ui.Color(0x59101513),
    6,
    blur: 3,
    offset: ui.Offset(4, 10),
  ),
  lintelHighlight: StrokeStyle(highlight, 1.4, offset: const ui.Offset(0, -1)),
);

/// An inhabited earth-and-stone staging ground, deliberately not a Glasshouse.
final refugeBiome = BiomeDefinition(
  id: 'field-refuge',
  assets: {
    'refuge_ground': _material('assets/images/seamless_study/earth.png'),
    'refuge_wall': _material('assets/images/seamless_study/wall_stone.png'),
    'refuge_backdrop': _material('assets/images/seamless_study/limestone.png'),
    'refuge_boulders': _cutout('assets/images/seamless_study/boulders.png'),
    'refuge_lantern': _cutout('assets/images/seamless_study/lantern.png'),
  },
  ground: const WorldMaterial.image(
    asset: 'refuge_ground',
    size: ui.Size(286, 286),
    rotation: -.09,
    offset: ui.Offset(29, 41),
    tint: ui.Color(0xffc7b787),
  ),
  structure: const WorldMaterial.image(
    asset: 'refuge_wall',
    size: ui.Size(224, 224),
    rotation: .03,
    offset: ui.Offset(53, 23),
    tint: ui.Color(0xff90866a),
  ),
  backdrop: const WorldMaterial.image(
    asset: 'refuge_backdrop',
    size: ui.Size(520, 520),
    rotation: .12,
    offset: ui.Offset(67, 31),
    tint: ui.Color(0xff5e694d),
  ),
  backdropTint: const ui.Color(0x8a1b2e27),
  capabilities: SceneCapability.values.toSet(),
  visibility: const VisibilityStyle(
    inwardWidth: 30,
    edgeBlur: 5,
    memoryColor: ui.Color(0x701a2b25),
    memoryBlur: 8,
  ),
  architecture: _architecture(
    edge: const ui.Color(0xff5f5747),
    highlight: const ui.Color(0xffc6b88a),
    faceTop: const ui.Color(0x2e5f5848),
    faceBottom: const ui.Color(0xbb252d25),
    threshold: const ui.Color(0xff9b8056),
    lintel: const ui.Color(0xff695e45),
  ),
);

/// A cold ruined utility court of limestone, brick and exposed copper servicework.
final serviceCourtBiome = BiomeDefinition(
  id: 'breached-service-court',
  assets: {
    'court_ground': _material('assets/images/seamless_study/vault_floor.png'),
    'court_wall': _material('assets/images/seamless_study/wall_stone.png'),
    'court_backdrop': _material('assets/images/seamless_study/earth.png'),
    'court_pipes': _cutout(
      'assets/images/seamless_study/copper_pipe_cluster.png',
    ),
    'court_column': _cutout('assets/images/seamless_study/fallen_column.png'),
  },
  ground: const WorldMaterial.image(
    asset: 'court_ground',
    size: ui.Size(248, 248),
    rotation: .07,
    offset: ui.Offset(37, 59),
    tint: ui.Color(0xffaeb3a5),
  ),
  structure: const WorldMaterial.image(
    asset: 'court_wall',
    size: ui.Size(182, 182),
    rotation: 0,
    offset: ui.Offset(19, 43),
    tint: ui.Color(0xff6f7770),
  ),
  backdrop: const WorldMaterial.image(
    asset: 'court_backdrop',
    size: ui.Size(476, 476),
    rotation: -.17,
    offset: ui.Offset(71, 37),
    tint: ui.Color(0xff4d5b55),
  ),
  backdropTint: const ui.Color(0x99162427),
  capabilities: SceneCapability.values.toSet(),
  visibility: const VisibilityStyle(
    inwardWidth: 30,
    edgeBlur: 5,
    memoryColor: ui.Color(0x76151f22),
    memoryBlur: 8,
  ),
  architecture: _architecture(
    edge: const ui.Color(0xff49545a),
    highlight: const ui.Color(0xffa9b6ae),
    faceTop: const ui.Color(0x34495350),
    faceBottom: const ui.Color(0xc01b2529),
    threshold: const ui.Color(0xff94714e),
    lintel: const ui.Color(0xff526265),
  ),
);
