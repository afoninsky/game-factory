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

  @override
  Color backgroundColor() => Colors.transparent;

  @override
  void update(double dt) {
    _time += math.min(dt, .05);
    super.update(dt);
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

    final background = RRect.fromRectAndRadius(
      Rect.fromLTWH(0, 0, width, height),
      const Radius.circular(26),
    );
    canvas.drawRRect(background, paint..color = GardenTheme.deepGlass);
    canvas.drawRRect(
      background.deflate(1.5),
      paint
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = GardenTheme.ivory.withValues(alpha: .32),
    );

    _drawForecast(canvas, cellWidth, cellHeight, paint);
    for (var row = 0; row < gardenRows; row++) {
      for (var column = 0; column < gardenColumns; column++) {
        final position = GardenPosition(row, column);
        final rect = Rect.fromLTWH(
          column * cellWidth + 3,
          row * cellHeight + 3,
          cellWidth - 6,
          cellHeight - 6,
        );
        _drawCell(canvas, rect, position, paint);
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
    Offset center(GardenPosition position) => Offset(
      (position.column + .5) * cellWidth,
      (position.row + .5) * cellHeight,
    );

    final source = center(forecast.source);
    final target = center(forecast.target);
    final vector = target - source;
    final length = vector.distance;
    if (length == 0) return;
    final unit = vector / length;
    final phase = reducedMotion ? 0.0 : (_time * 22) % 14;
    paint
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round
      ..color = GardenTheme.forecast;
    for (double distance = phase; distance < length; distance += 14) {
      final end = math.min(distance + 6, length);
      canvas.drawLine(source + unit * distance, source + unit * end, paint);
    }
    canvas.drawCircle(
      target,
      reducedMotion ? 7 : 7 + math.sin(_time * 4) * 1.5,
      paint..style = PaintingStyle.stroke,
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
    final radius = Radius.circular(math.min(rect.width, rect.height) * .23);
    final slot = RRect.fromRectAndRadius(rect, radius);
    canvas.drawRRect(
      slot,
      paint
        ..style = PaintingStyle.fill
        ..color = position.isOuterRing
            ? GardenTheme.danger.withValues(alpha: .10)
            : GardenTheme.glass.withValues(alpha: .72),
    );
    canvas.drawRRect(
      slot,
      paint
        ..style = PaintingStyle.stroke
        ..strokeWidth = isFocused ? 3 : 1
        ..color = isFocused
            ? GardenTheme.ivory
            : GardenTheme.ivory.withValues(alpha: .12),
    );

    if (stage == CellStage.ash) {
      canvas.save();
      canvas.clipRRect(slot.deflate(6));
      paint
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = GardenTheme.ash;
      for (double offset = -rect.height; offset < rect.width; offset += 8) {
        canvas.drawLine(
          Offset(rect.left + offset, rect.bottom),
          Offset(rect.left + offset + rect.height, rect.top),
          paint,
        );
      }
      canvas.restore();
    }

    if (stage == CellStage.young || stage == CellStage.mature) {
      final center = rect.center;
      final leafSize = math.min(rect.width, rect.height) * .22;
      paint
        ..style = PaintingStyle.fill
        ..color = isPreview ? GardenTheme.forecast : GardenTheme.mint;
      canvas.save();
      canvas.translate(center.dx, center.dy + 3);
      canvas.rotate(-.55);
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(-leafSize * .45, 0),
          width: leafSize,
          height: leafSize * .62,
        ),
        paint,
      );
      canvas.rotate(1.1);
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(leafSize * .45, 0),
          width: leafSize,
          height: leafSize * .62,
        ),
        paint,
      );
      canvas.restore();
      if (stage == CellStage.mature) {
        canvas.drawCircle(
          Offset(center.dx, center.dy - leafSize * .58),
          leafSize * .36,
          paint..color = GardenTheme.amber,
        );
        canvas.drawCircle(
          Offset(center.dx, center.dy - leafSize * .58),
          leafSize * .17,
          paint..color = GardenTheme.midnight,
        );
      }
    }

    if (isRoot) {
      final center = rect.center;
      final rootRect = Rect.fromCenter(
        center: Offset(center.dx, rect.bottom - 9),
        width: rect.width * .42,
        height: 6,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(rootRect, const Radius.circular(3)),
        paint
          ..style = PaintingStyle.fill
          ..color = GardenTheme.ivory.withValues(alpha: .78),
      );
    }

    if (isPreview) {
      canvas.drawRRect(
        slot.deflate(2),
        paint
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..color = GardenTheme.forecast,
      );
    }
  }
}
