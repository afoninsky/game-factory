import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';

import 'biome.dart';
import 'geometry.dart';
import 'plan.dart';

/// Dynamic drawing is invoked only when all declared supports are visible.
class SceneContent {
  SceneContent({required Iterable<Cell> supports, required this.draw})
    : supports = Set.unmodifiable(supports) {
    if (this.supports.isEmpty) {
      throw ArgumentError('Dynamic content needs a footing.');
    }
  }
  final Set<Cell> supports;
  final void Function(ui.Canvas) draw;
  int get depthRow => supports.map((c) => c.y).reduce(math.max);
}

class RendererCacheStats {
  const RendererCacheStats(
    this.baseBuilds,
    this.knowledgeBuilds,
    this.visibilityUpdates,
    this.livePictures,
    this.disposed,
    this.liveShaders,
  );
  final int baseBuilds, knowledgeBuilds, visibilityUpdates, livePictures;
  final bool disposed;
  final int liveShaders;
}

/// The single production compositor. All visual rules and placement are inputs.
/// Images are borrowed; this renderer owns and releases its cached pictures and material shaders.
class LocationRenderer {
  LocationRenderer({
    required this.geometry,
    required this.biome,
    required this.plan,
    required Map<String, ui.Image> images,
  }) : images = Map.unmodifiable(images),
       floor = CellRegion(geometry.ground),
       walls = CellRegion(geometry.structure) {
    plan.validate(geometry, biome);
    for (final key in biome.assets.keys) {
      if (!this.images.containsKey(key)) {
        throw ArgumentError('Missing registered biome image: $key');
      }
    }
    try {
      _floorPaint = _material(biome.ground);
      _wallPaint = _material(biome.structure);
      _backdropPaint = _material(biome.backdrop);
      _base = _record(_paintBase);
      _baseBuilds++;
      updateKnowledge(const {}, const {});
    } catch (_) {
      dispose();
      rethrow;
    }
  }
  final SceneGeometry geometry;
  final BiomeDefinition biome;
  final LocationVisualPlan plan;
  final Map<String, ui.Image> images;
  final CellRegion floor, walls;
  ui.Rect get bounds => geometry.bounds;
  ArchitectureStyle get style => biome.architecture;
  ui.Offset get rise => ui.Offset(0, -style.rise);
  late final ui.Paint _floorPaint, _wallPaint, _backdropPaint;
  final List<ui.Shader> _materialShaders = [];
  ui.Paint _material(WorldMaterial material) {
    final paint = material.paint(images);
    final shader = paint.shader;
    if (shader != null) {
      _materialShaders.add(shader);
    }
    return paint;
  }

  ui.Picture? _base;
  ui.Picture? _architecture, _details, _knowledgeMask;
  final Map<int, ui.Picture> _foreground = {}, _decorations = {};
  Set<Cell> _known = {}, _visible = {};
  ui.Path _knownPath = ui.Path(), _visiblePath = ui.Path();
  CellRegion _knownWalls = CellRegion(const <Cell>{});
  List<SceneDoorway> get _knownDoors =>
      geometry.doors.where((d) => _known.containsAll(d.supports)).toList();
  bool _ready = false, _disposed = false;
  int _baseBuilds = 0,
      _knowledgeBuilds = 0,
      _visibilityUpdates = 0,
      _livePictures = 0;
  RendererCacheStats get cacheStats => RendererCacheStats(
    _baseBuilds,
    _knowledgeBuilds,
    _visibilityUpdates,
    _livePictures,
    _disposed,
    _materialShaders.length,
  );
  void _checkLive() {
    if (_disposed) {
      throw StateError('LocationRenderer has been disposed.');
    }
  }

  ui.Picture _record(void Function(ui.Canvas) draw) {
    final recorder = ui.PictureRecorder();
    try {
      draw(ui.Canvas(recorder));
    } catch (_) {
      recorder.endRecording().dispose();
      rethrow;
    }
    _livePictures++;
    return recorder.endRecording();
  }

  void _release(ui.Picture? picture) {
    if (picture != null) {
      picture.dispose();
      _livePictures--;
    }
  }

  void updateKnowledge(Set<Cell> visible, Set<Cell> seen) {
    _checkLive();
    if (!geometry.cells.containsAll(visible.union(seen))) {
      throw ArgumentError(
        'Knowledge contains cells outside authoritative geometry.',
      );
    }
    try {
      _updateKnowledge(visible, seen);
    } catch (_) {
      dispose();
      rethrow;
    }
  }

