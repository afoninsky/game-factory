import 'dart:math' as math;

import 'package:flame/game.dart';
import 'package:flutter/material.dart';

import '../ui/one_flip_ahead_theme.dart';
import 'one_flip_ahead_puzzles.dart';
import 'one_flip_ahead_rules.dart';
import 'one_flip_ahead_session.dart';

final class OneFlipAheadGame extends FlameGame {
  OneFlipAheadGame({required this.session});

  final OneFlipAheadSession session;
  double _phase = 0;

  @override
  Color backgroundColor() => PulseColors.deep;

  @override
  void update(double dt) {
    super.update(dt);
    _phase = (_phase + dt * 1.7) % 1;
  }

  @override
  void render(Canvas canvas) {
    super.render(canvas);
    if (size.x <= 1 || size.y <= 1) {
      return;
    }
    final level = session.level;
    final layout = _BoardLayout(size.x, size.y, level.nodePositions);
    final snapshot = session.visibleSnapshot;
    final states =
        snapshot?.switchStates ??
        <String, SwitchState>{
          for (final node in level.puzzle.switches) node.id: node.initialState,
        };
    final movement = <String>{
      for (final move in snapshot?.moves ?? const <PulseMove>[])
        '${move.from}>${move.to}',
    };

    final boardRect = Rect.fromLTWH(8, 8, size.x - 16, size.y - 16);
    canvas.drawRRect(
      RRect.fromRectAndRadius(boardRect, const Radius.circular(22)),
      Paint()..color = PulseColors.deep,
    );
    _drawGrid(canvas, boardRect);

    for (final node in level.puzzle.nodes.values) {
      for (final target in _outgoing(node)) {
        final selected =
            node is SwitchNode &&
            ((states[node.id] == SwitchState.left && target == node.left) ||
                (states[node.id] == SwitchState.right && target == node.right));
        _drawEdge(
          canvas,
          layout.point(node.id),
          layout.point(target),
          selected: selected,
          traversed: movement.contains('${node.id}>$target'),
        );
      }
    }

    final failedNode = snapshot?.failure?.nodeId;
    for (final node in level.puzzle.nodes.values) {
      _drawNode(
        canvas,
        layout,
        level,
        node,
        states[node.id],
        failed: node.id == failedNode,
      );
    }
    _drawPulses(canvas, layout, level, snapshot);
  }

  void _drawGrid(Canvas canvas, Rect board) {
    final paint = Paint()
      ..color = PulseColors.rail.withAlpha(28)
      ..strokeWidth = 1;
    const gap = 24.0;
    for (var x = board.left + gap; x < board.right; x += gap) {
      canvas.drawLine(Offset(x, board.top), Offset(x, board.bottom), paint);
    }
    for (var y = board.top + gap; y < board.bottom; y += gap) {
      canvas.drawLine(Offset(board.left, y), Offset(board.right, y), paint);
    }
  }

  void _drawEdge(
    Canvas canvas,
    Offset from,
    Offset to, {
    required bool selected,
    required bool traversed,
  }) {
    final color = traversed
        ? PulseColors.amber
        : selected
        ? PulseColors.electric
        : PulseColors.rail;
    final paint = Paint()
      ..color = color
      ..strokeWidth = traversed ? 5 : (selected ? 3.5 : 2.4)
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(from, to, paint);
    final direction = to - from;
    if (direction.distance < 1) {
      return;
    }
    final unit = direction / direction.distance;
    final midpoint = Offset.lerp(from, to, .56)!;
    final perpendicular = Offset(-unit.dy, unit.dx);
    final path = Path()
      ..moveTo(midpoint.dx + unit.dx * 7, midpoint.dy + unit.dy * 7)
      ..lineTo(
        midpoint.dx - unit.dx * 5 + perpendicular.dx * 4,
        midpoint.dy - unit.dy * 5 + perpendicular.dy * 4,
      )
      ..lineTo(
        midpoint.dx - unit.dx * 5 - perpendicular.dx * 4,
        midpoint.dy - unit.dy * 5 - perpendicular.dy * 4,
      )
      ..close();
    canvas.drawPath(path, Paint()..color = color);
  }

