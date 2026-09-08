import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';

import '../location_framework/conservatory_layers.dart';
import '../location_framework/grid_location.dart';

/// Diagnostic stages share production geometry, materials, knowledge and camera.
enum GlasshouseEnvironmentStage { base, architecture, complete }

/// Unioned topology: internal cell edges do not survive into painted contours.
class CellRegion {
  CellRegion(Iterable<Cell> source) : cells = source.toSet() {
    final rows = <int, List<int>>{};
    for (final cell in cells) {
      rows.putIfAbsent(cell.y, () => []).add(cell.x);
    }
    var joined = ui.Path();
    for (final entry in rows.entries) {
      final xs = entry.value..sort();
      var start = xs.first, end = start;
      void addRun() {
        joined = ui.Path.combine(
          ui.PathOperation.union,
          joined,
          ui.Path()..addRect(
            ui.Rect.fromLTWH(
              start * unit,
              entry.key * unit,
              (end - start + 1) * unit,
              unit,
            ),
          ),
        );
      }

      for (final x in xs.skip(1)) {
        if (x != end + 1) {
          addRun();
          start = x;
        }
        end = x;
      }
      addRun();
    }
    path = joined..fillType = ui.PathFillType.evenOdd;
  }
  static const unit = 32.0;
  final Set<Cell> cells;
  late final ui.Path path;

  /// Maximal exposed south faces, including endings and recesses around holes.
  List<(ui.Offset, ui.Offset)> get southRuns {
    final rows = <int, List<int>>{};
    for (final c in cells) {
      if (!cells.contains(c.toward(Direction.south))) {
        rows.putIfAbsent(c.y + 1, () => []).add(c.x);
      }
    }
    final result = <(ui.Offset, ui.Offset)>[];
    for (final entry in rows.entries) {
      final xs = entry.value..sort();
      var start = xs.first, end = start;
      void add() => result.add((
        ui.Offset(start * unit, entry.key * unit),
        ui.Offset((end + 1) * unit, entry.key * unit),
      ));
      for (final x in xs.skip(1)) {
        if (x != end + 1) {
          add();
          start = x;
        }
        end = x;
      }
      add();
    }
    return result;
  }
}

/// Glasshouse-only final surfaces. The location data remains authoritative.
/// Static layers and the exact knowledge contours are cached independently.
class GlasshouseEnvironment {
  GlasshouseEnvironment(this.layers, this.art)
    : floor = CellRegion(layers.location.floor),
      walls = CellRegion(layers.location.wall),
      bounds = ui.Rect.fromLTWH(
        -320,
        -320,
        layers.location.columns * 32 + 640,
        layers.location.rows * 32 + 640,
      ) {
    _floorPaint = _material(
      art['glasshouse_floor_continuous']!,
      253,
      .13,
      const ui.Offset(17, 31),
    );
    _wallPaint = _material(
      art['glasshouse_wall_continuous']!,
      197,
      0,
      const ui.Offset(43, 17),
    );
    _wallPaint.colorFilter = const ui.ColorFilter.mode(
      ui.Color(0xff829682),
      ui.BlendMode.modulate,
    );
    _canopyPaint = _material(
      art['glasshouse_canopy_continuous']!,
      593,
      -.13,
      const ui.Offset(71, 37),
    );
    _base = _record(_paintBase);
  }
  final ConservatoryLayers layers;
  final Map<String, ui.Image> art;
  final CellRegion floor, walls;
  final ui.Rect bounds;
  late final ui.Paint _floorPaint, _wallPaint, _canopyPaint;
  late final ui.Picture _base;
  ui.Picture? _architecture;
  CellRegion _knownWalls = CellRegion(const <Cell>{});
  List<DoorSeam> get _knownDoors => layers.location.doors
      .where((d) => [...d.cellsA, ...d.cellsB].every(_known.contains))
      .toList();
  ui.Picture? _details;
  final Map<int, ui.Picture> _plantForeground = {};
  final Map<int, ui.Picture> _foreground = {};
  Set<Cell> _known = {}, _visible = {};
  ui.Path _knownPath = ui.Path(), _visiblePath = ui.Path();
  ui.Picture? _knowledgeMask;
  static const rise = ui.Offset(0, -12);

