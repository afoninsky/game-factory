import 'dart:math' as math;

import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:flutter/painting.dart';

import '../ui/loom_theme.dart';
import 'signal_loom.dart';
import 'signal_loom_session.dart';

class EndlessBlocksGame extends FlameGame with TapCallbacks, DragCallbacks {
  EndlessBlocksGame({required this.session});

  final SignalLoomSession session;
  Offset? _dragPoint;
  int? _draggedPieceIndex;

  @override
  Color backgroundColor() => LoomColors.night;

  void selectPiece(int index) => session.selectPiece(index);

  PlacementResult placeSelectedAt(int row, int column) =>
      session.placeSelected(row, column);

  @override
  void render(Canvas canvas) {
    super.render(canvas);
    final layout = _LoomGameLayout.fromSize(size.x, size.y);
    _drawBoard(canvas, layout);
    _drawHand(canvas, layout);
  }

  void _drawBoard(Canvas canvas, _LoomGameLayout layout) {
    final boardPaint = Paint()..color = LoomColors.deepTeal;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        layout.board,
        Radius.circular(layout.cellSize * 0.28),
      ),
      boardPaint,
    );

    final warpPaint = Paint()
      ..strokeWidth = 1
      ..color = LoomColors.grid.withAlpha(105);
    for (var line = 0; line <= loomBoardSize; line += 1) {
      final offset = line * layout.cellSize;
      canvas
        ..drawLine(
          Offset(layout.board.left + offset, layout.board.top + 3),
          Offset(layout.board.left + offset, layout.board.bottom - 3),
          warpPaint,
        )
        ..drawLine(
          Offset(layout.board.left + 3, layout.board.top + offset),
          Offset(layout.board.right - 3, layout.board.top + offset),
          warpPaint,
        );
    }

    final firstTarget = layout.centerOf(session.engine.contractTargets[0]);
    final secondTarget = layout.centerOf(session.engine.contractTargets[1]);
    final routePaint = Paint()
      ..color = LoomColors.cyan.withAlpha(130)
      ..strokeCap = StrokeCap.round
      ..strokeWidth = math.max(4, layout.cellSize * 0.13);
    final splitPaint = Paint()
      ..color = LoomColors.deepTeal
      ..strokeCap = StrokeCap.round
      ..strokeWidth = math.max(1.5, layout.cellSize * 0.045);
    canvas
      ..drawLine(firstTarget, secondTarget, routePaint)
      ..drawLine(firstTarget, secondTarget, splitPaint);

    final tilePaint = Paint()..color = LoomColors.ivory;
    for (var row = 0; row < loomBoardSize; row += 1) {
      for (var column = 0; column < loomBoardSize; column += 1) {
        if (!session.engine.isOccupied(row, column)) {
          continue;
        }
        final cell = layout
            .cellRect(row, column)
            .deflate(math.max(2, layout.cellSize * 0.08));
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            cell,
            Radius.circular(layout.cellSize * 0.16),
          ),
          tilePaint,
        );
        canvas.drawLine(
          Offset(cell.left + 3, cell.center.dy),
          Offset(cell.right - 3, cell.center.dy),
          Paint()
            ..color = LoomColors.night.withAlpha(32)
            ..strokeWidth = 1,
        );
      }
    }

    final targetPaint = Paint()
      ..color = LoomColors.amber
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(2.5, layout.cellSize * 0.08);
    for (var index = 0; index < 2; index += 1) {
      final center = layout.centerOf(session.engine.contractTargets[index]);
      canvas.drawCircle(center, layout.cellSize * 0.30, targetPaint);
      _drawText(
        canvas,
        '${index + 1}',
        center,
        color: LoomColors.amber,
        size: layout.cellSize * 0.27,
        weight: FontWeight.w700,
      );
    }

    final selected = session.selectedPieceIndex;
    final dragPoint = _dragPoint;
    if (selected == null || dragPoint == null) {
      return;
    }
    final piece = session.engine.hand[selected];
    if (piece == null) {
      return;
    }
    final candidate = layout.dragCandidate(dragPoint, piece);
    if (candidate == null) {
      return;
    }
    final valid = session.engine.canPlace(
      selected,
      candidate.row,
      candidate.column,
    );
    final previewPaint = Paint()
      ..color = (valid ? LoomColors.cyan : LoomColors.coral).withAlpha(150);
    for (final cell in piece.cells) {
      final rect = layout
          .cellRect(candidate.row + cell.row, candidate.column + cell.column)
          .deflate(math.max(2, layout.cellSize * 0.09));
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, Radius.circular(layout.cellSize * 0.14)),
        previewPaint,
      );
    }
  }

  void _drawHand(Canvas canvas, _LoomGameLayout layout) {
    for (var index = 0; index < layout.handCards.length; index += 1) {
      final card = layout.handCards[index];
      final selected = session.selectedPieceIndex == index;
      canvas.drawRRect(
        RRect.fromRectAndRadius(card, const Radius.circular(14)),
        Paint()
          ..color = selected
              ? LoomColors.cyan.withAlpha(28)
              : LoomColors.panel.withAlpha(180),
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(card, const Radius.circular(14)),
        Paint()
          ..color = selected ? LoomColors.cyan : LoomColors.grid
          ..style = PaintingStyle.stroke
          ..strokeWidth = selected ? 2.5 : 1,
      );
      final piece = session.engine.hand[index];
      if (piece == null) {
        _drawText(
          canvas,
          'WOVEN',
          card.center,
          color: LoomColors.grid,
          size: 10,
          weight: FontWeight.w700,
        );
        continue;
      }
      final miniCell = math.min(
        24.0,
        math.min(
          card.width / (piece.width + 1.5),
          card.height / (piece.height + 1.5),
        ),
      );
      final pieceWidth = piece.width * miniCell;
      final pieceHeight = piece.height * miniCell;
      final origin = Offset(
        card.center.dx - (pieceWidth / 2),
        card.center.dy - (pieceHeight / 2),
      );
      for (final cell in piece.cells) {
        final rect = Rect.fromLTWH(
          origin.dx + (cell.column * miniCell) + 1,
          origin.dy + (cell.row * miniCell) + 1,
          miniCell - 2,
          miniCell - 2,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(rect, Radius.circular(miniCell * 0.2)),
          Paint()..color = LoomColors.ivory,
        );
      }
    }
  }

  void _drawText(
    Canvas canvas,
    String text,
    Offset center, {
    required Color color,
    required double size,
    required FontWeight weight,
  }) {
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: color,
          fontSize: size,
          fontFamily: 'monospace',
          fontWeight: weight,
          letterSpacing: 0.5,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    painter.paint(
      canvas,
      Offset(center.dx - (painter.width / 2), center.dy - (painter.height / 2)),
    );
  }

  @override
  void onTapDown(TapDownEvent event) {
    if (!session.acceptsGameplayInput) {
      return;
    }
    final layout = _LoomGameLayout.fromSize(size.x, size.y);
    final point = Offset(event.canvasPosition.x, event.canvasPosition.y);
    final cardIndex = layout.cardAt(point);
    if (cardIndex != null && session.engine.hand[cardIndex] != null) {
      session.selectPiece(cardIndex);
      event.handled = true;
      return;
    }
    final cell = layout.boardCellAt(point);
    final selected = session.selectedPieceIndex;
    final piece = selected == null ? null : session.engine.hand[selected];
    if (cell != null && piece != null) {
      session.placeSelected(
        cell.row - ((piece.height - 1) ~/ 2),
        cell.column - ((piece.width - 1) ~/ 2),
      );
      event.handled = true;
    }
  }

  @override
  void onDragStart(DragStartEvent event) {
    super.onDragStart(event);
    if (!session.acceptsGameplayInput) {
      return;
    }
    final layout = _LoomGameLayout.fromSize(size.x, size.y);
    final point = Offset(event.canvasPosition.x, event.canvasPosition.y);
    final cardIndex = layout.cardAt(point);
    if (cardIndex == null || session.engine.hand[cardIndex] == null) {
      return;
    }
    _draggedPieceIndex = cardIndex;
    _dragPoint = point;
    session.selectPiece(cardIndex);
    event.handled = true;
  }

  @override
  void onDragUpdate(DragUpdateEvent event) {
    if (_draggedPieceIndex == null) {
      return;
    }
    _dragPoint = Offset(event.canvasEndPosition.x, event.canvasEndPosition.y);
  }

  @override
  void onDragEnd(DragEndEvent event) {
    final selected = _draggedPieceIndex;
    final point = _dragPoint;
    if (selected != null && point != null) {
      final layout = _LoomGameLayout.fromSize(size.x, size.y);
      final piece = session.engine.hand[selected];
      final candidate = piece == null
          ? null
          : layout.dragCandidate(point, piece);
      if (candidate != null) {
        session.placePiece(selected, candidate.row, candidate.column);
      }
    }
    _draggedPieceIndex = null;
    _dragPoint = null;
    super.onDragEnd(event);
  }

  @override
  void onDragCancel(DragCancelEvent event) {
    _draggedPieceIndex = null;
    _dragPoint = null;
    super.onDragCancel(event);
  }
}

