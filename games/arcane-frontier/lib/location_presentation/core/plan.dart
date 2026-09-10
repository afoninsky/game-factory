import 'dart:ui' as ui;

import 'biome.dart';
import 'geometry.dart';

/// Pure drawing recipes may be extended by a biome. They own no UI resources,
/// geometry, gameplay state, randomness, or mutable globals.
abstract class SceneDrawing {
  const SceneDrawing();
  Set<String> get assetKeys => const {};
  void validate(BiomeDefinition biome) {}
  void paint(ui.Canvas canvas, Map<String, ui.Image> images);
}

class CompoundDrawing extends SceneDrawing {
  CompoundDrawing(Iterable<SceneDrawing> drawings)
    : drawings = List.unmodifiable(drawings);
  final List<SceneDrawing> drawings;
  @override
  void validate(BiomeDefinition biome) {
    for (final drawing in drawings) {
      drawing.validate(biome);
    }
  }

  @override
  Set<String> get assetKeys => {for (final d in drawings) ...d.assetKeys};
  @override
  void paint(ui.Canvas c, Map<String, ui.Image> images) {
    for (final d in drawings) {
      d.paint(c, images);
    }
  }
}

class RadialDrawing extends SceneDrawing {
  const RadialDrawing({
    required this.center,
    required this.radius,
    required this.color,
    this.rotation = 0,
    this.verticalScale = 1,
  });
  final ui.Offset center;
  final double radius, rotation, verticalScale;
  @override
  void validate(BiomeDefinition biome) {
    if (!center.dx.isFinite ||
        !center.dy.isFinite ||
        !radius.isFinite ||
        radius <= 0 ||
        !rotation.isFinite ||
        !verticalScale.isFinite ||
        verticalScale <= 0) {
      throw ArgumentError(
        'Radial drawings require finite transforms and positive dimensions.',
      );
    }
  }

  final ui.Color color;
  @override
  void paint(ui.Canvas c, Map<String, ui.Image> images) {
    if (rotation == 0 && verticalScale == 1) {
      c.drawCircle(
        center,
        radius,
        ui.Paint()
          ..shader = ui.Gradient.radial(center, radius, [
            color,
            color.withAlpha(0),
          ]),
      );
    } else {
      c.save();
      c.translate(center.dx, center.dy);
      c.rotate(rotation);
      c.scale(1, verticalScale);
      c.drawCircle(
        ui.Offset.zero,
        radius,
        ui.Paint()
          ..shader = ui.Gradient.radial(ui.Offset.zero, radius, [
            color,
            color.withAlpha(0),
          ]),
      );
      c.restore();
    }
  }
}

class PathDrawing extends SceneDrawing {
  PathDrawing(
    ui.Path path, {
    required this.color,
    this.width,
    this.blur = 0,
    this.offset = ui.Offset.zero,
  }) : _path = ui.Path.from(path);
  final ui.Path _path;
  final ui.Color color;
  final double? width;
  final double blur;
  final ui.Offset offset;
  @override
  void validate(BiomeDefinition biome) {
    final bounds = _path.getBounds();
    if (!bounds.isFinite ||
        (width != null && (!width!.isFinite || width! < 0)) ||
        !blur.isFinite ||
        blur < 0 ||
        !offset.dx.isFinite ||
        !offset.dy.isFinite) {
      throw ArgumentError(
        'Path drawing geometry and styles must be finite and nonnegative.',
      );
    }
  }

  @override
  void paint(ui.Canvas c, Map<String, ui.Image> images) {
    final p = ui.Paint()..color = color;
    if (width != null) {
      p.style = ui.PaintingStyle.stroke;
      p.strokeWidth = width!;
    }
    if (blur > 0) {
      p.maskFilter = ui.MaskFilter.blur(ui.BlurStyle.normal, blur);
    }
    c.drawPath(_path.shift(offset), p);
  }
}