  void _updateKnowledge(Set<Cell> visible, Set<Cell> seen) {
    _checkLive();
    final known = visible.union(seen);
    if (!geometry.cells.containsAll(known)) {
      throw ArgumentError(
        'Knowledge contains cells outside authoritative geometry.',
      );
    }
    final knownChanged = !_ready || !setEquals(known, _known);
    if (!knownChanged && setEquals(visible, _visible)) {
      return;
    }
    _visible = Set.unmodifiable(visible);
    _visiblePath = CellRegion(visible).path;
    _visibilityUpdates++;
    if (!knownChanged) {
      return;
    }
    _known = Set.unmodifiable(known);
    _knownPath = CellRegion(known).path;
    _knownWalls = CellRegion(walls.cells.intersection(known));
    _release(_architecture);
    _architecture = null;
    _architecture = _record(_paintArchitecture);
    for (final p in _foreground.values) {
      _release(p);
    }
    _foreground.clear();
    _makeForeground();
    _release(_details);
    _details = null;
    _details = _record(_paintDetails);
    for (final p in _decorations.values) {
      _release(p);
    }
    _decorations.clear();
    for (final row in _known.map((c) => c.y).toSet()) {
      final entries = plan.decorations
          .where((d) => d.depthRow == row && known.containsAll(d.supports))
          .toList();
      if (entries.isNotEmpty) {
        _decorations[row] = _record((c) {
          for (final entry in entries) {
            entry.drawing.paint(c, images);
          }
        });
      }
    }
    _release(_knowledgeMask);
    _knowledgeMask = null;
    _knowledgeMask = _record((c) {
      c.clipPath(_knownPath, doAntiAlias: false);
      c.drawPath(_knownPath, ui.Paint()..color = const ui.Color(0xffffffff));
      c.drawPath(
        _knownPath,
        ui.Paint()
          ..color = const ui.Color(0xffffffff)
          ..style = ui.PaintingStyle.stroke
          ..strokeWidth = biome.visibility.inwardWidth
          ..strokeJoin = ui.StrokeJoin.round
          ..maskFilter = ui.MaskFilter.blur(
            ui.BlurStyle.normal,
            biome.visibility.edgeBlur,
          )
          ..blendMode = ui.BlendMode.dstOut,
      );
    });
    _knowledgeBuilds++;
    _ready = true;
  }

  void _mask(ui.Canvas c) {
    c.saveLayer(bounds, ui.Paint()..blendMode = ui.BlendMode.dstIn);
    c.drawPicture(_knowledgeMask!);
    c.restore();
  }

  void paint(ui.Canvas c, SceneStage stage) {
    _checkLive();
    c.drawRect(bounds, _backdropPaint);
    c.drawRect(bounds, ui.Paint()..color = biome.backdropTint);
    c.saveLayer(bounds, ui.Paint());
    c.drawPicture(_base!);
    if (stage != SceneStage.base) {
      c.drawPicture(_architecture!);
    }
    if (stage == SceneStage.complete) {
      c.drawPicture(_details!);
    }
    c.save();
    c.clipPath(_knownPath);
    c.drawPath(
      ui.Path.combine(ui.PathOperation.difference, _knownPath, _visiblePath),
      ui.Paint()
        ..color = biome.visibility.memoryColor
        ..maskFilter = ui.MaskFilter.blur(
          ui.BlurStyle.normal,
          biome.visibility.memoryBlur,
        ),
    );
    c.restore();
    _mask(c);
    c.restore();
  }

  /// Stable input order within a footing row; known raised architecture and
  /// decoration follow that row's visible dynamic content. Effects/UI come last.
  void paintContent(ui.Canvas c, Iterable<SceneContent> content) {
    _checkLive();
    final rows = <int, List<SceneContent>>{};
    for (final item in content) {
      if (!geometry.cells.containsAll(item.supports)) {
        throw ArgumentError('Dynamic content footing is outside geometry.');
      }
      if (_visible.containsAll(item.supports)) {
        rows.putIfAbsent(item.depthRow, () => []).add(item);
      }
    }
    for (var row = 0; row < geometry.rows; row++) {
      for (final item in rows[row] ?? <SceneContent>[]) {
        item.draw(c);
      }
      _paintForeground(c, row);
    }
  }

  void _paintForeground(ui.Canvas c, int row) {
    final picture = _foreground[row];
    if (picture != null) {
      c.saveLayer(bounds, ui.Paint());
      c.drawPicture(picture);
      _mask(c);
      c.restore();
    }
    final decoration = _decorations[row];
    if (decoration != null) {
      c.drawPicture(decoration);
    }
  }

  void _surfaceDrawings(ui.Canvas c, SceneStage stage) {
    for (final entry in plan.surfaces.where((s) => s.stage == stage)) {
      c.save();
      c.clipPath(entry.surface == SurfaceRole.ground ? floor.path : walls.path);
      entry.drawing.paint(c, images);
      c.restore();
    }
  }

  void _paintBase(ui.Canvas c) {
    c.drawPath(floor.path, _floorPaint);
    c.drawPath(walls.path, _wallPaint);
    _surfaceDrawings(c, SceneStage.base);
  }

  void _paintDetails(ui.Canvas c) {
    for (final batch in plan.paths) {
      final path = ui.Path();
      for (final segment in batch.segments) {
        if (_known.containsAll(segment.supports)) {
          segment.addTo(path);
        }
      }
      for (final stroke in batch.strokes) {
        c.drawPath(path.shift(stroke.offset), stroke.paint);
      }
    }
    _surfaceDrawings(c, SceneStage.complete);
  }

