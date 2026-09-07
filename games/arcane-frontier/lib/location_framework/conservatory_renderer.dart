import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'conservatory_layers.dart';
import 'conservatory_tiles.dart';
import 'grid_location.dart';

enum ConservatoryView { structure, environment, finalView, atlas }

class ConservatoryPainter extends CustomPainter {
  ConservatoryPainter({
    required this.layers,
    required this.kit,
    required this.view,
    this.player,
    this.route = const [],
    this.selectedFixture,
  });
  final ConservatoryLayers layers;
  final ConservatoryTileKit kit;
  final ConservatoryView view;
  final Cell? player;
  final List<Cell> route;
  final String? selectedFixture;
  static const unit = 32.0;
  Rect rect(Cell c) => Rect.fromLTWH(c.x * unit, c.y * unit, unit, unit);
  Offset center(Cell c) => rect(c).center;

  @override
  void paint(Canvas canvas, Size size) {
    final location = layers.location;
    if (view == ConservatoryView.atlas) {
      final fit = math.min(
        size.width / kit.atlas.width,
        size.height / kit.atlas.height,
      );
      canvas.drawRect(
        Offset.zero & size,
        Paint()..color = const Color(0xffc0cabb),
      );
      canvas.drawImageRect(
        kit.atlas,
        Rect.fromLTWH(
          0,
          0,
          kit.atlas.width.toDouble(),
          kit.atlas.height.toDouble(),
        ),
        Rect.fromLTWH(
          (size.width - kit.atlas.width * fit) / 2,
          0,
          kit.atlas.width * fit,
          kit.atlas.height * fit,
        ),
        Paint()..filterQuality = FilterQuality.low,
      );
      return;
    }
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
    canvas.drawRect(bounds, Paint()..color = const Color(0xff495b4d));
    for (var y = 0; y < location.rows; y++) {
      for (var x = 0; x < location.columns; x++) {
        final cell = Cell(x, y);
        if (!location.floor.contains(cell)) {
          kit.paint(canvas, 'soil/${(x * 13 + y * 7) % 3}', rect(cell));
        }
      }
    }
    for (final cell in location.floor) {
      kit.paint(
        canvas,
        'floor/${ConservatoryTileKit.floorPhase(cell)}',
        rect(cell),
        opacity: view == ConservatoryView.environment ? .35 : 1,
      );
    }
    if (view != ConservatoryView.environment) {
      _contactShadows(canvas);
      for (final tile in location.wallTiles) {
        kit.paint(
          canvas,
          'wall/${tile.mask}/${ConservatoryTileKit.wallPhase(tile.cell)}/${tile.variant}',
          rect(tile.cell),
        );
      }
      for (final door in location.doors) {
        _door(canvas, door);
      }
    }
    // The glazing is installed architecture; both structural and environmental
    // review retain it so every planted bay has a visible physical support.
    for (final tile in layers.wallPlanting) {
      kit.paint(
        canvas,
        'trellis/${tile.mask}/${tile.variant}',
        rect(tile.cell),
      );
    }
    if (view != ConservatoryView.structure) {
      // Soil stains stay on existing solid supports; no decoration creates a
      // phantom obstacle on the accepted floor or reserved interaction approach.
      for (final cell in location.walk.difference(location.reserved)) {
        if ((cell.x * 11 + cell.y * 7) % 4 == 0 &&
            !location.fixtures.any((f) => f.approach == cell) &&
            Direction.cardinals.any(
              (d) => location.wall.contains(cell.toward(d)),
            )) {
          kit.paint(
            canvas,
            'moss/${(cell.x + cell.y) % 3}',
            rect(cell),
            opacity: .24,
          );
        }
      }
      for (final tile in layers.wallPlanting) {
        kit.paint(canvas, 'moss/${tile.variant}', rect(tile.cell));
      }
      for (final tile in layers.irrigation) {
        kit.paint(canvas, 'pipe/${tile.mask}/${tile.variant}', rect(tile.cell));
        _terminal(canvas, tile);
      }
      for (final tile in layers.roots) {
        kit.paint(canvas, 'root/${tile.mask}/${tile.variant}', rect(tile.cell));
        _terminal(canvas, tile);
      }
      for (final tile in layers.planting) {
        kit.paint(
          canvas,
          '${tile.kind == ConservatoryPlantKind.floorPlanter ? 'planter' : 'plant'}/${tile.variant}',
          rect(tile.cell),
        );
        if (tile.anchor) {
          canvas.drawCircle(
            center(tile.cell),
            2.8,
            Paint()..color = const Color(0xffbeaf70),
          );
          canvas.drawCircle(
            center(tile.cell),
            1.3,
            Paint()..color = const Color(0xff345744),
          );
        }
      }
      for (final fixture in layers.workstations) {
        final path = Path()
          ..moveTo(center(fixture.mount).dx, center(fixture.mount).dy)
          ..lineTo(center(fixture.cell).dx, center(fixture.cell).dy);
        canvas.drawPath(
          path,
          Paint()
            ..color = const Color(0xff93723b)
            ..style = PaintingStyle.stroke
            ..strokeWidth = fixture.port.width * unit,
        );
        canvas.drawPath(
          path,
          Paint()
            ..color = const Color(0xffb9f2e3)
            ..style = PaintingStyle.stroke
            ..strokeWidth = fixture.port.width * unit - 2,
        );
        final facing = _orientation(opposite(fixture.direction));
        kit.paint(canvas, 'workstation/$facing', rect(fixture.cell));
        if (view == ConservatoryView.finalView) {
          // The ring is an interaction affordance, not additional physical art.
          final radius = selectedFixture == fixture.id ? 15.0 : 13.0;
          canvas.drawCircle(
            center(fixture.cell),
            radius,
            Paint()
              ..color = const Color(0xfff6db87)
              ..style = PaintingStyle.stroke
              ..strokeWidth = 2.3,
          );
          canvas.drawCircle(
            center(fixture.cell) + const Offset(9, -9),
            3.6,
            Paint()..color = const Color(0xfff9edc8),
          );
          canvas.drawCircle(
            center(fixture.cell) + const Offset(9, -9),
            1.6,
            Paint()..color = const Color(0xff446d60),
          );
        }
      }
    }
    if (view == ConservatoryView.finalView) {
      if (route.length > 1) {
        final path = Path()
          ..moveTo(center(route.first).dx, center(route.first).dy);
        for (final cell in route.skip(1)) {
          path.lineTo(center(cell).dx, center(cell).dy);
        }
        canvas.drawPath(
          path,
          Paint()
            ..color = const Color(0xff45978c)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 4
            ..strokeJoin = StrokeJoin.round,
        );
      }
      _marker(canvas, location.exit, false);
      _marker(canvas, player ?? location.entry, true);
    }
    canvas.restore();
  }

