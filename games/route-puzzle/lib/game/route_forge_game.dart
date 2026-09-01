import 'dart:math' as math;

import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:flutter/material.dart';

import '../ui/route_forge_theme.dart';
import 'route_forge.dart';
import 'route_forge_session.dart';

class RouteForgeGame extends FlameGame with TapCallbacks {
  RouteForgeGame({required this.session});

  final RouteForgeSession session;
  double _pulseProgress = 0;
  int? _puzzleKey;

  @override
  Color backgroundColor() => ForgeColors.night;

  @override
  void update(double dt) {
    super.update(dt);
    session.tick();
    final puzzle = session.engine.puzzle;
    final key = Object.hash(
      puzzle.seed,
      puzzle.size,
      puzzle.source,
      puzzle.target,
    );
    if (_puzzleKey != key) {
      _puzzleKey = key;
      _pulseProgress = 0;
    }
    if (session.engine.isSolved) {
      _pulseProgress = math.min(1, _pulseProgress + dt * 0.58);
    } else {
      _pulseProgress = 0;
    }
  }

  @override
  void onTapDown(TapDownEvent event) {
    final layout = _ForgeBoardLayout.fromSize(
      size.x,
      size.y,
      session.engine.puzzle.size,
    );
    final cell = layout.cellAt(
      Offset(event.localPosition.x, event.localPosition.y),
    );
    if (cell != null) {
      session.placeSelected(cell);
    }
  }