class _LoomGameLayout {
  const _LoomGameLayout({
    required this.board,
    required this.cellSize,
    required this.handCards,
  });

  factory _LoomGameLayout.fromSize(double width, double height) {
    final margin = math.max(10.0, math.min(22.0, width * 0.045));
    final boardSize = math.min(
      width - (margin * 2),
      math.max(90.0, height - 132),
    );
    final board = Rect.fromLTWH(
      (width - boardSize) / 2,
      margin,
      boardSize,
      boardSize,
    );
    final trayTop = board.bottom + math.max(10, margin * 0.7);
    final trayHeight = math.max(54.0, height - trayTop - margin);
    const gap = 10.0;
    final cardWidth = (width - (margin * 2) - (gap * 2)) / 3;
    final cards = List<Rect>.generate(
      3,
      (index) => Rect.fromLTWH(
        margin + (index * (cardWidth + gap)),
        trayTop,
        cardWidth,
        trayHeight,
      ),
    );
    return _LoomGameLayout(
      board: board,
      cellSize: boardSize / loomBoardSize,
      handCards: cards,
    );
  }

  final Rect board;
  final double cellSize;
  final List<Rect> handCards;

  Rect cellRect(int row, int column) => Rect.fromLTWH(
    board.left + (column * cellSize),
    board.top + (row * cellSize),
    cellSize,
    cellSize,
  );

  Offset centerOf(LoomCell cell) => cellRect(cell.row, cell.column).center;

  int? cardAt(Offset point) {
    for (var index = 0; index < handCards.length; index += 1) {
      if (handCards[index].contains(point)) {
        return index;
      }
    }
    return null;
  }

  LoomCell? boardCellAt(Offset point) {
    if (!board.contains(point)) {
      return null;
    }
    return LoomCell(
      ((point.dy - board.top) / cellSize).floor(),
      ((point.dx - board.left) / cellSize).floor(),
    );
  }

  LoomCell? dragCandidate(Offset point, LoomPiece piece) {
    final hovered = boardCellAt(point);
    if (hovered == null) {
      return null;
    }
    return LoomCell(
      hovered.row - ((piece.height - 1) ~/ 2),
      hovered.column - ((piece.width - 1) ~/ 2),
    );
  }
}
