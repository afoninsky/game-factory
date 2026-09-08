import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';

/// These are the only admitted geometry/depth capabilities, never approximations.
enum SceneCapability {
  connectedRegions,
  cardinalDoorways,
  southRaisedFaces,
  footprintDepth,
  inwardVisibility,
}

enum SceneProjection { orthographicSouth, isometric }

enum AssetUse { material, cutout }

class BiomeAsset {
  const BiomeAsset({required this.path, required this.use});
  final String path;
  final AssetUse use;
}

class WorldMaterial {
  const WorldMaterial.solid(this.color)
    : asset = null,
      size = null,
      rotation = 0,
      offset = ui.Offset.zero,
      tint = null;
  const WorldMaterial.image({
    required this.asset,
    required this.size,
    required this.rotation,
    required this.offset,
    this.tint,
  }) : color = null;
  final String? asset;
  final ui.Color? color, tint;
  final ui.Size? size;
  final double rotation;
  final ui.Offset offset;
  void validate() {
    if (asset == null) {
      if (color == null) {
        throw ArgumentError(
          'Material must specify a solid color or an image key.',
        );
      }
      return;
    }
    if (asset!.isEmpty ||
        size == null ||
        !size!.width.isFinite ||
        !size!.height.isFinite ||
        size!.width <= 0 ||
        size!.height <= 0 ||
        !rotation.isFinite ||
        !offset.dx.isFinite ||
        !offset.dy.isFinite) {
      throw ArgumentError(
        'Material requires a nonempty key and finite positive size and transform.',
      );
    }
  }

  ui.Paint paint(Map<String, ui.Image> images) {
    validate();
    if (asset == null) {
      return ui.Paint()..color = color!;
    }
    final image = images[asset];
    if (image == null) {
      throw ArgumentError('Missing biome material asset: $asset');
    }
    if (size == null ||
        !size!.width.isFinite ||
        !size!.height.isFinite ||
        size!.width <= 0 ||
        size!.height <= 0 ||
        !rotation.isFinite ||
        !offset.dx.isFinite ||
        !offset.dy.isFinite) {
      throw ArgumentError(
        'Material dimensions and transform must be finite and positive.',
      );
    }
    final sx = size!.width / image.width, sy = size!.height / image.height;
    final c = math.cos(rotation), s = math.sin(rotation);
    final p = ui.Paint()
      ..shader = ui.ImageShader(
        image,
        ui.TileMode.mirror,
        ui.TileMode.mirror,
        Float64List.fromList([
          sx * c,
          sx * s,
          0,
          0,
          -sy * s,
          sy * c,
          0,
          0,
          0,
          0,
          1,
          0,
          offset.dx,
          offset.dy,
          0,
          1,
        ]),
      )
      ..filterQuality = ui.FilterQuality.medium;
    if (tint != null) {
      p.colorFilter = ui.ColorFilter.mode(tint!, ui.BlendMode.modulate);
    }
    return p;
  }
}

class StrokeStyle {
  const StrokeStyle(
    this.color,
    this.width, {
    this.offset = ui.Offset.zero,
    this.blur = 0,
    this.cap = ui.StrokeCap.butt,
  });
  final ui.Color color;
  final double width, blur;
  final ui.Offset offset;
  final ui.StrokeCap cap;
  void validate() {
    if (!width.isFinite ||
        width < 0 ||
        !blur.isFinite ||
        blur < 0 ||
        !offset.dx.isFinite ||
        !offset.dy.isFinite) {
      throw ArgumentError('Stroke dimensions must be finite and nonnegative.');
    }
  }

  ui.Paint get paint {
    validate();
    final p = ui.Paint()
      ..color = color
      ..style = ui.PaintingStyle.stroke
      ..strokeWidth = width
      ..strokeCap = cap
      ..strokeJoin = ui.StrokeJoin.round;
    if (blur > 0) {
      p.maskFilter = ui.MaskFilter.blur(ui.BlurStyle.normal, blur);
    }
    return p;
  }
}

class VisibilityStyle {
  const VisibilityStyle({
    required this.inwardWidth,
    required this.edgeBlur,
    required this.memoryColor,
    required this.memoryBlur,
  });
  final double inwardWidth, edgeBlur, memoryBlur;
  final ui.Color memoryColor;
}