  static ui.Paint _material(
    ui.Image image,
    double period,
    double angle,
    ui.Offset offset,
  ) {
    final sx = period / image.width, sy = period / image.height;
    final c = math.cos(angle), s = math.sin(angle);
    final matrix = Float64List.fromList([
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
    ]);
    return ui.Paint()
      ..shader = ui.ImageShader(
        image,
        ui.TileMode.mirror,
        ui.TileMode.mirror,
        matrix,
      )
      ..filterQuality = ui.FilterQuality.medium;
  }

  ui.Picture _record(void Function(ui.Canvas) draw) {
    final recorder = ui.PictureRecorder();
    draw(ui.Canvas(recorder));
    return recorder.endRecording();
  }

  void updateKnowledge(Set<Cell> visible, Set<Cell> seen) {
    final known = visible.union(seen);
    if (setEquals(known, _known) && setEquals(visible, _visible)) return;
    _known = known;
    _visible = visible.toSet();
    _knownPath = CellRegion(known).path;
    _visiblePath = CellRegion(visible).path;
    _knownWalls = CellRegion(walls.cells.intersection(known));
    _architecture?.dispose();
    _architecture = _record(_paintArchitecture);
    for (final picture in _foreground.values) {
      picture.dispose();
    }
    _foreground.clear();
    _makeForeground();
    _details?.dispose();
    _details = _record(_paintDetails);
    for (final picture in _plantForeground.values) {
      picture.dispose();
    }
    _plantForeground.clear();
    for (final row in _known.map((c) => c.y).toSet()) {
      _plantForeground[row] = _record((c) => _foliage(c, row: row));
    }
    _knowledgeMask?.dispose();
    _knowledgeMask = _record((c) {
      // Exact clipping makes all pixels outside knowledge transparent. The
      // continuous contour subtracts alpha inward, never blurs knowledge out.
      c.clipPath(_knownPath, doAntiAlias: false);
      c.drawPath(_knownPath, ui.Paint()..color = const ui.Color(0xffffffff));
      c.drawPath(
        _knownPath,
        ui.Paint()
          ..color = const ui.Color(0xffffffff)
          ..style = ui.PaintingStyle.stroke
          ..strokeWidth = 30
          ..strokeJoin = ui.StrokeJoin.round
          ..maskFilter = const ui.MaskFilter.blur(ui.BlurStyle.normal, 5)
          ..blendMode = ui.BlendMode.dstOut,
      );
    });
  }

  void paint(ui.Canvas canvas, GlasshouseEnvironmentStage stage) {
    // Opaque, low-frequency canopy carries no hidden topology or object data.
    canvas.drawRect(bounds, _canopyPaint);
    canvas.drawRect(bounds, ui.Paint()..color = const ui.Color(0x4d172d26));
    canvas.saveLayer(bounds, ui.Paint());
    canvas.drawPicture(_base);
    if (stage != GlasshouseEnvironmentStage.base) {
      canvas.drawPicture(_architecture!);
    }
    if (stage == GlasshouseEnvironmentStage.complete) {
      canvas.drawPicture(_details!);
    }
    // Remembered static surfaces dim through a combined contour, not cell strips.
    canvas.save();
    canvas.clipPath(_knownPath);
    canvas.drawPath(
      ui.Path.combine(ui.PathOperation.difference, _knownPath, _visiblePath),
      ui.Paint()
        ..color = const ui.Color(0x68182b25)
        ..maskFilter = const ui.MaskFilter.blur(ui.BlurStyle.normal, 8),
    );
    canvas.restore();
    canvas.saveLayer(bounds, ui.Paint()..blendMode = ui.BlendMode.dstIn);
    if (_knowledgeMask != null) canvas.drawPicture(_knowledgeMask!);
    canvas.restore();
    canvas.restore();
  }

  void paintForeground(ui.Canvas canvas, int row) {
    final picture = _foreground[row];
    if (picture != null) {
      canvas.saveLayer(bounds, ui.Paint());
      canvas.drawPicture(picture);
      canvas.saveLayer(bounds, ui.Paint()..blendMode = ui.BlendMode.dstIn);
      if (_knowledgeMask != null) canvas.drawPicture(_knowledgeMask!);
      canvas.restore();
      canvas.restore();
    }
    // A known plant's canopy may overhang its footing; unknown plants are never
    // recorded, rather than relying on a pixel clip to hide their overhang.
    final plants = _plantForeground[row];
    if (plants != null) canvas.drawPicture(plants);
  }