  int _orientation(Direction d) => switch (d) {
    Direction.north => 0,
    Direction.east => 1,
    Direction.south => 2,
    Direction.west => 3,
    _ => throw ArgumentError('Cardinal direction required'),
  };

  void _door(Canvas canvas, DoorSeam door) {
    final cells = door.cellsA;
    final d = door.direction;
    // The threshold stays inside its owning aperture cell at the declared
    // socket edge, including north/west-facing connections.
    for (final cell in cells) {
      kit.paint(canvas, 'door/${_orientation(d)}', rect(cell));
    }
    final horizontal = d == Direction.east || d == Direction.west;
    final near = cells
        .map((c) => horizontal ? c.y : c.x)
        .reduce(math.min)
        .toDouble();
    final far = near + cells.length;
    final normal = horizontal
        ? cells.first.x + (d == Direction.east ? 1.0 : 0.0)
        : cells.first.y + (d == Direction.south ? 1.0 : 0.0);
    for (final (along, sign) in [(near, -1.0), (far, 1.0)]) {
      final p = horizontal
          ? Offset(normal * unit, (along + sign * .25) * unit)
          : Offset((along + sign * .25) * unit, normal * unit);
      final box = Rect.fromCenter(
        center: p,
        width: horizontal ? 22 : 16,
        height: horizontal ? 16 : 22,
      );
      kit.paint(canvas, 'jamb/${horizontal ? 1 : 0}', box);
    }
  }

