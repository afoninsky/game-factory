import 'dart:math' as math;

import 'package:flame/game.dart';
import 'package:flutter/material.dart';

import '../ui/garden_theme.dart';
import 'garden_rules.dart';
import 'garden_session.dart';

final class GardenBoardGame extends FlameGame {
  GardenBoardGame(this.session);

  final GardenSession session;
  Set<GardenPosition> preview = const <GardenPosition>{};
  GardenPosition? focused;
  bool reducedMotion = false;

  double _time = 0;
  int? _knownSeed;
  int _knownRevision = -1;
  int _knownScore = 0;
  List<CellStage> _knownStages = const <CellStage>[];
  double? _burnStarted;
  List<GardenPosition> _burnCells = const <GardenPosition>[];

  static const List<Color> _petalColors = <Color>[
    GardenTheme.flowerPink,
    GardenTheme.flowerCoral,
    GardenTheme.flowerPurple,
    GardenTheme.flowerBlue,
    GardenTheme.flowerYellow,
  ];

  @override
  Color backgroundColor() => Colors.transparent;

  @override
  void update(double dt) {
    _time += math.min(dt, .05);
    _captureStateChanges();
    if (_burnStarted != null && _time - _burnStarted! > 1.15) {
      _burnStarted = null;
      _burnCells = const <GardenPosition>[];
    }
    super.update(dt);
  }

  void _captureStateChanges() {
    final state = session.state;
    if (_knownSeed != state.seed || _knownStages.length != state.cells.length) {
      _knownSeed = state.seed;
      _knownRevision = state.revision;
      _knownScore = state.score;
      _knownStages = List<CellStage>.of(state.cells);
      _burnStarted = null;
      return;
    }
    if (_knownRevision == state.revision) return;

    if (state.score > _knownScore && state.lastBurn != null) {
      _burnStarted = _time;
      _burnCells = state.lastBurn!.cells.toList(growable: false);
    }

    _knownRevision = state.revision;
    _knownScore = state.score;
    _knownStages = List<CellStage>.of(state.cells);
  }

  @override
  void render(Canvas canvas) {
    super.render(canvas);
    final width = size.x;
    final height = size.y;
    if (width <= 0 || height <= 0) return;

    final cellWidth = width / gardenColumns;
    final cellHeight = height / gardenRows;
    final paint = Paint()..style = PaintingStyle.fill;
    _drawPlantingRows(canvas, width, height, cellHeight, paint);
    _drawDangerHedge(canvas, width, height, cellWidth, cellHeight, paint);
    _drawLivingVines(canvas, cellWidth, cellHeight, paint);
    _drawForecast(canvas, cellWidth, cellHeight, paint);

    for (var row = 0; row < gardenRows; row++) {
      for (var column = 0; column < gardenColumns; column++) {
        final position = GardenPosition(row, column);
        _drawCell(
          canvas,
          _cellRect(position, cellWidth, cellHeight),
          position,
          paint,
        );
      }
    }
    _drawBurnCelebration(canvas, cellWidth, cellHeight, paint);
  }

  Rect _cellRect(
    GardenPosition position,
    double cellWidth,
    double cellHeight,
  ) => Rect.fromLTWH(
    position.column * cellWidth,
    position.row * cellHeight,
    cellWidth,
    cellHeight,
  );

  Offset _cellCenter(
    GardenPosition position,
    double cellWidth,
    double cellHeight,
  ) => Offset(
    (position.column + .5) * cellWidth,
    (position.row + .5) * cellHeight,
  );