  void _drawNode(
    Canvas canvas,
    _BoardLayout layout,
    OneFlipAheadLevel level,
    PulseNode node,
    SwitchState? state, {
    required bool failed,
  }) {
    final center = layout.point(node.id);
    final outline = failed ? PulseColors.coral : PulseColors.paper;
    switch (node) {
      case SourceNode():
        canvas
          ..drawCircle(center, 16, Paint()..color = PulseColors.panel)
          ..drawCircle(
            center,
            16,
            Paint()
              ..color = outline
              ..style = PaintingStyle.stroke
              ..strokeWidth = 2.5,
          )
          ..drawCircle(center, 5, Paint()..color = PulseColors.amber);
      case TrackNode():
        canvas.drawCircle(center, 7, Paint()..color = PulseColors.mist);
      case MergeNode():
        final path = Path();
        for (var index = 0; index < 6; index += 1) {
          final angle = math.pi / 3 * index;
          final point = Offset(
            center.dx + math.cos(angle) * 17,
            center.dy + math.sin(angle) * 17,
          );
          index == 0
              ? path.moveTo(point.dx, point.dy)
              : path.lineTo(point.dx, point.dy);
        }
        path.close();
        canvas
          ..drawPath(path, Paint()..color = PulseColors.panel)
          ..drawPath(
            path,
            Paint()
              ..color = outline
              ..style = PaintingStyle.stroke
              ..strokeWidth = 2.5,
          );
      case SwitchNode():
        final path = Path()
          ..moveTo(center.dx, center.dy - 25)
          ..lineTo(center.dx + 25, center.dy)
          ..lineTo(center.dx, center.dy + 25)
          ..lineTo(center.dx - 25, center.dy)
          ..close();
        canvas
          ..drawPath(path, Paint()..color = PulseColors.panel)
          ..drawPath(
            path,
            Paint()
              ..color = failed ? PulseColors.coral : PulseColors.electric
              ..style = PaintingStyle.stroke
              ..strokeWidth = 3,
          );
        _text(
          canvas,
          '${level.nodeLabels[node.id]} ${state == SwitchState.left ? '◀' : '▶'}',
          center,
          color: PulseColors.paper,
          size: 13,
          weight: FontWeight.w800,
        );
      case ExitNode():
        final rect = Rect.fromCenter(center: center, width: 78, height: 38);
        canvas
          ..drawRRect(
            RRect.fromRectAndRadius(rect, const Radius.circular(10)),
            Paint()..color = PulseColors.panel,
          )
          ..drawRRect(
            RRect.fromRectAndRadius(rect, const Radius.circular(10)),
            Paint()
              ..color = failed ? PulseColors.coral : PulseColors.violet
              ..style = PaintingStyle.stroke
              ..strokeWidth = 2.5,
          );
        _text(
          canvas,
          level.nodeLabels[node.id] ?? node.id,
          center,
          color: PulseColors.paper,
          size: 10,
          weight: FontWeight.w700,
        );
    }
    if (node is SourceNode || node is MergeNode) {
      final label = level.nodeLabels[node.id] ?? '';
      if (label.isNotEmpty) {
        _text(
          canvas,
          label,
          center.translate(0, 28),
          color: PulseColors.mist,
          size: 9,
          weight: FontWeight.w700,
        );
      }
    }
  }

  void _drawPulses(
    Canvas canvas,
    _BoardLayout layout,
    OneFlipAheadLevel level,
    BeatSnapshot? snapshot,
  ) {
    final positions =
        snapshot?.pulsePositions ??
        <String, String>{
          for (final pulse in level.puzzle.pulses) pulse.id: pulse.sourceId,
        };
    final grouped = <String, List<String>>{};
    for (final entry in positions.entries) {
      grouped.putIfAbsent(entry.value, () => <String>[]).add(entry.key);
    }
    for (final entry in grouped.entries) {
      final pulseIds = entry.value..sort();
      for (var index = 0; index < pulseIds.length; index += 1) {
        final pulseId = pulseIds[index];
        final center = layout
            .point(entry.key)
            .translate((index - (pulseIds.length - 1) / 2) * 28, -34);
        final glow = 16 + math.sin((_phase + index * .21) * math.pi * 2) * 2;
        canvas
          ..drawCircle(
            center,
            glow,
            Paint()..color = PulseColors.amber.withAlpha(45),
          )
          ..drawCircle(center, 12, Paint()..color = PulseColors.amber);
        _text(
          canvas,
          level.pulseLabels[pulseId] ?? pulseId,
          center,
          color: PulseColors.ink,
          size: 10,
          weight: FontWeight.w900,
        );
      }
    }
  }

  void _text(
    Canvas canvas,
    String value,
    Offset center, {
    required Color color,
    required double size,
    required FontWeight weight,
  }) {
    final painter = TextPainter(
      text: TextSpan(
        text: value,
        style: TextStyle(
          color: color,
          fontSize: size,
          fontWeight: weight,
          fontFamily: 'monospace',
        ),
      ),
      textDirection: TextDirection.ltr,
      textAlign: TextAlign.center,
    )..layout(maxWidth: 100);
    painter.paint(
      canvas,
      center.translate(-painter.width / 2, -painter.height / 2),
    );
  }
}

final class _BoardLayout {
  _BoardLayout(double width, double height, Map<String, NodePoint> points)
    : _points = <String, Offset>{
        for (final entry in points.entries)
          entry.key: Offset(
            18 + entry.value.x * (width - 36),
            18 + entry.value.y * (height - 36),
          ),
      };

  final Map<String, Offset> _points;

  Offset point(String id) => _points[id]!;
}

Iterable<String> _outgoing(PulseNode node) sync* {
  switch (node) {
    case SourceNode(:final next) ||
        TrackNode(:final next) ||
        MergeNode(:final next):
      yield next;
    case SwitchNode(:final left, :final right):
      yield left;
      yield right;
    case ExitNode():
      return;
  }
}