class SpriteDrawing extends SceneDrawing {
  const SpriteDrawing({
    required this.asset,
    required this.anchor,
    required this.height,
    required this.rotation,
    required this.mirror,
    required this.lift,
    required this.bottomOverlap,
    required this.shadowColor,
    required this.shadowWidthFactor,
    required this.shadowHeight,
    required this.shadowOffset,
    required this.shadowBlur,
  });
  final String asset;
  final ui.Offset anchor, shadowOffset;
  final double height,
      rotation,
      lift,
      bottomOverlap,
      shadowWidthFactor,
      shadowHeight,
      shadowBlur;
  final bool mirror;
  @override
  void validate(BiomeDefinition biome) {
    if (biome.assets[asset]?.use != AssetUse.cutout) {
      throw ArgumentError('Sprite must declare a cutout asset: $asset');
    }
    for (final value in [
      anchor.dx,
      anchor.dy,
      height,
      rotation,
      lift,
      bottomOverlap,
      shadowWidthFactor,
      shadowHeight,
      shadowOffset.dx,
      shadowOffset.dy,
      shadowBlur,
    ]) {
      if (!value.isFinite) {
        throw ArgumentError('Sprite dimensions and transforms must be finite.');
      }
    }
    if (height <= 0 ||
        shadowWidthFactor < 0 ||
        shadowHeight < 0 ||
        shadowBlur < 0) {
      throw ArgumentError(
        'Sprite height must be positive and shadow dimensions nonnegative.',
      );
    }
  }

  final ui.Color shadowColor;
  @override
  Set<String> get assetKeys => {asset};
  @override
  void paint(ui.Canvas c, Map<String, ui.Image> images) {
    final image = images[asset]!;
    final width = height * image.width / image.height;
    c.save();
    c.translate(anchor.dx, anchor.dy - lift);
    c.rotate(rotation);
    if (mirror) {
      c.scale(-1, 1);
    }
    c.drawOval(
      ui.Rect.fromCenter(
        center: shadowOffset,
        width: width * shadowWidthFactor,
        height: shadowHeight,
      ),
      ui.Paint()
        ..color = shadowColor
        ..maskFilter = ui.MaskFilter.blur(ui.BlurStyle.normal, shadowBlur),
    );
    c.drawImageRect(
      image,
      ui.Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
      ui.Rect.fromLTWH(-width / 2, -height + bottomOverlap, width, height),
      ui.Paint()..filterQuality = ui.FilterQuality.medium,
    );
    c.restore();
  }
}

enum SurfaceRole { ground, structure }

enum SceneStage { base, architecture, complete }

class SurfaceDrawing {
  const SurfaceDrawing(this.surface, this.stage, this.drawing);
  final SurfaceRole surface;
  final SceneStage stage;
  final SceneDrawing drawing;
}

/// Supports are selected before drawing so an unknown endpoint cannot project
/// an edge into known pixels. A batch retains continuous single-stroke joins.
class SupportedPath {
  SupportedPath(ui.Path path, Iterable<Cell> supports)
    : _path = ui.Path.from(path),
      supports = Set.unmodifiable(supports);
  final ui.Path _path;
  final Set<Cell> supports;
  void addTo(ui.Path destination) => destination.addPath(_path, ui.Offset.zero);
}

class PathBatch {
  PathBatch({
    required Iterable<SupportedPath> segments,
    required Iterable<StrokeStyle> strokes,
  }) : segments = List.unmodifiable(segments),
       strokes = List.unmodifiable(strokes);
  final List<SupportedPath> segments;
  final List<StrokeStyle> strokes;
}

/// Ground footprints declare clearance; projections above them are depth art,
/// never additional collision. Static decorations must dress existing solids.
class DecorationPlacement {
  DecorationPlacement({
    required this.id,
    required Iterable<Cell> footprint,
    required Iterable<Cell> supports,
    required this.drawing,
  }) : footprint = Set.unmodifiable(footprint),
       supports = Set.unmodifiable(supports);
  final String id;
  final Set<Cell> footprint, supports;
  final SceneDrawing drawing;
  int get depthRow => footprint.map((c) => c.y).reduce((a, b) => a > b ? a : b);
}