/// Single-elevation construction; curvature zero gives an angular flat lintel.
class ArchitectureStyle {
  const ArchitectureStyle({
    required this.rise,
    required this.contact,
    required this.capEdge,
    required this.capHighlight,
    required this.faceTop,
    required this.faceBottom,
    required this.faceEdge,
    required this.foregroundCapDepth,
    required this.doorHeight,
    required this.doorCurve,
    required this.doorCurveSkew,
    required this.jambWidth,
    required this.jambExtension,
    required this.jambRadius,
    required this.jambEdge,
    required this.threshold,
    required this.thresholdEdge,
    required this.lintel,
    required this.lintelShadow,
    required this.lintelHighlight,
  });
  final double rise,
      foregroundCapDepth,
      doorHeight,
      doorCurve,
      doorCurveSkew,
      jambWidth,
      jambExtension,
      jambRadius;
  final StrokeStyle contact,
      capEdge,
      capHighlight,
      faceEdge,
      jambEdge,
      threshold,
      thresholdEdge,
      lintel,
      lintelShadow,
      lintelHighlight;
  final ui.Color faceTop, faceBottom;
}

/// Visual rules only. No location, save, generated placement, or default biome.
class BiomeDefinition {
  BiomeDefinition({
    required this.id,
    required Map<String, BiomeAsset> assets,
    required this.ground,
    required this.structure,
    required this.backdrop,
    required this.backdropTint,
    required this.architecture,
    required this.visibility,
    required Set<SceneCapability> capabilities,
    this.projection = SceneProjection.orthographicSouth,
  }) : assets = Map.unmodifiable(assets),
       capabilities = Set.unmodifiable(capabilities) {
    if (id.trim().isEmpty) {
      throw ArgumentError('An explicit biome ID is required.');
    }
    if (projection != SceneProjection.orthographicSouth) {
      throw UnsupportedError(
        'Only orthographic south-facing single-elevation scenes are supported.',
      );
    }
    if (!this.capabilities.containsAll(SceneCapability.values)) {
      throw UnsupportedError(
        'Biome must explicitly support all required compositor capabilities.',
      );
    }
    if (architecture.rise <= 0 ||
        architecture.doorHeight <= 0 ||
        architecture.foregroundCapDepth < 0 ||
        visibility.inwardWidth <= 0 ||
        visibility.edgeBlur < 0 ||
        visibility.memoryBlur < 0) {
      throw ArgumentError('Invalid architecture or visibility dimensions.');
    }
    for (final value in [
      architecture.rise,
      architecture.foregroundCapDepth,
      architecture.doorHeight,
      architecture.doorCurve,
      architecture.jambWidth,
      architecture.jambExtension,
      architecture.jambRadius,
      visibility.inwardWidth,
      visibility.edgeBlur,
      visibility.memoryBlur,
    ]) {
      if (!value.isFinite || value < 0) {
        throw ArgumentError(
          'Architecture and visibility dimensions must be finite and nonnegative.',
        );
      }
    }
    if (!architecture.doorCurveSkew.isFinite ||
        architecture.jambWidth <= 2 ||
        architecture.foregroundCapDepth > 32) {
      throw UnsupportedError(
        'Jamb width must exceed 2 and cap depth must fit one elevation.',
      );
    }
    for (final stroke in [
      architecture.contact,
      architecture.capEdge,
      architecture.capHighlight,
      architecture.faceEdge,
      architecture.jambEdge,
      architecture.threshold,
      architecture.thresholdEdge,
      architecture.lintel,
      architecture.lintelShadow,
      architecture.lintelHighlight,
    ]) {
      stroke.validate();
    }
    for (final entry in this.assets.entries) {
      if (entry.key.isEmpty ||
          !entry.value.path.startsWith('assets/') ||
          entry.value.path.contains('..')) {
        throw ArgumentError(
          'Biome assets require explicit bundled asset paths.',
        );
      }
    }
    for (final material in [ground, structure, backdrop]) {
      material.validate();
      if (material.asset != null &&
          this.assets[material.asset]?.use != AssetUse.material) {
        throw ArgumentError('Undeclared material: ${material.asset}');
      }
    }
  }
  final String id;
  final Map<String, BiomeAsset> assets;
  final WorldMaterial ground, structure, backdrop;
  final ui.Color backdropTint;
  final ArchitectureStyle architecture;
  final VisibilityStyle visibility;
  final Set<SceneCapability> capabilities;
  final SceneProjection projection;
}

class BiomeRegistry {
  BiomeRegistry(Iterable<BiomeDefinition> definitions) {
    for (final definition in definitions) {
      if (_definitions.containsKey(definition.id)) {
        throw ArgumentError('Duplicate biome: ${definition.id}');
      }
      _definitions[definition.id] = definition;
    }
  }
  final Map<String, BiomeDefinition> _definitions = {};
  List<String> get ids => List.unmodifiable(_definitions.keys);
  BiomeDefinition require(String? id) {
    final biome = _definitions[id];
    if (biome == null) {
      throw ArgumentError(
        'Select an explicitly registered biome; unknown or missing ID: $id',
      );
    }
    return biome;
  }
}
