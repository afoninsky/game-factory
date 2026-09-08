import 'dart:ui' as ui;

import '../core/biome.dart';

/// One registered biome; none of these choices belong to the compositor.
final glasshouseBiome = BiomeDefinition(
  id: 'buried-glasshouse',
  assets: {
    for (final key in [
      'glasshouse_floor_continuous',
      'glasshouse_wall_continuous',
      'glasshouse_canopy_continuous',
    ])
      key: BiomeAsset(path: 'assets/images/$key.png', use: AssetUse.material),
    for (final key in ['seamless_study/ivy', 'seamless_study/fern'])
      key: BiomeAsset(path: 'assets/images/$key.png', use: AssetUse.cutout),
  },
  ground: const WorldMaterial.image(
    asset: 'glasshouse_floor_continuous',
    size: ui.Size(253, 253),
    rotation: .13,
    offset: ui.Offset(17, 31),
  ),
  structure: const WorldMaterial.image(
    asset: 'glasshouse_wall_continuous',
    size: ui.Size(197, 197),
    rotation: 0,
    offset: ui.Offset(43, 17),
    tint: ui.Color(0xff829682),
  ),
  backdrop: const WorldMaterial.image(
    asset: 'glasshouse_canopy_continuous',
    size: ui.Size(593, 593),
    rotation: -.13,
    offset: ui.Offset(71, 37),
  ),
  backdropTint: const ui.Color(0x4d172d26),
  capabilities: SceneCapability.values.toSet(),
  visibility: const VisibilityStyle(
    inwardWidth: 30,
    edgeBlur: 5,
    memoryColor: ui.Color(0x68182b25),
    memoryBlur: 8,
  ),
  architecture: const ArchitectureStyle(
    rise: 12,
    foregroundCapDepth: 5,
    doorHeight: 68,
    doorCurve: 23,
    doorCurveSkew: -4,
    jambWidth: 9,
    jambExtension: 2,
    jambRadius: 2,
    contact: StrokeStyle(ui.Color(0x99182720), 20, blur: 5),
    capEdge: StrokeStyle(ui.Color(0x99796e52), 1.3),
    capHighlight: StrokeStyle(
      ui.Color(0x777c8767),
      .6,
      offset: ui.Offset(0, -1),
    ),
    faceTop: ui.Color(0x24433427),
    faceBottom: ui.Color(0xb8203027),
    faceEdge: StrokeStyle(ui.Color(0xffb6aa82), 1.2),
    jambEdge: StrokeStyle(ui.Color(0xffaaa07a), 1),
    threshold: StrokeStyle(ui.Color(0xffa49673), 5),
    thresholdEdge: StrokeStyle(
      ui.Color(0xff5f604a),
      .8,
      offset: ui.Offset(0, 2),
    ),
    lintel: StrokeStyle(ui.Color(0xff5e6650), 6, cap: ui.StrokeCap.round),
    lintelShadow: StrokeStyle(
      ui.Color(0x5014211c),
      6,
      blur: 3,
      offset: ui.Offset(4, 11),
    ),
    lintelHighlight: StrokeStyle(
      ui.Color(0xffb2a67a),
      1.5,
      offset: ui.Offset(0, -1),
    ),
  ),
);