  void _drawPlantingRows(
    Canvas canvas,
    double width,
    double height,
    double cellHeight,
    Paint paint,
  ) {
    for (var row = 1; row < gardenRows; row += 2) {
      final y = (row + .5) * cellHeight;
      final path = Path()
        ..moveTo(width * .06, y + math.sin(row * 1.7) * 2)
        ..cubicTo(width * .28, y - 5, width * .67, y + 6, width * .94, y - 1);
      canvas.drawPath(
        path,
        paint
          ..shader = null
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = cellHeight * .44
          ..color = GardenTheme.soilDark.withValues(alpha: .09),
      );
      canvas.drawPath(
        path,
        paint
          ..strokeWidth = 1.4
          ..color = GardenTheme.parchment.withValues(alpha: .11),
      );
    }
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(width * .2, height * .34),
        width: width * .28,
        height: cellHeight * .55,
      ),
      paint
        ..style = PaintingStyle.fill
        ..color = GardenTheme.soilLight.withValues(alpha: .08),
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(width * .72, height * .66),
        width: width * .34,
        height: cellHeight * .62,
      ),
      paint..color = GardenTheme.soilDark.withValues(alpha: .1),
    );
  }

  void _drawDangerHedge(
    Canvas canvas,
    double width,
    double height,
    double cellWidth,
    double cellHeight,
    Paint paint,
  ) {
    final edge = Path()
      ..moveTo(cellWidth * .42, cellHeight * .26)
      ..cubicTo(
        width * .3,
        3,
        width * .7,
        8,
        width - cellWidth * .38,
        cellHeight * .25,
      )
      ..cubicTo(
        width - 2,
        height * .28,
        width - 8,
        height * .74,
        width - cellWidth * .34,
        height - cellHeight * .27,
      )
      ..cubicTo(
        width * .68,
        height - 4,
        width * .28,
        height - 8,
        cellWidth * .4,
        height - cellHeight * .25,
      )
      ..cubicTo(
        4,
        height * .72,
        8,
        height * .28,
        cellWidth * .42,
        cellHeight * .26,
      )
      ..close();
    canvas.drawPath(
      edge,
      paint
        ..shader = null
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..strokeWidth = 5
        ..color = GardenTheme.forestDark.withValues(alpha: .58),
    );
    canvas.drawPath(
      edge,
      paint
        ..strokeWidth = 2.4
        ..color = GardenTheme.leafLight.withValues(alpha: .78),
    );

    for (var row = 0; row < gardenRows; row++) {
      for (var column = 0; column < gardenColumns; column++) {
        final position = GardenPosition(row, column);
        if (!position.isOuterRing || (position.index + row).isOdd) continue;
        final center = _cellCenter(position, cellWidth, cellHeight);
        final towardCenter = Offset(width / 2, height / 2) - center;
        final length = towardCenter.distance;
        final inset = length == 0 ? Offset.zero : towardCenter / length * 8;
        final marker = center + inset;
        canvas.drawCircle(
          marker + const Offset(0, 2),
          5.5,
          paint
            ..style = PaintingStyle.fill
            ..color = GardenTheme.forestDark.withValues(alpha: .6),
        );
        canvas.drawCircle(marker, 4.2, paint..color = GardenTheme.danger);
        canvas.drawCircle(
          marker - const Offset(1.2, 1.4),
          1.25,
          paint..color = GardenTheme.cream.withValues(alpha: .82),
        );
      }
    }
  }

  void _drawLivingVines(
    Canvas canvas,
    double cellWidth,
    double cellHeight,
    Paint paint,
  ) {
    bool live(GardenPosition position) {
      final stage = session.state.stageAt(position);
      return stage == CellStage.young || stage == CellStage.mature;
    }

    for (var row = 0; row < gardenRows; row++) {
      for (var column = 0; column < gardenColumns; column++) {
        final position = GardenPosition(row, column);
        if (!live(position)) continue;
        for (final neighbour in <GardenPosition>[
          if (column + 1 < gardenColumns) GardenPosition(row, column + 1),
          if (row + 1 < gardenRows) GardenPosition(row + 1, column),
        ]) {
          if (!live(neighbour)) continue;
          final start = _cellCenter(position, cellWidth, cellHeight);
          final end = _cellCenter(neighbour, cellWidth, cellHeight);
          final selected =
              preview.contains(position) && preview.contains(neighbour);
          final bend =
              ((position.index * 17 + session.state.seed) % 9 - 4) * .8;
          final delta = end - start;
          final control =
              (start + end) / 2 + Offset(-delta.dy, delta.dx) * (bend / 28);
          final vine = Path()
            ..moveTo(start.dx, start.dy)
            ..quadraticBezierTo(control.dx, control.dy, end.dx, end.dy);
          canvas.drawPath(
            vine,
            paint
              ..style = PaintingStyle.stroke
              ..strokeCap = StrokeCap.round
              ..strokeWidth = selected ? 6 : 4
              ..color = GardenTheme.soilDark.withValues(alpha: .52),
          );
          canvas.drawPath(
            vine,
            paint
              ..strokeWidth = selected ? 3.5 : 2.15
              ..color = selected
                  ? GardenTheme.forecast
                  : GardenTheme.leafLight.withValues(alpha: .82),
          );
          _drawVineLeaf(canvas, control, delta.direction + .9, selected, paint);
        }
      }
    }
  }

  void _drawVineLeaf(
    Canvas canvas,
    Offset center,
    double angle,
    bool selected,
    Paint paint,
  ) {
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(angle);
    final leaf = Path()
      ..moveTo(0, 0)
      ..quadraticBezierTo(5, -5, 11, 0)
      ..quadraticBezierTo(5, 4, 0, 0)
      ..close();
    canvas.drawPath(
      leaf,
      paint
        ..style = PaintingStyle.fill
        ..color = selected ? GardenTheme.flowerYellow : GardenTheme.leaf,
    );
    canvas.restore();
  }

  void _drawForecast(
    Canvas canvas,
    double cellWidth,
    double cellHeight,
    Paint paint,
  ) {
    final forecast = session.state.forecast;
    if (forecast == null) return;
    final source = _cellCenter(forecast.source, cellWidth, cellHeight);
    final target = _cellCenter(forecast.target, cellWidth, cellHeight);
    final delta = target - source;
    final control = (source + target) / 2 + Offset(-delta.dy, delta.dx) * .12;
    final path = Path()
      ..moveTo(source.dx, source.dy)
      ..quadraticBezierTo(control.dx, control.dy, target.dx, target.dy);

    final phase = reducedMotion ? 0.0 : (_time * 28) % 13;
    paint
      ..shader = null
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 3.4
      ..color = GardenTheme.forecast;
    for (final metric in path.computeMetrics()) {
      for (double distance = phase; distance < metric.length; distance += 13) {
        canvas.drawPath(
          metric.extractPath(distance, math.min(distance + 4.5, metric.length)),
          paint,
        );
      }
    }

    final pulse = reducedMotion ? 0.0 : math.sin(_time * 5) * 2;
    canvas.drawCircle(
      source,
      11 + pulse * .35,
      paint
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..color = GardenTheme.forecast.withValues(alpha: .9),
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: target + const Offset(0, 5),
        width: 25 + pulse,
        height: 13 + pulse * .35,
      ),
      paint
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..color = GardenTheme.forecast,
    );
    canvas.drawCircle(
      target - const Offset(0, 4),
      3.2 + pulse * .12,
      paint
        ..style = PaintingStyle.fill
        ..color = GardenTheme.flowerYellow,
    );
  }

  void _drawCell(
    Canvas canvas,
    Rect rect,
    GardenPosition position,
    Paint paint,
  ) {
    final isRoot = rootBeds.contains(position);
    final isPreview = preview.contains(position);
    final isFocused = focused == position;

    if (isPreview || isFocused) {
      _drawGroundHalo(canvas, rect, isFocused, paint);
    }
    if (isRoot) _drawRootPlanter(canvas, rect, position, paint);
    // Living plants are transparent raster objects in GardenScreen. Keeping
    // plants and settled ash in the Flutter layer gives their detailed edges
    // one cached decode while this canvas remains responsible for vines,
    // forecast, and short-lived particles.
  }

  void _drawGroundHalo(Canvas canvas, Rect rect, bool focused, Paint paint) {
    final size = math.min(rect.width, rect.height);
    final halo = Rect.fromCenter(
      center: Offset(rect.center.dx, rect.center.dy + size * .22),
      width: size * .82,
      height: size * .36,
    );
    canvas.drawOval(
      halo,
      paint
        ..shader = RadialGradient(
          colors: <Color>[
            (focused ? GardenTheme.cream : GardenTheme.forecast).withValues(
              alpha: .42,
            ),
            Colors.transparent,
          ],
        ).createShader(halo)
        ..style = PaintingStyle.fill,
    );
    paint.shader = null;
    canvas.drawArc(
      halo,
      .12,
      math.pi * 1.7,
      false,
      paint
        ..style = PaintingStyle.stroke
        ..strokeWidth = focused ? 3.2 : 2.6
        ..color = focused ? GardenTheme.cream : GardenTheme.forecast,
    );
  }

  void _drawRootPlanter(
    Canvas canvas,
    Rect rect,
    GardenPosition position,
    Paint paint,
  ) {
    final size = math.min(rect.width, rect.height);
    final center = Offset(rect.center.dx, rect.center.dy + size * .22);
    canvas.drawOval(
      Rect.fromCenter(
        center: center + const Offset(0, 4),
        width: size * .82,
        height: size * .3,
      ),
      paint
        ..shader = null
        ..style = PaintingStyle.fill
        ..color = GardenTheme.forestDark.withValues(alpha: .5),
    );
    canvas.drawOval(
      Rect.fromCenter(center: center, width: size * .68, height: size * .22),
      paint..color = GardenTheme.soilDark,
    );
    for (var stone = 0; stone < 8; stone++) {
      final angle = math.pi * 2 * stone / 8;
      final stoneCenter =
          center +
          Offset(math.cos(angle) * size * .31, math.sin(angle) * size * .1);
      final stoneRect = Rect.fromCenter(
        center: stoneCenter,
        width: size * (.16 + ((stone + position.index) % 3) * .015),
        height: size * .13,
      );
      canvas.drawOval(
        stoneRect,
        paint
          ..shader = LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: <Color>[
              GardenTheme.cream,
              GardenTheme.parchment,
              GardenTheme.wood,
            ],
          ).createShader(stoneRect)
          ..style = PaintingStyle.fill,
      );
    }
    paint.shader = null;
  }

  void _drawBurnCelebration(
    Canvas canvas,
    double cellWidth,
    double cellHeight,
    Paint paint,
  ) {
    if (reducedMotion || _burnStarted == null) return;
    for (var index = 0; index < _burnCells.length; index++) {
      final position = _burnCells[index];
      final delay = math.min(index * .045, .28);
      final t = ((_time - _burnStarted! - delay) / .72).clamp(0.0, 1.0);
      if (t <= 0 || t >= 1) continue;
      final center = _cellCenter(position, cellWidth, cellHeight);
      for (var particle = 0; particle < 5; particle++) {
        final angle = particle * math.pi * .4 + position.index * .73;
        final travel = t * cellWidth * (.22 + particle * .035);
        final point =
            center + Offset(math.cos(angle), math.sin(angle) - .5) * travel;
        canvas.save();
        canvas.translate(point.dx, point.dy);
        canvas.rotate(angle + t * 3);
        canvas.drawOval(
          Rect.fromCenter(center: Offset.zero, width: 5, height: 9),
          paint
            ..style = PaintingStyle.fill
            ..color =
                _petalColors[(position.index + particle) % _petalColors.length]
                    .withValues(alpha: 1 - t),
        );
        canvas.restore();
      }
      for (var mote = 0; mote < 7; mote++) {
        final angle = mote * 1.71 + position.index * .47;
        final travel = t * cellWidth * (.18 + mote * .025);
        final point =
            center +
            Offset(
              math.cos(angle) * travel,
              -t * cellHeight * .3 + math.sin(angle) * travel * .28,
            );
        canvas.drawCircle(
          point,
          (3.6 - t * 2.1).clamp(1.1, 3.6),
          paint
            ..style = PaintingStyle.fill
            ..color = (mote.isEven ? GardenTheme.ashLight : GardenTheme.ash)
                .withValues(alpha: (1 - t) * .72),
        );
      }
    }
  }
}
