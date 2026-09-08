import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'grid_location.dart';

enum FrameworkView {
  topology('Topology'),
  sockets('Sockets'),
  walkability('Walkability'),
  collision('Collision'),
  structure('Structure only'),
  environment('Environment only'),
  finalView('Final'),
  kit('Tile kit');

  const FrameworkView(this.label);
  final String label;
}

enum TileLayer { floor, wall, pipe, root }

/// One-cell kit. All connected profiles reach the exact cell boundary.
/// Cosmetic variants are confined to the interior, leaving seams invariant.
/// Authoring/diagnostic atlas path, not the production renderer for new locations.
/// Use location_presentation/core/renderer.dart for gameplay final surfaces.
class GridTilePainter {
  static const unit = 32.0;
  static const floorColor = Color(0xffe6e5dc);
  static const wallColor = Color(0xff879391);
  static const pipeColor = Color(0xff366b80);
  static const rootColor = Color(0xff846b4c);

  static void paintTile(
    Canvas canvas,
    Offset origin,
    TileLayer layer,
    int mask, {
    int variant = 0,
  }) {
    canvas.save();
    canvas.translate(origin.dx, origin.dy);
    const rect = Rect.fromLTWH(0, 0, unit, unit);
    final paint = Paint();
    if (layer == TileLayer.floor) {
      canvas.drawRect(
        rect,
        paint
          ..color = floorColor
          ..isAntiAlias = false,
      );
      paint.isAntiAlias = true;
      if (variant == 1) {
        canvas.drawLine(
          const Offset(9, 13),
          const Offset(15, 12),
          paint
            ..color = const Color(0xffd6d8cf)
            ..strokeWidth = .8,
        );
        canvas.drawLine(const Offset(23, 22), const Offset(26, 21), paint);
      }
    } else if (layer == TileLayer.wall) {
      canvas.drawRect(
        rect,
        paint
          ..color = wallColor
          ..isAntiAlias = false,
      );
      paint.isAntiAlias = true;
      const edges = [
        (Offset(0, 0), Offset(unit, 0)),
        (Offset(unit, 0), Offset(unit, unit)),
        (Offset(unit, unit), Offset(0, unit)),
        (Offset(0, unit), Offset(0, 0)),
      ];
      for (var i = 0; i < edges.length; i++) {
        if ((mask & (1 << i)) != 0) continue;
        final (a, b) = edges[i];
        canvas.drawLine(
          a,
          b,
          Paint()
            ..color = i < 2 ? const Color(0xffbac3bd) : const Color(0xff485d5b)
            ..strokeWidth = 3,
        );
      }
      if (variant == 1) {
        canvas.drawLine(
          const Offset(12, 15),
          const Offset(20, 16),
          Paint()
            ..color = const Color(0xff919d98)
            ..strokeWidth = 1,
        );
      }
    } else {
      final pipe = layer == TileLayer.pipe;
      const center = Offset(unit / 2, unit / 2);
      const ends = [
        Offset(16, 0),
        Offset(32, 16),
        Offset(16, 32),
        Offset(0, 16),
      ];
      final width =
          TilePort.forProfile(pipe ? TileProfile.pipe : TileProfile.root)
              .width *
          unit;
      final ink = pipe ? pipeColor : rootColor;
      for (var i = 0; i < ends.length; i++) {
        if ((mask & (1 << i)) == 0) continue;
        canvas.drawLine(
          center,
          ends[i],
          Paint()
            ..color = const Color(0xff344a46)
            ..strokeWidth = width,
        );
        canvas.drawLine(
          center,
          ends[i],
          Paint()
            ..color = ink
            ..strokeWidth = width - 1.2,
        );
      }
      canvas.drawCircle(center, (width - 1.2) / 2, Paint()..color = ink);
      if (mask != 0 && (mask & (mask - 1)) == 0) {
        canvas.drawCircle(
          center,
          width / 2 + 1.5,
          Paint()
            ..color = const Color(0xffd5d4bf)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.8,
        );
      }
    }
    canvas.restore();
  }
}