  void _paintBase(ui.Canvas c) {
    c.drawPath(floor.path, _floorPaint);
    c.drawPath(walls.path, _wallPaint);
    c.save();
    c.clipPath(floor.path);
    final random = math.Random(layers.location.seed ^ 0x4731);
    // Sparse, non-cell-spaced mineral blooms, wear and warm/cool light pools.
    for (var i = 0; i < 110; i++) {
      final p = ui.Offset(
        random.nextDouble() * bounds.right,
        random.nextDouble() * bounds.bottom,
      );
      final radius = 38 + random.nextDouble() * 113;
      final color = i % 3 == 0
          ? const ui.Color(0x34546843)
          : const ui.Color(0x28745136);
      c.drawCircle(
        p,
        radius,
        ui.Paint()
          ..shader = ui.Gradient.radial(p, radius, [color, color.withAlpha(0)]),
      );
    }
    for (var i = 0; i < 12; i++) {
      final p = ui.Offset(97 + i * 113.0, 73 + (i * 197 % 811).toDouble());
      c.save();
      c.translate(p.dx, p.dy);
      c.rotate(-.48);
      c.scale(1, 3.4);
      c.drawCircle(
        ui.Offset.zero,
        77,
        ui.Paint()
          ..shader = ui.Gradient.radial(ui.Offset.zero, 77, [
            const ui.Color(0x54fff1c3),
            const ui.Color(0x00fff1c3),
          ]),
      );
      c.restore();
    }
    // Long meandering cracks cross authored cells without following their edges.
    for (var i = 0; i < 33; i++) {
      var p = ui.Offset(
        random.nextDouble() * bounds.right,
        random.nextDouble() * bounds.bottom,
      );
      final path = ui.Path()..moveTo(p.dx, p.dy);
      for (var j = 0; j < 5; j++) {
        final next =
            p +
            ui.Offset(
              13 + random.nextDouble() * 21,
              -17 + random.nextDouble() * 37,
            );
        path.quadraticBezierTo(p.dx + 12, p.dy - 8, next.dx, next.dy);
        p = next;
      }
      c.drawPath(
        path,
        ui.Paint()
          ..color = const ui.Color(0x4853483a)
          ..style = ui.PaintingStyle.stroke
          ..strokeWidth = .6,
      );
    }
    c.restore();
  }

