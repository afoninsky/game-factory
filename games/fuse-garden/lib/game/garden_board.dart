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
  final Map<int, double> _growthStarted = <int, double>{};
  double? _burnStarted;
  List<GardenPosition> _burnCells = const <GardenPosition>[];
  Map<int, CellStage> _burnStages = const <int, CellStage>{};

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
      _burnStages = const <int, CellStage>{};
    }
    _growthStarted.removeWhere((_, start) => _time - start > .9);
    super.update(dt);
  }

  void _captureStateChanges() {
    final state = session.state;
    if (_knownSeed != state.seed || _knownStages.length != state.cells.length) {
      _knownSeed = state.seed;
      _knownRevision = state.revision;
      _knownScore = state.score;
      _knownStages = List<CellStage>.of(state.cells);
      _growthStarted.clear();
      _burnStarted = null;
      return;
    }
    if (_knownRevision == state.revision) return;

    final previous = _knownStages;
    for (var index = 0; index < state.cells.length; index++) {
      final before = previous[index];
      final after = state.cells[index];
      if ((before == CellStage.empty && after == CellStage.young) ||
          (before == CellStage.young && after == CellStage.mature)) {
        _growthStarted[index] = _time;
      }
    }

    if (state.score > _knownScore && state.lastBurn != null) {
      _burnStarted = _time;
      _burnCells = state.lastBurn!.cells.toList(growable: false);
      _burnStages = <int, CellStage>{
        for (final position in _burnCells)
          position.index: previous[position.index],
      };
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
    _drawBed(canvas, width, height, paint);
    _drawSoilCells(canvas, cellWidth, cellHeight, paint);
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
    position.column * cellWidth + 2,
    position.row * cellHeight + 2,
    cellWidth - 4,
    cellHeight - 4,
  );

  Offset _cellCenter(
    GardenPosition position,
    double cellWidth,
    double cellHeight,
  ) => Offset(
    (position.column + .5) * cellWidth,
    (position.row + .5) * cellHeight,
  );

  void _drawBed(Canvas canvas, double width, double height, Paint paint) {
    final bed = RRect.fromRectAndRadius(
      Rect.fromLTWH(0, 0, width, height),
      const Radius.circular(30),
    );
    canvas.drawRRect(
      bed.shift(const Offset(0, 6)),
      paint..color = const Color(0x660c2f1b),
    );
    canvas.drawRRect(bed, paint..color = GardenTheme.forest);
    canvas.drawRRect(
      bed.deflate(6),
      paint
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[GardenTheme.soilLight, GardenTheme.soil],
        ).createShader(Rect.fromLTWH(0, 0, width, height)),
    );
    paint.shader = null;
    canvas.drawRRect(
      bed.deflate(6),
      paint
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..color = GardenTheme.parchment.withValues(alpha: .75),
    );
  }

  void _drawSoilCells(
    Canvas canvas,
    double cellWidth,
    double cellHeight,
    Paint paint,
  ) {
    for (var row = 0; row < gardenRows; row++) {
      for (var column = 0; column < gardenColumns; column++) {
        final position = GardenPosition(row, column);
        final rect = _cellRect(position, cellWidth, cellHeight);
        final radius = Radius.circular(math.min(rect.width, rect.height) * .18);
        final slot = RRect.fromRectAndRadius(rect, radius);
        final outer = position.isOuterRing;
        canvas.drawRRect(
          slot,
          paint
            ..style = PaintingStyle.fill
            ..color = outer
                ? GardenTheme.parchment.withValues(alpha: .38)
                : ((row + column).isEven
                      ? GardenTheme.soilDark.withValues(alpha: .18)
                      : GardenTheme.soilLight.withValues(alpha: .12)),
        );
        canvas.drawRRect(
          slot,
          paint
            ..style = PaintingStyle.stroke
            ..strokeWidth = outer ? 1.6 : 1
            ..color = outer
                ? GardenTheme.danger.withValues(alpha: .58)
                : GardenTheme.parchment.withValues(alpha: .12),
        );
        if (outer) _drawThornMark(canvas, rect, paint);
      }
    }
  }

  void _drawThornMark(Canvas canvas, Rect rect, Paint paint) {
    final center = rect.center;
    final edge = rect.width < rect.height ? rect.width : rect.height;
    final top = Path()
      ..moveTo(center.dx - edge * .1, rect.top + 5)
      ..lineTo(center.dx, rect.top + 1)
      ..lineTo(center.dx + edge * .1, rect.top + 5)
      ..close();
    canvas.drawPath(
      top,
      paint..color = GardenTheme.danger.withValues(alpha: .82),
    );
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
          canvas.drawLine(
            start,
            end,
            paint
              ..style = PaintingStyle.stroke
              ..strokeCap = StrokeCap.round
              ..strokeWidth = selected ? 7 : 6
              ..color = GardenTheme.soilDark.withValues(alpha: .72),
          );
          canvas.drawLine(
            start,
            end,
            paint
              ..strokeWidth = selected ? 4.5 : 3.5
              ..color = selected ? GardenTheme.forecast : GardenTheme.leaf,
          );
        }
      }
    }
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

    canvas.drawPath(
      path,
      paint
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = 7
        ..color = GardenTheme.soilDark.withValues(alpha: .45),
    );
    final phase = reducedMotion ? 0.0 : (_time * 28) % 13;
    paint
      ..strokeWidth = 4
      ..color = GardenTheme.forecast;
    for (final metric in path.computeMetrics()) {
      for (double distance = phase; distance < metric.length; distance += 13) {
        canvas.drawPath(
          metric.extractPath(distance, math.min(distance + 6, metric.length)),
          paint,
        );
      }
    }

    final pulse = reducedMotion ? 0.0 : math.sin(_time * 5) * 2;
    canvas.drawCircle(
      source,
      10 + pulse * .25,
      paint
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..color = GardenTheme.forecast,
    );
    final diamond = Path()
      ..moveTo(target.dx, target.dy - 11 - pulse)
      ..lineTo(target.dx + 11 + pulse, target.dy)
      ..lineTo(target.dx, target.dy + 11 + pulse)
      ..lineTo(target.dx - 11 - pulse, target.dy)
      ..close();
    canvas.drawPath(
      diamond,
      paint
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..color = GardenTheme.forecast,
    );
  }

  void _drawCell(
    Canvas canvas,
    Rect rect,
    GardenPosition position,
    Paint paint,
  ) {
    final stage = session.state.stageAt(position);
    final isRoot = rootBeds.contains(position);
    final isPreview = preview.contains(position);
    final isFocused = focused == position;

    if (isRoot) _drawRootPlanter(canvas, rect, paint);
    if (stage == CellStage.ash) _drawAsh(canvas, rect, paint);
    if (stage == CellStage.young || stage == CellStage.mature) {
      final scale = _growthScale(position.index);
      _drawPlant(
        canvas,
        rect,
        position,
        stage,
        paint,
        scale: scale * (isPreview ? 1.08 : 1),
        lifted: isPreview,
      );
    }

    if (isPreview || isFocused) {
      final outline = RRect.fromRectAndRadius(
        rect.deflate(1),
        Radius.circular(math.min(rect.width, rect.height) * .2),
      );
      canvas.drawRRect(
        outline,
        paint
          ..style = PaintingStyle.stroke
          ..strokeWidth = isFocused ? 3.5 : 3
          ..color = isFocused ? GardenTheme.cream : GardenTheme.forecast,
      );
    }
  }

  double _growthScale(int index) {
    if (reducedMotion) return 1;
    final started = _growthStarted[index];
    if (started == null) return 1;
    final t = ((_time - started) / .62).clamp(0.0, 1.0);
    final eased = 1 - math.pow(1 - t, 3).toDouble();
    final bounce = math.sin(t * math.pi) * .12;
    return (.16 + eased * .84 + bounce).clamp(.16, 1.08);
  }

  void _drawRootPlanter(Canvas canvas, Rect rect, Paint paint) {
    final center = Offset(rect.center.dx, rect.bottom - 9);
    canvas.drawOval(
      Rect.fromCenter(center: center, width: rect.width * .58, height: 14),
      paint..color = GardenTheme.soilDark.withValues(alpha: .46),
    );
    canvas.drawOval(
      Rect.fromCenter(center: center, width: rect.width * .5, height: 10),
      paint
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..color = GardenTheme.parchment,
    );
  }

  void _drawPlant(
    Canvas canvas,
    Rect rect,
    GardenPosition position,
    CellStage stage,
    Paint paint, {
    required double scale,
    bool lifted = false,
    double opacity = 1,
  }) {
    final size = math.min(rect.width, rect.height);
    final center = Offset(rect.center.dx, rect.center.dy + size * .16);
    final flowerCenter = Offset(0, -size * .26);
    final petalColor =
        _petalColors[(position.index + session.state.seed) %
            _petalColors.length];
    canvas.save();
    canvas.translate(center.dx, center.dy - (lifted ? size * .06 : 0));
    canvas.scale(scale, scale);

    final stem = Path()
      ..moveTo(0, size * .2)
      ..quadraticBezierTo(-size * .035, -size * .02, 0, -size * .24);
    canvas.drawPath(
      stem,
      paint
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = math.max(3, size * .07)
        ..color = GardenTheme.forest.withValues(alpha: opacity),
    );
    _drawLeaf(
      canvas,
      Offset(-size * .02, -size * .01),
      size * .24,
      -2.6,
      GardenTheme.leafLight.withValues(alpha: opacity),
      paint,
    );
    _drawLeaf(
      canvas,
      Offset(size * .02, size * .06),
      size * .23,
      -.45,
      GardenTheme.leaf.withValues(alpha: opacity),
      paint,
    );

    if (stage == CellStage.young) {
      final bud = Rect.fromCenter(
        center: flowerCenter,
        width: size * .18,
        height: size * .25,
      );
      canvas.drawOval(
        bud,
        paint..color = GardenTheme.leafLight.withValues(alpha: opacity),
      );
      canvas.drawArc(
        bud,
        -math.pi * .8,
        math.pi * .62,
        false,
        paint
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = GardenTheme.cream.withValues(alpha: opacity * .78),
      );
    } else {
      canvas.save();
      canvas.translate(flowerCenter.dx, flowerCenter.dy);
      for (var petal = 0; petal < 8; petal++) {
        canvas.save();
        canvas.rotate(petal * math.pi / 4);
        canvas.drawOval(
          Rect.fromCenter(
            center: Offset(0, -size * .16),
            width: size * .22,
            height: size * .31,
          ),
          paint..color = petalColor.withValues(alpha: opacity),
        );
        canvas.restore();
      }
      canvas.drawCircle(
        Offset.zero,
        size * .13,
        paint..color = GardenTheme.flowerYellow.withValues(alpha: opacity),
      );
      canvas.drawCircle(
        Offset.zero,
        size * .055,
        paint..color = GardenTheme.soilDark.withValues(alpha: opacity),
      );
      canvas.drawCircle(
        Offset(-size * .035, -size * .04),
        size * .026,
        paint..color = GardenTheme.cream.withValues(alpha: opacity * .85),
      );
      canvas.restore();
    }
    canvas.restore();
  }

  void _drawLeaf(
    Canvas canvas,
    Offset origin,
    double length,
    double angle,
    Color color,
    Paint paint,
  ) {
    canvas.save();
    canvas.translate(origin.dx, origin.dy);
    canvas.rotate(angle);
    final leaf = Path()
      ..moveTo(0, 0)
      ..quadraticBezierTo(length * .5, -length * .44, length, 0)
      ..quadraticBezierTo(length * .5, length * .36, 0, 0)
      ..close();
    canvas.drawPath(
      leaf,
      paint
        ..style = PaintingStyle.fill
        ..color = color,
    );
    canvas.drawLine(
      Offset(length * .12, 0),
      Offset(length * .82, 0),
      paint
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = GardenTheme.forest.withValues(alpha: .48),
    );
    canvas.restore();
  }

  void _drawAsh(Canvas canvas, Rect rect, Paint paint) {
    final size = math.min(rect.width, rect.height);
    final patch = Path()
      ..moveTo(rect.left + size * .16, rect.center.dy)
      ..quadraticBezierTo(
        rect.left + size * .28,
        rect.top + size * .18,
        rect.center.dx,
        rect.top + size * .23,
      )
      ..quadraticBezierTo(
        rect.right - size * .14,
        rect.top + size * .28,
        rect.right - size * .12,
        rect.center.dy,
      )
      ..quadraticBezierTo(
        rect.right - size * .22,
        rect.bottom - size * .18,
        rect.center.dx,
        rect.bottom - size * .2,
      )
      ..quadraticBezierTo(
        rect.left + size * .12,
        rect.bottom - size * .2,
        rect.left + size * .16,
        rect.center.dy,
      )
      ..close();
    canvas.drawPath(
      patch,
      paint
        ..style = PaintingStyle.fill
        ..color = GardenTheme.ash,
    );
    canvas.drawPath(
      patch,
      paint
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = GardenTheme.ashLight,
    );
    final center = rect.center;
    canvas.drawLine(
      Offset(center.dx, center.dy - size * .16),
      Offset(center.dx - size * .08, center.dy + size * .17),
      paint
        ..strokeWidth = 2.2
        ..color = GardenTheme.soilDark,
    );
    canvas.drawLine(
      Offset(center.dx - size * .02, center.dy),
      Offset(center.dx + size * .13, center.dy + size * .08),
      paint,
    );
    canvas.drawLine(
      Offset(center.dx, center.dy - size * .16),
      Offset(center.dx + size * .09, center.dy - size * .25),
      paint,
    );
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
      final rect = _cellRect(position, cellWidth, cellHeight);
      final oldStage = _burnStages[position.index] ?? CellStage.young;
      if (oldStage == CellStage.mature && t < .5) {
        _drawPlant(
          canvas,
          rect,
          position,
          CellStage.mature,
          paint,
          scale: 1.08 - t * .65,
          lifted: true,
          opacity: (1 - t * 1.8).clamp(0.0, 1.0),
        );
      }
      canvas.drawCircle(
        center,
        7 + t * cellWidth * .34,
        paint
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3 * (1 - t)
          ..color = GardenTheme.forecast.withValues(alpha: 1 - t),
      );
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
    }
  }
}