  @override
  void render(Canvas canvas) {
    super.render(canvas);
    final engine = session.engine;
    final puzzle = engine.puzzle;
    final layout = _ForgeBoardLayout.fromSize(size.x, size.y, puzzle.size);

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        layout.board.inflate(layout.cellSize * 0.16),
        Radius.circular(layout.cellSize * 0.32),
      ),
      Paint()..color = ForgeColors.board,
    );

    final passagePaint = Paint()
      ..color = ForgeColors.passage
      ..strokeCap = StrokeCap.round
      ..strokeWidth = math.max(4, layout.cellSize * 0.18);
    for (final passage in puzzle.passages) {
      canvas.drawLine(
        layout.centerOf(passage.a),
        layout.centerOf(passage.b),
        passagePaint,
      );
    }

    final cellPaint = Paint()..color = ForgeColors.cell;
    final dormantPaint = Paint()..color = ForgeColors.board;
    for (var row = 0; row < puzzle.size; row += 1) {
      for (var column = 0; column < puzzle.size; column += 1) {
        final cell = ForgeCell(row, column);
        final rect = layout.cellRect(cell).deflate(layout.cellSize * 0.09);
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            rect,
            Radius.circular(layout.cellSize * 0.18),
          ),
          puzzle.degree(cell) == 0 ? dormantPaint : cellPaint,
        );
      }
    }

    final winningCells = engine.winningPath.toSet();
    for (final placement in engine.placements.values) {
      _drawPiece(
        canvas,
        layout,
        placement,
        active: winningCells.contains(placement.cell),
      );
    }

    _drawTerminal(canvas, layout, puzzle.source);
    _drawTerminal(canvas, layout, puzzle.target);

    if (engine.isBudgetExhausted) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          layout.board.inflate(2),
          Radius.circular(layout.cellSize * 0.28),
        ),
        Paint()
          ..color = ForgeColors.vermilion.withAlpha(205)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3,
      );
    }

    if (engine.isSolved) {
      _drawWinningPulse(canvas, layout, engine.winningPath);
    }
  }

  void _drawPiece(
    Canvas canvas,
    _ForgeBoardLayout layout,
    ForgePlacement placement, {
    required bool active,
  }) {
    final center = layout.centerOf(placement.cell);
    final outer = Paint()
      ..color = ForgeColors.ivory
      ..strokeCap = StrokeCap.round
      ..strokeWidth = math.max(7, layout.cellSize * 0.23);
    final inner = Paint()
      ..color = active ? ForgeColors.cyan : ForgeColors.board
      ..strokeCap = StrokeCap.round
      ..strokeWidth = math.max(2.5, layout.cellSize * 0.075);
    for (final port in placement.piece.ports) {
      final endpoint = Offset(
        center.dx + port.columnDelta * layout.cellSize * 0.43,
        center.dy + port.rowDelta * layout.cellSize * 0.43,
      );
      canvas
        ..drawLine(center, endpoint, outer)
        ..drawLine(center, endpoint, inner);
    }
    canvas.drawCircle(
      center,
      layout.cellSize * 0.10,
      Paint()..color = active ? ForgeColors.cyan : ForgeColors.ivory,
    );
  }

  void _drawTerminal(Canvas canvas, _ForgeBoardLayout layout, ForgeCell cell) {
    final center = layout.centerOf(cell);
    canvas
      ..drawCircle(
        center,
        layout.cellSize * 0.31,
        Paint()..color = ForgeColors.amber,
      )
      ..drawCircle(
        center,
        layout.cellSize * 0.20,
        Paint()..color = ForgeColors.night,
      )
      ..drawCircle(
        center,
        layout.cellSize * 0.075,
        Paint()..color = ForgeColors.amber,
      );
  }

  void _drawWinningPulse(
    Canvas canvas,
    _ForgeBoardLayout layout,
    List<ForgeCell> path,
  ) {
    if (path.length < 2) {
      return;
    }
    final glow = Paint()
      ..color = ForgeColors.cyan.withAlpha(95)
      ..strokeCap = StrokeCap.round
      ..strokeWidth = math.max(8, layout.cellSize * 0.24);
    final line = Paint()
      ..color = ForgeColors.cyan
      ..strokeCap = StrokeCap.round
      ..strokeWidth = math.max(2.5, layout.cellSize * 0.07);
    for (var index = 1; index < path.length; index += 1) {
      final first = layout.centerOf(path[index - 1]);
      final second = layout.centerOf(path[index]);
      canvas
        ..drawLine(first, second, glow)
        ..drawLine(first, second, line);
    }

    final scaled = _pulseProgress * (path.length - 1);
    final segment = math.min(path.length - 2, scaled.floor());
    final fraction = scaled - segment;
    final first = layout.centerOf(path[segment]);
    final second = layout.centerOf(path[segment + 1]);
    final point = Offset.lerp(first, second, fraction)!;
    canvas
      ..drawCircle(
        point,
        layout.cellSize * 0.20,
        Paint()..color = ForgeColors.cyan.withAlpha(70),
      )
      ..drawCircle(
        point,
        layout.cellSize * 0.095,
        Paint()..color = ForgeColors.ivory,
      );
  }
}

class _ForgeBoardLayout {
  const _ForgeBoardLayout({
    required this.board,
    required this.cellSize,
    required this.boardSize,
  });

  factory _ForgeBoardLayout.fromSize(
    double width,
    double height,
    int boardSize,
  ) {
    final shortest = math.max(1.0, math.min(width, height));
    final extent = math.max(1.0, shortest - math.min(28.0, shortest * 0.08));
    return _ForgeBoardLayout(
      board: Rect.fromLTWH(
        (width - extent) / 2,
        (height - extent) / 2,
        extent,
        extent,
      ),
      cellSize: extent / boardSize,
      boardSize: boardSize,
    );
  }

  final Rect board;
  final double cellSize;
  final int boardSize;

  Rect cellRect(ForgeCell cell) => Rect.fromLTWH(
    board.left + cell.column * cellSize,
    board.top + cell.row * cellSize,
    cellSize,
    cellSize,
  );

  Offset centerOf(ForgeCell cell) => cellRect(cell).center;

  ForgeCell? cellAt(Offset point) {
    if (!board.contains(point)) {
      return null;
    }
    final row = ((point.dy - board.top) / cellSize).floor();
    final column = ((point.dx - board.left) / cellSize).floor();
    if (row < 0 || row >= boardSize || column < 0 || column >= boardSize) {
      return null;
    }
    return ForgeCell(row, column);
  }
}
