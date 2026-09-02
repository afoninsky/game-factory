import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flame/game.dart';
import 'package:flutter/material.dart';

import '../ui/kitchen_food.dart';
import '../ui/one_flip_ahead_theme.dart';
import 'one_flip_ahead_puzzles.dart';
import 'one_flip_ahead_rules.dart';
import 'one_flip_ahead_session.dart';

final class OneFlipAheadGame extends FlameGame {
  OneFlipAheadGame({required this.session});

  final OneFlipAheadSession session;
  final OneFlipAheadRules _rules = const OneFlipAheadRules();
  final Map<String, ui.Image> _foodSheets = <String, ui.Image>{};
  BeatSnapshot? _planningSnapshot;
  int? _planningBeat;
  double _phase = 0;

  @override
  Color backgroundColor() => KitchenColors.tile;

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    for (final path
        in KitchenDish.values.map((dish) => dish.assetPath).toSet()) {
      _foodSheets[path] = await images.load(path.split('/').last);
    }
  }

  void showPlanningBeat(int? beat) {
    _planningBeat = beat;
    if (beat == null) {
      _planningSnapshot = null;
      return;
    }
    final preview = _rules.run(session.level.puzzle, session.commands);
    final bounded = beat.clamp(1, preview.snapshots.length);
    _planningSnapshot = preview.snapshotAt(bounded);
  }

  @override
  void update(double dt) {
    super.update(dt);
    _phase = (_phase + dt * 1.45) % 1;
  }

  @override
  void render(Canvas canvas) {
    super.render(canvas);
    if (size.x <= 1 || size.y <= 1) return;

    final level = session.level;
    final layout = _KitchenLayout(size.x, size.y, level.nodePositions);
    final snapshot = session.visibleSnapshot ?? _planningSnapshot;
    final menu = KitchenMenu.forLevel(level);
    final states =
        snapshot?.switchStates ??
        <String, SwitchState>{
          for (final node in level.puzzle.switches) node.id: node.initialState,
        };
    final movement = <String>{
      for (final move in snapshot?.moves ?? const <PulseMove>[])
        '${move.from}>${move.to}',
    };

    _drawKitchenBackground(canvas);
    for (final node in level.puzzle.nodes.values) {
      for (final target in _outgoing(node)) {
        final selected =
            node is SwitchNode &&
            ((states[node.id] == SwitchState.left && target == node.left) ||
                (states[node.id] == SwitchState.right && target == node.right));
        _drawConveyor(
          canvas,
          layout.point(node.id),
          layout.point(target),
          selected: selected,
          moving: movement.contains('${node.id}>$target'),
        );
      }
    }

    final failedNode = snapshot?.failure?.nodeId;
    for (final node in level.puzzle.nodes.values) {
      _drawStation(
        canvas,
        layout,
        level,
        menu,
        node,
        states[node.id],
        failed: node.id == failedNode,
        flipped: snapshot?.flippedSwitchIds.contains(node.id) ?? false,
      );
    }
    _drawMeals(canvas, layout, level, menu, snapshot);
  }

  void _drawKitchenBackground(Canvas canvas) {
    final bounds = Rect.fromLTWH(0, 0, size.x, size.y);
    canvas.drawRect(bounds, Paint()..color = KitchenColors.tile);
    final grout = Paint()
      ..color = Colors.white.withAlpha(74)
      ..strokeWidth = 1.5;
    const tileSize = 36.0;
    for (var x = 0.0; x < size.x; x += tileSize) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.y), grout);
    }
    for (var y = 0.0; y < size.y; y += tileSize) {
      canvas.drawLine(Offset(0, y), Offset(size.x, y), grout);
    }
    canvas.drawRect(
      Rect.fromLTWH(0, 0, size.x, 22),
      Paint()..color = KitchenColors.tomato,
    );
    for (var x = 0.0; x < size.x; x += 44) {
      canvas.drawRect(
        Rect.fromLTWH(x, 0, 22, 22),
        Paint()..color = KitchenColors.paper,
      );
    }
  }

  void _drawConveyor(
    Canvas canvas,
    Offset from,
    Offset to, {
    required bool selected,
    required bool moving,
  }) {
    final direction = to - from;
    if (direction.distance < 1) return;
    final unit = direction / direction.distance;
    final perpendicular = Offset(-unit.dy, unit.dx);
    canvas
      ..drawLine(
        from,
        to,
        Paint()
          ..color = KitchenColors.woodDark.withAlpha(185)
          ..strokeWidth = 29
          ..strokeCap = StrokeCap.round,
      )
      ..drawLine(
        from,
        to,
        Paint()
          ..color = selected
              ? KitchenColors.mustard.withAlpha(225)
              : KitchenColors.belt
          ..strokeWidth = 22
          ..strokeCap = StrokeCap.round,
      );
    final roller = Paint()
      ..color = selected
          ? KitchenColors.tomato.withAlpha(110)
          : KitchenColors.beltDark.withAlpha(90)
      ..strokeWidth = moving ? 3.2 : 2.2;
    for (
      var distance = 16.0;
      distance < direction.distance - 10;
      distance += 18
    ) {
      final center = from + unit * distance;
      canvas.drawLine(
        center - perpendicular * 8,
        center + perpendicular * 8,
        roller,
      );
    }
    final arrow = from + direction * .58;
    final arrowPath = Path()
      ..moveTo(arrow.dx + unit.dx * 7, arrow.dy + unit.dy * 7)
      ..lineTo(
        arrow.dx - unit.dx * 5 + perpendicular.dx * 5,
        arrow.dy - unit.dy * 5 + perpendicular.dy * 5,
      )
      ..lineTo(
        arrow.dx - unit.dx * 5 - perpendicular.dx * 5,
        arrow.dy - unit.dy * 5 - perpendicular.dy * 5,
      )
      ..close();
    canvas.drawPath(
      arrowPath,
      Paint()
        ..color = selected ? KitchenColors.tomatoDark : KitchenColors.beltDark,
    );
  }

  void _drawStation(
    Canvas canvas,
    _KitchenLayout layout,
    OneFlipAheadLevel level,
    KitchenMenu menu,
    PulseNode node,
    SwitchState? state, {
    required bool failed,
    required bool flipped,
  }) {
    final center = layout.point(node.id);
    switch (node) {
      case SourceNode():
        final rect = Rect.fromCenter(center: center, width: 43, height: 49);
        canvas
          ..drawRRect(
            RRect.fromRectAndRadius(rect, const Radius.circular(12)),
            Paint()..color = KitchenColors.woodDark,
          )
          ..drawRRect(
            RRect.fromRectAndRadius(rect.deflate(5), const Radius.circular(8)),
            Paint()..color = KitchenColors.paper,
          );
        _text(canvas, 'PASS', center, color: KitchenColors.ink, size: 8);
      case TrackNode():
        canvas.drawCircle(center, 6, Paint()..color = KitchenColors.beltDark);
      case MergeNode():
        canvas
          ..drawCircle(center, 23, Paint()..color = KitchenColors.woodDark)
          ..drawCircle(center, 18, Paint()..color = KitchenColors.mint);
        _text(canvas, 'JOIN', center, color: Colors.white, size: 8);
      case SwitchNode(:final left, :final right):
        final targetId = state == SwitchState.left ? left : right;
        final target = layout.point(targetId);
        final angle = math.atan2(target.dy - center.dy, target.dx - center.dx);
        final pulse = _planningBeat == null
            ? 0.0
            : math.sin(_phase * math.pi * 2) * 2.5;
        if (_planningBeat != null) {
          canvas.drawCircle(
            center,
            34 + pulse,
            Paint()..color = KitchenColors.mustard.withAlpha(82),
          );
        }
        canvas.drawCircle(
          center.translate(0, 5),
          29,
          Paint()..color = KitchenColors.woodDark,
        );
        canvas.drawCircle(
          center,
          flipped ? 31 : 29,
          Paint()..color = KitchenColors.paper,
        );
        for (var index = 0; index < 12; index += 1) {
          canvas.drawArc(
            Rect.fromCircle(center: center, radius: 25),
            index * math.pi / 6,
            math.pi / 12,
            true,
            Paint()
              ..color = index.isEven
                  ? KitchenColors.tomato
                  : KitchenColors.mustard,
          );
        }
        canvas.drawCircle(center, 14, Paint()..color = KitchenColors.paper);
        final arrowEnd = center + Offset(math.cos(angle), math.sin(angle)) * 22;
        canvas.drawLine(
          center,
          arrowEnd,
          Paint()
            ..color = KitchenColors.tomatoDark
            ..strokeWidth = 4
            ..strokeCap = StrokeCap.round,
        );
        _text(
          canvas,
          'TURN ${level.nodeLabels[node.id] ?? node.id}',
          center.translate(0, 40),
          color: failed ? KitchenColors.tomatoDark : KitchenColors.ink,
          size: 9,
        );
      case ExitNode():
        final targets = level.puzzle.pulses
            .where((pulse) => pulse.targetExitId == node.id)
            .map((pulse) => menu.dishFor(pulse.id))
            .toList(growable: false);
        _drawDiningTable(canvas, center, level, node.id, targets, failed);
    }
  }

  void _drawDiningTable(
    Canvas canvas,
    Offset center,
    OneFlipAheadLevel level,
    String nodeId,
    List<KitchenDish> targets,
    bool failed,
  ) {
    final chairPaint = Paint()..color = KitchenColors.wood;
    canvas
      ..drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: center.translate(-33, 0),
            width: 20,
            height: 32,
          ),
          const Radius.circular(7),
        ),
        chairPaint,
      )
      ..drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: center.translate(33, 0),
            width: 20,
            height: 32,
          ),
          const Radius.circular(7),
        ),
        chairPaint,
      )
      ..drawOval(
        Rect.fromCenter(center: center.translate(0, 5), width: 65, height: 55),
        Paint()..color = KitchenColors.woodDark.withAlpha(125),
      )
      ..drawOval(
        Rect.fromCenter(center: center, width: 65, height: 55),
        Paint()..color = failed ? KitchenColors.tomato : KitchenColors.paper,
      )
      ..drawOval(
        Rect.fromCenter(center: center, width: 54, height: 44),
        Paint()
          ..color = failed ? Colors.white : KitchenColors.mint.withAlpha(85)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 5,
      );
    for (var index = 0; index < targets.length; index += 1) {
      _drawDish(
        canvas,
        targets[index],
        center.translate((index - (targets.length - 1) / 2) * 24, 0),
        30,
        opacity: .42,
      );
    }
    _text(
      canvas,
      _tableLabel(level, nodeId),
      center.translate(0, -39),
      color: KitchenColors.ink,
      size: 8,
    );
  }

  void _drawMeals(
    Canvas canvas,
    _KitchenLayout layout,
    OneFlipAheadLevel level,
    KitchenMenu menu,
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
      final ids = entry.value..sort();
      for (var index = 0; index < ids.length; index += 1) {
        final id = ids[index];
        final center = layout
            .point(entry.key)
            .translate((index - (ids.length - 1) / 2) * 34, -36);
        final bounce = math.sin((_phase + index * .17) * math.pi * 2) * 2;
        _drawDish(canvas, menu.dishFor(id), center.translate(0, bounce), 50);
        _text(
          canvas,
          menu.dishFor(id).label.toUpperCase(),
          center.translate(0, 31),
          color: KitchenColors.paper,
          size: 7,
          background: KitchenColors.ink.withAlpha(215),
        );
      }
    }
  }

  void _drawDish(
    Canvas canvas,
    KitchenDish dish,
    Offset center,
    double extent, {
    double opacity = 1,
  }) {
    final sheet = _foodSheets[dish.assetPath];
    if (sheet == null) return;
    final destination = Rect.fromCenter(
      center: center,
      width: extent,
      height: extent,
    );
    canvas.drawImageRect(
      sheet,
      dish.sourceRect(sheet),
      destination,
      Paint()
        ..isAntiAlias = true
        ..filterQuality = FilterQuality.medium
        ..color = Colors.white.withValues(alpha: opacity),
    );
  }

  void _text(
    Canvas canvas,
    String value,
    Offset center, {
    required Color color,
    required double size,
    Color? background,
  }) {
    final painter = TextPainter(
      text: TextSpan(
        text: value,
        style: TextStyle(
          color: color,
          fontSize: size,
          fontWeight: FontWeight.w900,
        ),
      ),
      textDirection: TextDirection.ltr,
      textAlign: TextAlign.center,
    )..layout(maxWidth: 112);
    final position = center.translate(-painter.width / 2, -painter.height / 2);
    if (background != null) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(
            position.dx - 4,
            position.dy - 2,
            painter.width + 8,
            painter.height + 4,
          ),
          const Radius.circular(6),
        ),
        Paint()..color = background,
      );
    }
    painter.paint(canvas, position);
  }
}

final class _KitchenLayout {
  _KitchenLayout(double width, double height, Map<String, NodePoint> points)
    : _points = <String, Offset>{
        for (final entry in points.entries)
          entry.key: Offset(
            28 + entry.value.x * (width - 56),
            34 + entry.value.y * (height - 68),
          ),
      };

  final Map<String, Offset> _points;

  Offset point(String id) => _points[id]!;
}

String _tableLabel(OneFlipAheadLevel level, String nodeId) {
  final exits = level.puzzle.nodes.values.whereType<ExitNode>().toList();
  return 'TABLE ${exits.indexWhere((exit) => exit.id == nodeId) + 1}';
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