  void _paintArchitecture(ui.Canvas c) {
    c.save();
    c.clipPath(floor.path);
    // One cached continuous contact contour, including inner and outer corners.
    c.drawPath(
      _knownWalls.path,
      ui.Paint()
        ..color = const ui.Color(0x99182720)
        ..style = ui.PaintingStyle.stroke
        ..strokeWidth = 20
        ..strokeJoin = ui.StrokeJoin.round
        ..maskFilter = const ui.MaskFilter.blur(ui.BlurStyle.normal, 5),
    );
    c.restore();
    for (final run in _knownWalls.southRuns) {
      _face(c, run.$1, run.$2);
    }
    final cap = _knownWalls.path.shift(rise);
    c.drawPath(cap, _wallPaint);
    c.drawPath(
      cap,
      ui.Paint()
        ..color = const ui.Color(0x99796e52)
        ..style = ui.PaintingStyle.stroke
        ..strokeWidth = 1.3
        ..strokeJoin = ui.StrokeJoin.round,
    );
    c.drawPath(
      cap.shift(const ui.Offset(0, -1)),
      ui.Paint()
        ..color = const ui.Color(0x777c8767)
        ..style = ui.PaintingStyle.stroke
        ..strokeWidth = .6
        ..strokeJoin = ui.StrokeJoin.round,
    );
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
          const ui.Color(0x24433427),
          const ui.Color(0xb8203027),
        ]),
    );
    c.drawLine(
      a + rise,
      b + rise,
      ui.Paint()
        ..color = const ui.Color(0xffb6aa82)
        ..strokeWidth = 1.2,
    );
  }

  (ui.Offset, ui.Offset) _doorSpan(DoorSeam door) {
    final horizontal =
        door.direction == Direction.north || door.direction == Direction.south;
    final cells = door.cellsA;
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

  void _door(ui.Canvas c, DoorSeam door) {
    final (a, b) = _doorSpan(door);
    final lintel = ui.Path()
      ..moveTo(a.dx, a.dy - 68)
      ..quadraticBezierTo(
        (a.dx + b.dx) / 2 - 4,
        (a.dy + b.dy) / 2 - 91,
        b.dx,
        b.dy - 68,
      );
    c.drawLine(
      a,
      b,
      ui.Paint()
        ..color = const ui.Color(0xffa49673)
        ..strokeWidth = 5,
    );
    c.drawLine(
      a + const ui.Offset(0, 2),
      b + const ui.Offset(0, 2),
      ui.Paint()
        ..color = const ui.Color(0xff5f604a)
        ..strokeWidth = .8,
    );
    for (final p in [a, b]) {
      final jamb = ui.RRect.fromRectAndRadius(
        ui.Rect.fromCenter(
          center: p + const ui.Offset(0, -33),
          width: 9,
          height: 70,
        ),
        const ui.Radius.circular(2),
      );
      c.drawRRect(jamb, _wallPaint);
      c.drawRRect(
        jamb.deflate(1),
        ui.Paint()
          ..color = const ui.Color(0xffaaa07a)
          ..style = ui.PaintingStyle.stroke
          ..strokeWidth = 1,
      );
    }
    c.drawPath(
      lintel.shift(const ui.Offset(4, 11)),
      ui.Paint()
        ..color = const ui.Color(0x5014211c)
        ..style = ui.PaintingStyle.stroke
        ..strokeWidth = 6
        ..maskFilter = const ui.MaskFilter.blur(ui.BlurStyle.normal, 3),
    );
    c.drawPath(
      lintel,
      ui.Paint()
        ..color = const ui.Color(0xff5e6650)
        ..style = ui.PaintingStyle.stroke
        ..strokeWidth = 6
        ..strokeCap = ui.StrokeCap.round,
    );
    c.drawPath(
      lintel.shift(const ui.Offset(0, -1)),
      ui.Paint()
        ..color = const ui.Color(0xffb2a67a)
        ..style = ui.PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );
  }

  void _paintDetails(ui.Canvas c) {
    // Installed networks follow their authoritative connected ports. Lines join
    // through centers; no per-cell terminal stamps or separate tile shadows.
    for (final system in [layers.irrigation, layers.roots]) {
      final byCell = {for (final tile in system) tile.cell: tile};
      final path = ui.Path();
      for (final tile in system) {
        for (final d in [Direction.east, Direction.south]) {
          if (!_known.contains(tile.cell) ||
              !_known.contains(tile.cell.toward(d)) ||
              tile.mask & directionBit(d) == 0 ||
              !byCell.containsKey(tile.cell.toward(d))) {
            continue;
          }
          final a = _point(tile.cell), b = _point(tile.cell.toward(d));
          path.moveTo(a.dx, a.dy - 8);
          path.quadraticBezierTo(
            (a.dx + b.dx) / 2 + 3,
            (a.dy + b.dy) / 2 - 12,
            b.dx,
            b.dy - 8,
          );
        }
      }
      final roots = identical(system, layers.roots);
      c.drawPath(
        path,
        ui.Paint()
          ..color = roots
              ? const ui.Color(0xff393f25)
              : const ui.Color(0xff554d34)
          ..style = ui.PaintingStyle.stroke
          ..strokeWidth = roots ? 5 : 4
          ..strokeCap = ui.StrokeCap.round
          ..strokeJoin = ui.StrokeJoin.round,
      );
      c.drawPath(
        path.shift(const ui.Offset(-.7, -1)),
        ui.Paint()
          ..color = roots
              ? const ui.Color(0xff797849)
              : const ui.Color(0xffae955e)
          ..style = ui.PaintingStyle.stroke
          ..strokeWidth = 1.1,
      );
    }
    _foliage(c);
  }

  static ui.Offset _point(Cell cell) =>
      ui.Offset((cell.x + .5) * 32, (cell.y + .5) * 32);

  void _foliage(ui.Canvas c, {int? row}) {
    final groups = <String, List<Cell>>{};
    for (final plant in layers.planting) {
      groups
          .putIfAbsent(plant.runId ?? plant.obstacleId ?? plant.id, () => [])
          .add(plant.cell);
    }
    final plantingByCell = {for (final p in layers.planting) p.cell: p};
    for (final entry
        in row == null ? <MapEntry<String, List<Cell>>>[] : groups.entries) {
      final cells = entry.value
        ..sort((a, b) => a.y == b.y ? a.x.compareTo(b.x) : a.y.compareTo(b.y));
      final rng = math.Random(
        entry.key.codeUnits.fold(layers.location.seed, (a, b) => a * 31 + b) &
            0x7fffffff,
      );
      var distance = 0.0;
      for (var i = 0; i < cells.length; i++) {
        distance += i == 0
            ? 70
            : (_point(cells[i]) - _point(cells[i - 1])).distance;
        if (distance < 53) continue;
        distance = 0;
        final p =
            _point(cells[i]) +
            ui.Offset(rng.nextDouble() * 13 - 6, rng.nextDouble() * 9 - 5);
        final plant = plantingByCell[cells[i]]!;
        final trellis = plant.kind == ConservatoryPlantKind.wallTrellis;
        final fern =
            art[trellis ? 'seamless_study/ivy' : 'seamless_study/fern']!;
        final height = (trellis ? 34 : 30) + rng.nextDouble() * 17;
        final angle = rng.nextDouble() * .65 - .32;
        if (cells[i].y != row ||
            !_known.contains(cells[i]) ||
            !_known.contains(plant.supportCell)) {
          continue;
        }
        c.save();
        c.translate(p.dx, p.dy - 3);
        c.rotate(angle);
        if (i.isOdd) c.scale(-1, 1);
        final width = height * fern.width / fern.height;
        c.drawOval(
          ui.Rect.fromCenter(
            center: const ui.Offset(0, 4),
            width: width * .6,
            height: 9,
          ),
          ui.Paint()
            ..color = const ui.Color(0x5817251c)
            ..maskFilter = const ui.MaskFilter.blur(ui.BlurStyle.normal, 4),
        );
        c.drawImageRect(
          fern,
          ui.Rect.fromLTWH(0, 0, fern.width.toDouble(), fern.height.toDouble()),
          ui.Rect.fromLTWH(-width / 2, -height + 8, width, height),
          ui.Paint()..filterQuality = ui.FilterQuality.medium,
        );
        c.restore();
      }
    }
    // Moss sweeps follow whole structural contours and cover multiple cells.
    if (row == null) {
      c.save();
      c.clipPath(walls.path);
      final moss = ui.Path();
      for (final metric in walls.path.computeMetrics()) {
        for (var t = 17.0; t < metric.length; t += 91) {
          final p = metric.getTangentForOffset(t)!.position;
          moss.addOval(ui.Rect.fromCenter(center: p, width: 71, height: 43));
        }
      }
      c.drawPath(
        moss,
        ui.Paint()
          ..color = const ui.Color(0x53586930)
          ..maskFilter = const ui.MaskFilter.blur(ui.BlurStyle.normal, 11),
      );
      c.restore();
    }
  }

  void _makeForeground() {
    for (var row = 0; row < layers.location.rows; row++) {
      final r = row;
      final runs = _knownWalls.southRuns
          .where((run) => (run.$1.dy / 32).round() - 1 == r)
          .toList();
      final doors = _knownDoors.where((d) => d.cellsA.first.y == r).toList();
      if (runs.isEmpty && doors.isEmpty) continue;
      _foreground[r] = _record((c) {
        for (final run in runs) {
          _face(c, run.$1, run.$2);
          final capStrip = ui.Path.combine(
            ui.PathOperation.intersect,
            _knownWalls.path.shift(rise),
            ui.Path()..addRect(
              ui.Rect.fromLTRB(
                run.$1.dx,
                run.$1.dy - 17,
                run.$2.dx,
                run.$1.dy - 12,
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
    _base.dispose();
    _architecture?.dispose();
    _details?.dispose();
    for (final p in _plantForeground.values) {
      p.dispose();
    }
    _knowledgeMask?.dispose();
    for (final p in _foreground.values) {
      p.dispose();
    }
  }
}