class ObjectPlacement {
  ObjectPlacement({
    required this.id,
    required Iterable<Cell> footprint,
    required this.anchor,
  }) : footprint = Set.unmodifiable(footprint);
  final String id;
  final Set<Cell> footprint;
  final ui.Offset anchor;
}

/// One deterministic plan is compiled independently of painting and knowledge.
class LocationVisualPlan {
  LocationVisualPlan({
    required this.biomeId,
    required Iterable<SurfaceDrawing> surfaces,
    required Iterable<PathBatch> paths,
    required Iterable<DecorationPlacement> decorations,
    required Iterable<ObjectPlacement> objects,
  }) : surfaces = List.unmodifiable(surfaces),
       paths = List.unmodifiable(paths),
       decorations = List.unmodifiable(decorations),
       objects = _indexObjects(objects);
  static Map<String, ObjectPlacement> _indexObjects(
    Iterable<ObjectPlacement> objects,
  ) {
    final result = <String, ObjectPlacement>{};
    for (final object in objects) {
      if (object.id.isEmpty || result.containsKey(object.id)) {
        throw ArgumentError('Object IDs must be nonempty and unique.');
      }
      result[object.id] = object;
    }
    return Map.unmodifiable(result);
  }

  final String biomeId;
  final List<SurfaceDrawing> surfaces;
  final List<PathBatch> paths;
  final List<DecorationPlacement> decorations;
  final Map<String, ObjectPlacement> objects;
  void validate(SceneGeometry geometry, BiomeDefinition biome) {
    if (biomeId != biome.id) {
      throw ArgumentError(
        'Plan biome $biomeId does not match explicit biome ${biome.id}.',
      );
    }
    final all = geometry.cells;
    final ids = <String>{};
    for (final d in decorations) {
      if (d.id.isEmpty ||
          !ids.add(d.id) ||
          d.footprint.isEmpty ||
          d.supports.isEmpty ||
          !d.supports.containsAll(d.footprint) ||
          !all.containsAll(d.supports)) {
        throw ArgumentError('Invalid decoration supports or ID: ${d.id}');
      }
      if (!geometry.collision.containsAll(d.footprint) ||
          d.footprint.intersection(geometry.protectedFootprints).isNotEmpty) {
        throw ArgumentError(
          'Decoration ${d.id} infringes gameplay, doorway, route or interaction clearance.',
        );
      }
    }
    for (final drawing in [
      for (final s in surfaces) s.drawing,
      for (final d in decorations) d.drawing,
    ]) {
      drawing.validate(biome);
    }
    for (final batch in paths) {
      for (final stroke in batch.strokes) {
        stroke.validate();
      }
      for (final segment in batch.segments) {
        if (segment.supports.isEmpty || !all.containsAll(segment.supports)) {
          throw ArgumentError('Path segments require valid declared supports.');
        }
      }
    }
    if (objects.length != geometry.objectFootprints.length) {
      throw ArgumentError(
        'Every authoritative object must have exactly one presentation anchor.',
      );
    }
    for (final entry in geometry.objectFootprints.entries) {
      final object = objects[entry.key];
      if (object == null ||
          object.footprint.length != entry.value.length ||
          !object.footprint.containsAll(entry.value) ||
          !object.anchor.dx.isFinite ||
          !object.anchor.dy.isFinite ||
          !entry.value.any(
            (c) => ui.Rect.fromLTWH(
              c.x * 32,
              c.y * 32,
              32,
              32,
            ).contains(object.anchor),
          )) {
        throw ArgumentError(
          'Object ${entry.key} cannot move outside its authoritative footprint.',
        );
      }
    }
    for (final s in surfaces) {
      if (s.stage == SceneStage.architecture) {
        throw UnsupportedError(
          'Surface treatments support base or complete stages, not raised architecture.',
        );
      }
    }
    final used = {
      for (final s in surfaces) ...s.drawing.assetKeys,
      for (final d in decorations) ...d.drawing.assetKeys,
    };
    for (final key in used) {
      if (!biome.assets.containsKey(key)) {
        throw ArgumentError('Drawing references undeclared biome asset: $key');
      }
    }
  }
}