class GridLocationPainter extends CustomPainter {
  GridLocationPainter({
    required this.location,
    required this.view,
    this.player,
    this.route = const [],
    this.selectedFixture,
  });
  final GridLocation location;
  final FrameworkView view;
  final Cell? player;
  final List<Cell> route;
  final String? selectedFixture;
  static const unit = GridTilePainter.unit;
  Offset center(Cell c) => Offset((c.x + .5) * unit, (c.y + .5) * unit);
  Rect rect(Cell c) => Rect.fromLTWH(c.x * unit, c.y * unit, unit, unit);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(
      size.width / (location.columns * unit),
      size.height / (location.rows * unit),
    );
    final bounds = Rect.fromLTWH(
      0,
      0,
      location.columns * unit,
      location.rows * unit,
    );
    canvas.drawRect(bounds, Paint()..color = const Color(0xffcbd1ca));
    if (view == FrameworkView.kit) {
      _kit(canvas);
      canvas.restore();
      return;
    }
    if (view == FrameworkView.topology) {
      _topology(canvas);
      canvas.restore();
      return;
    }
    for (final tile in location.floorTiles) {
      GridTilePainter.paintTile(
        canvas,
        rect(tile.cell).topLeft,
        TileLayer.floor,
        tile.mask,
        variant: tile.variant,
      );
    }
    if (view != FrameworkView.environment) {
      for (final tile in location.wallTiles) {
        GridTilePainter.paintTile(
          canvas,
          rect(tile.cell).topLeft,
          TileLayer.wall,
          tile.mask,
          variant: tile.variant,
        );
      }
      for (final door in location.doors) {
        _door(canvas, door.cellsA.toList(), door.direction);
      }
    }
    if (view == FrameworkView.walkability || view == FrameworkView.collision) {
      for (final c in location.walk) {
        canvas.drawRect(
          rect(c),
          Paint()
            ..color = view == FrameworkView.walkability
                ? const Color(0xffacd2b8)
                : const Color(0xffe6e5dc),
        );
      }
      for (final c in location.reserved) {
        canvas.drawRect(
          rect(c).deflate(2),
          Paint()..color = const Color(0xffa9cdd8),
        );
      }
      for (final obstacle in location.obstacles) {
        for (final c in obstacle.cells) {
          canvas.drawRect(
            rect(c).deflate(1),
            Paint()..color = const Color(0xffb96a53),
          );
          _cross(canvas, center(c), 8, const Color(0xfff5e6d0));
        }
      }
      for (final fixture in location.fixtures) {
        canvas.drawRect(
          rect(fixture.cell).deflate(1),
          Paint()..color = const Color(0xffb96a53),
        );
        canvas.drawCircle(
          center(fixture.approach),
          9,
          Paint()..color = const Color(0xfff1faf2),
        );
        canvas.drawCircle(
          center(fixture.approach),
          9,
          Paint()
            ..color = const Color(0xff28684d)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2,
        );
      }
      _grid(canvas);
    } else if (view == FrameworkView.sockets) {
      _grid(canvas);
      for (final module in location.modules) {
        final box = Rect.fromLTWH(
          module.origin.x * unit,
          module.origin.y * unit,
          7 * unit,
          7 * unit,
        );
        canvas.drawRect(
          box.deflate(1),
          Paint()
            ..color = const Color(0xff86785c)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2,
        );
        _text(canvas, module.id, box.topLeft + const Offset(8, 8), 14);
      }
      for (final door in location.doors) {
        for (final c in [...door.cellsA, ...door.cellsB]) {
          canvas.drawRect(
            rect(c).deflate(3),
            Paint()..color = const Color(0xff66a8b4).withValues(alpha: .7),
          );
        }
        final a = _average(door.cellsA);
        final b = _average(door.cellsB);
        canvas.drawLine(
          a,
          b,
          Paint()
            ..color = const Color(0xfffaffed)
            ..strokeWidth = 5,
        );
        _text(canvas, '3', (a + b) / 2 + const Offset(8, -18), 15);
      }
    } else if (view != FrameworkView.structure) {
      for (final tile in location.pipes) {
        GridTilePainter.paintTile(
          canvas,
          rect(tile.cell).topLeft,
          TileLayer.pipe,
          tile.mask,
          variant: tile.variant,
        );
        _endpoint(canvas, tile.cell, tile.endpoint.name);
      }
      for (final tile in location.roots) {
        GridTilePainter.paintTile(
          canvas,
          rect(tile.cell).topLeft,
          TileLayer.root,
          tile.mask,
          variant: tile.variant,
        );
        _endpoint(canvas, tile.cell, tile.endpoint.name);
      }
      for (final obstacle in location.obstacles) {
        for (final c in obstacle.cells) {
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              rect(c).deflate(2),
              const Radius.circular(2),
            ),
            Paint()..color = const Color(0xff657472),
          );
          canvas.drawRect(
            rect(c).deflate(6),
            Paint()
              ..color = const Color(0xff9fa99e)
              ..style = PaintingStyle.stroke
              ..strokeWidth = 2,
          );
        }
      }
      for (final fixture in location.fixtures) {
        final pos = center(fixture.cell);
        canvas.drawLine(
          center(fixture.mount),
          pos,
          Paint()
            ..color = GridTilePainter.pipeColor
            ..strokeWidth = fixture.port.width * unit,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            rect(fixture.cell).deflate(1),
            const Radius.circular(4),
          ),
          Paint()..color = const Color(0xffe7cf91),
        );
        canvas.drawCircle(
          pos,
          9,
          Paint()
            ..color = const Color(0xff315b67)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3,
        );
        _cross(canvas, pos, 6, const Color(0xff315b67));
        if (selectedFixture == fixture.id) {
          canvas.drawRect(
            rect(fixture.cell).inflate(2),
            Paint()
              ..color = const Color(0xff00a0a0)
              ..style = PaintingStyle.stroke
              ..strokeWidth = 3,
          );
        }
      }
    }
    if (view != FrameworkView.environment) {
      if (route.length > 1) {
        final path = Path()
          ..moveTo(center(route.first).dx, center(route.first).dy);
        for (final c in route.skip(1)) {
          path.lineTo(center(c).dx, center(c).dy);
        }
        canvas.drawPath(
          path,
          Paint()
            ..color = const Color(0xff168d9c)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 5
            ..strokeJoin = StrokeJoin.round,
        );
      }
      _marker(canvas, location.exit, 'X', const Color(0xffe6cb78));
      _marker(canvas, player ?? location.entry, 'P', const Color(0xff294e62));
    }
    canvas.restore();
  }

  Offset _average(Iterable<Cell> cells) {
    final list = cells.toList();
    return list.map(center).reduce((a, b) => a + b) / list.length.toDouble();
  }

  void _door(Canvas canvas, List<Cell> cells, Direction direction) {
    final horizontalPassage =
        direction == Direction.east || direction == Direction.west;
    final near = cells
        .map((c) => horizontalPassage ? c.y : c.x)
        .reduce(math.min)
        .toDouble();
    final far = near + cells.length;
    final normal = horizontalPassage
        ? cells.first.x + (direction == Direction.east ? 1.0 : 0.0)
        : cells.first.y + (direction == Direction.south ? 1.0 : 0.0);
    Offset point(double along, double depth) => horizontalPassage
        ? Offset((normal + depth) * unit, along * unit)
        : Offset(along * unit, (normal + depth) * unit);
    final a = point(near, 0), b = point(far, 0);
    canvas.drawLine(
      a,
      b,
      Paint()
        ..color = const Color(0xffbca774)
        ..strokeWidth = 3,
    );
    canvas.drawLine(
      point(near, .12),
      point(far, .12),
      Paint()
        ..color = const Color(0xfff1ebcf)
        ..strokeWidth = 2,
    );
    for (final (along, sign) in [(near, -1.0), (far, 1.0)]) {
      final p = point(along + sign * .25, 0);
      final box = Rect.fromCenter(
        center: p,
        width: horizontalPassage ? 22 : 16,
        height: horizontalPassage ? 16 : 22,
      );
      canvas.drawRect(box, Paint()..color = const Color(0xff435d63));
      canvas.drawRect(box.deflate(3), Paint()..color = const Color(0xffbbc5bb));
      canvas.drawCircle(p, 2.5, Paint()..color = const Color(0xff7c6947));
    }
  }

  void _endpoint(Canvas canvas, Cell c, String kind) {
    if (kind == 'none' || kind == 'fixture') return;
    final pos = center(c);
    if (kind == 'source') {
      canvas.drawRect(
        Rect.fromCenter(center: pos, width: 12, height: 12),
        Paint()
          ..color = const Color(0xffd9decd)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
    }
  }

  void _topology(Canvas canvas) {
    for (final edge in location.graph.edges) {
      final a = location.modules.firstWhere((m) => m.id == edge.a);
      final b = location.modules.firstWhere((m) => m.id == edge.b);
      canvas.drawLine(
        center(a.center),
        center(b.center),
        Paint()
          ..color = const Color(0xff60868a)
          ..strokeWidth = 9,
      );
    }
    for (final module in location.modules) {
      final pos = center(module.center);
      canvas.drawCircle(pos, 40, Paint()..color = const Color(0xffedf0e6));
      canvas.drawCircle(
        pos,
        40,
        Paint()
          ..color = const Color(0xff375f65)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4,
      );
      _text(canvas, module.id, pos - const Offset(22, 12), 19);
      _text(canvas, module.kind.name, pos + const Offset(-38, 46), 16);
    }
  }

  void _kit(Canvas canvas) {
    _text(canvas, 'ONE CELL · SAME ENDPOINTS', const Offset(24, 24), 22);
    var row = 0;
    for (final layer in [TileLayer.wall, TileLayer.pipe, TileLayer.root]) {
      _text(canvas, layer.name.toUpperCase(), Offset(24, 86 + row * 260), 20);
      for (var mask = 0; mask < 16; mask++) {
        final origin = Offset(
          35 + (mask % 8) * 85,
          132 + row * 260 + (mask ~/ 8) * 92,
        );
        canvas.save();
        canvas.translate(origin.dx, origin.dy);
        canvas.scale(1.5);
        GridTilePainter.paintTile(canvas, Offset.zero, layer, mask);
        canvas.restore();
        _text(
          canvas,
          mask.toString().padLeft(2, '0'),
          origin + const Offset(8, 52),
          16,
        );
      }
      row++;
    }
    _text(
      canvas,
      'N=1  E=2  S=4  W=8 · two cosmetic variants',
      const Offset(24, 920),
      17,
    );
  }

  void _grid(Canvas canvas) {
    final p = Paint()
      ..color = const Color(0xff496762).withValues(alpha: .18)
      ..strokeWidth = .8;
    for (var x = 0; x <= location.columns; x++) {
      canvas.drawLine(
        Offset(x * unit, 0),
        Offset(x * unit, location.rows * unit),
        p,
      );
    }
    for (var y = 0; y <= location.rows; y++) {
      canvas.drawLine(
        Offset(0, y * unit),
        Offset(location.columns * unit, y * unit),
        p,
      );
    }
  }

  void _marker(Canvas canvas, Cell c, String label, Color color) {
    canvas.drawCircle(center(c), 12, Paint()..color = color);
    _text(
      canvas,
      label,
      center(c) - const Offset(6, 10),
      17,
      color: const Color(0xfff8f6e9),
    );
  }

  void _cross(Canvas canvas, Offset c, double radius, Color color) {
    final p = Paint()
      ..color = color
      ..strokeWidth = 2;
    canvas.drawLine(c - Offset(radius, 0), c + Offset(radius, 0), p);
    canvas.drawLine(c - Offset(0, radius), c + Offset(0, radius), p);
  }

  void _text(
    Canvas canvas,
    String text,
    Offset position,
    double size, {
    Color color = const Color(0xff284949),
  }) {
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          fontSize: size,
          color: color,
          fontFamily: 'SourceSans3',
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    painter.paint(canvas, position);
  }

  @override
  bool shouldRepaint(covariant GridLocationPainter old) =>
      old.location != location ||
      old.view != view ||
      old.player != player ||
      old.route != route ||
      old.selectedFixture != selectedFixture;
}