  void _paintArchitecture(ui.Canvas c) {
    c.save();
    c.clipPath(floor.path);
    c.drawPath(
      _knownWalls.path.shift(style.contact.offset),
      style.contact.paint,
    );
    c.restore();
    for (final run in _knownWalls.southRuns) {
      _face(c, run.$1, run.$2);
    }
    final cap = _knownWalls.path.shift(rise);
    c.drawPath(cap, _wallPaint);
    for (final stroke in [style.capEdge, style.capHighlight]) {
      c.drawPath(cap.shift(stroke.offset), stroke.paint);
    }
    for (final door in _knownDoors) {
      _door(c, door);
    }
  }

  void _face(ui.Canvas c, ui.Offset a, ui.Offset b) {
    final face = ui.Path()..addPolygon([a + rise, b + rise, b, a], true);
    c.drawPath(face, _wallPaint);
    c.drawPath(
      face,
      ui.Paint()
        ..shader = ui.Gradient.linear(a + rise, a, [
          style.faceTop,
          style.faceBottom,
        ]),
    );
    c.drawLine(
      a + rise + style.faceEdge.offset,
      b + rise + style.faceEdge.offset,
      style.faceEdge.paint,
    );
  }

  (ui.Offset, ui.Offset) _doorSpan(SceneDoorway door) {
    final horizontal =
        door.direction == Direction.north || door.direction == Direction.south;
    final cells = door.bankA;
    final first = cells
        .map((c) => horizontal ? c.x : c.y)
        .reduce(math.min)
        .toDouble();
    final normal = horizontal
        ? cells.first.y + (door.direction == Direction.south ? 1.0 : 0.0)
        : cells.first.x + (door.direction == Direction.east ? 1.0 : 0.0);
    return horizontal
        ? (
            ui.Offset(first * 32, normal * 32),
            ui.Offset((first + cells.length) * 32, normal * 32),
          )
        : (
            ui.Offset(normal * 32, first * 32),
            ui.Offset(normal * 32, (first + cells.length) * 32),
          );
  }

  void _door(ui.Canvas c, SceneDoorway door) {
    final (a, b) = _doorSpan(door);
    final lintel = ui.Path()
      ..moveTo(a.dx, a.dy - style.doorHeight)
      ..quadraticBezierTo(
        (a.dx + b.dx) / 2 + style.doorCurveSkew,
        (a.dy + b.dy) / 2 - style.doorHeight - style.doorCurve,
        b.dx,
        b.dy - style.doorHeight,
      );
    for (final stroke in [style.threshold, style.thresholdEdge]) {
      c.drawLine(a + stroke.offset, b + stroke.offset, stroke.paint);
    }
    for (final p in [a, b]) {
      final jamb = ui.RRect.fromRectAndRadius(
        ui.Rect.fromCenter(
          center:
              p + ui.Offset(0, (-style.doorHeight + style.jambExtension) / 2),
          width: style.jambWidth,
          height: style.doorHeight + style.jambExtension,
        ),
        ui.Radius.circular(style.jambRadius),
      );
      c.drawRRect(jamb, _wallPaint);
      c.drawRRect(jamb.deflate(1), style.jambEdge.paint);
    }
    for (final stroke in [
      style.lintelShadow,
      style.lintel,
      style.lintelHighlight,
    ]) {
      c.drawPath(lintel.shift(stroke.offset), stroke.paint);
    }
  }

  void _makeForeground() {
    for (var row = 0; row < geometry.rows; row++) {
      final runs = _knownWalls.southRuns
          .where((run) => (run.$1.dy / 32).round() - 1 == row)
          .toList();
      final doors = _knownDoors.where((d) => d.depthRow == row).toList();
      if (runs.isEmpty && doors.isEmpty) {
        continue;
      }
      _foreground[row] = _record((c) {
        for (final run in runs) {
          _face(c, run.$1, run.$2);
          final capStrip = ui.Path.combine(
            ui.PathOperation.intersect,
            _knownWalls.path.shift(rise),
            ui.Path()..addRect(
              ui.Rect.fromLTRB(
                run.$1.dx,
                run.$1.dy - style.rise - style.foregroundCapDepth,
                run.$2.dx,
                run.$1.dy - style.rise,
              ),
            ),
          );
          c.drawPath(capStrip, _wallPaint);
        }
        for (final door in doors) {
          _door(c, door);
        }
      });
    }
  }

  void dispose() {
    if (_disposed) {
      return;
    }
    _disposed = true;
    _release(_base);
    _release(_architecture);
    _release(_details);
    _release(_knowledgeMask);
    for (final p in [..._foreground.values, ..._decorations.values]) {
      _release(p);
    }
    _foreground.clear();
    _decorations.clear();
    for (final shader in _materialShaders) {
      shader.dispose();
    }
    _materialShaders.clear();
  }
}