  void _contactShadows(Canvas canvas) {
    final walls = layers.location.wall;
    for (final cell in layers.location.floor) {
      final box = rect(cell);
      for (final direction in Direction.cardinals) {
        if (!walls.contains(cell.toward(direction))) continue;
        final (strip, from, to) = switch (direction) {
          Direction.north => (
            Rect.fromLTWH(box.left, box.top, unit, 5),
            box.topCenter,
            box.topCenter + const Offset(0, 5),
          ),
          Direction.east => (
            Rect.fromLTWH(box.right - 5, box.top, 5, unit),
            box.centerRight,
            box.centerRight - const Offset(5, 0),
          ),
          Direction.south => (
            Rect.fromLTWH(box.left, box.bottom - 5, unit, 5),
            box.bottomCenter,
            box.bottomCenter - const Offset(0, 5),
          ),
          Direction.west => (
            Rect.fromLTWH(box.left, box.top, 5, unit),
            box.centerLeft,
            box.centerLeft + const Offset(5, 0),
          ),
          _ => throw StateError('Cardinal shadow required'),
        };
        canvas.drawRect(
          strip,
          Paint()
            ..shader = LinearGradient(
              colors: const [Color(0x604f5943), Color(0x004f5943)],
              begin: direction == Direction.north
                  ? Alignment.topCenter
                  : direction == Direction.west
                  ? Alignment.centerLeft
                  : direction == Direction.east
                  ? Alignment.centerRight
                  : Alignment.bottomCenter,
              end: direction == Direction.north
                  ? Alignment.bottomCenter
                  : direction == Direction.west
                  ? Alignment.centerRight
                  : direction == Direction.east
                  ? Alignment.centerLeft
                  : Alignment.topCenter,
            ).createShader(strip),
        );
        // Keep the edge geometry explicit; the shadow never changes walkability.
        assert((from - to).distance == 5);
      }
    }
  }

  void _terminal(Canvas c, SystemTile tile) {
    if (tile.endpoint != SystemEndpoint.source) return;
    final pos = center(tile.cell);
    c.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: pos, width: 13, height: 13),
        const Radius.circular(3),
      ),
      Paint()..color = const Color(0xffb99c63),
    );
    c.drawCircle(pos, 4, Paint()..color = const Color(0xffcaede1));
    c.drawCircle(pos, 1.7, Paint()..color = const Color(0xff4e7c6a));
  }

  void _marker(Canvas c, Cell cell, bool player) {
    final pos = center(cell);
    c.drawCircle(
      pos,
      player ? 9 : 7,
      Paint()
        ..color = player ? const Color(0xff254c54) : const Color(0xffaf8f4a),
    );
    if (player) {
      c.drawCircle(
        pos + const Offset(0, -2),
        3,
        Paint()..color = const Color(0xfff5e5ba),
      );
      c.drawArc(
        Rect.fromCenter(center: pos + const Offset(0, 4), width: 9, height: 7),
        math.pi,
        math.pi,
        false,
        Paint()
          ..color = const Color(0xfff5e5ba)
          ..strokeWidth = 2
          ..style = PaintingStyle.stroke,
      );
    } else {
      c.drawLine(
        pos - const Offset(3, 0),
        pos + const Offset(3, 0),
        Paint()
          ..color = const Color(0xfffff4d3)
          ..strokeWidth = 1.7,
      );
      c.drawLine(
        pos,
        pos + const Offset(3, -3),
        Paint()
          ..color = const Color(0xfffff4d3)
          ..strokeWidth = 1.7,
      );
    }
  }

  @override
  bool shouldRepaint(ConservatoryPainter oldDelegate) =>
      oldDelegate.kit != kit ||
      oldDelegate.layers != layers ||
      oldDelegate.view != view ||
      oldDelegate.player != player ||
      oldDelegate.route != route ||
      oldDelegate.selectedFixture != selectedFixture;
}
