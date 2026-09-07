import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flame/game.dart';
import 'package:flutter/material.dart';

import '../ui/kitchen_food.dart';
import '../ui/one_flip_ahead_theme.dart';
import 'one_flip_ahead_puzzles.dart';
import 'one_flip_ahead_rules.dart';
import 'one_flip_ahead_session.dart';

const double _verticalInset = 80;

Offset oneFlipAheadTrashMouth(Size size) {
  final scale = math.min(size.width / 353, size.height / 620).clamp(.76, 1.12);
  return Offset(31 * scale, size.height - 74 * scale);
}

/// The visual kitchen. Rules and timing remain owned by [OneFlipAheadSession].
final class OneFlipAheadGame extends FlameGame {
  OneFlipAheadGame({required this.session, KitchenMenuSequence? menus})
    : menus = menus ?? KitchenMenuSequence(seed: session.menuSeed);

  final OneFlipAheadSession session;
  final KitchenMenuSequence menus;
  double safeTopInset = 0;
  final Map<String, ui.Image> _foodSheets = <String, ui.Image>{};
  final Map<String, _TurnAnimation> _turnAnimations =
      <String, _TurnAnimation>{};

  double _phase = 0;
  double _movementElapsed = 0;
  double _movementDuration = .76;
  double _returnElapsed = 0;
  double _returnDuration = .52;
  double _serviceProgress = 0;
  bool _movementActive = false;
  bool _movementReversed = false;
  bool _returnActive = false;
  bool _visualsPaused = false;

  double get movementProgress {
    if (!_movementActive) return 1;
    return (_movementElapsed / _movementDuration).clamp(0, 1);
  }

  bool get movementActive => _movementActive;

  bool get returnActive => _returnActive;

  void setServiceProgress(double progress) {
    _serviceProgress = progress.clamp(0, 1);
  }

  Offset queuedDishPosition(
    PulseDefinition pulse,
    Size viewport, {
    required int laneIndex,
    required int laneCount,
  }) => oneFlipAheadQueuedDishPosition(
    session,
    pulse,
    viewport,
    serviceProgress: _movementActive || _returnActive ? 0 : _serviceProgress,
    topInset: safeTopInset,
    laneIndex: laneIndex,
    laneCount: laneCount,
  );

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

  void beginMovement({required Duration duration, bool reversed = false}) {
    _movementDuration = math.max(duration.inMicroseconds / 1000000, .001);
    _movementElapsed = 0;
    _movementActive = true;
    _movementReversed = reversed;
    _visualsPaused = false;
  }

  void completeMovement() {
    _movementElapsed = _movementDuration;
    _movementActive = false;
  }

  void beginFailureReturn({required Duration duration}) {
    _returnDuration = math.max(duration.inMicroseconds / 1000000, .001);
    _returnElapsed = 0;
    _returnActive = true;
    _movementActive = false;
    _visualsPaused = false;
  }

  void completeFailureReturn() {
    _returnElapsed = _returnDuration;
    _returnActive = false;
  }

  void pauseVisuals() => _visualsPaused = true;

  void resumeVisuals() => _visualsPaused = false;

  void resetVisuals() {
    _movementActive = false;
    _movementReversed = false;
    _movementElapsed = 0;
    _returnActive = false;
    _returnElapsed = 0;
    _serviceProgress = 0;
    _turnAnimations.clear();
    _visualsPaused = false;
  }

  void animateTurntable(String switchId, SwitchState from, SwitchState to) {
    if (from == to) return;
    _turnAnimations[switchId] = _TurnAnimation(from: from, to: to);
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (_visualsPaused) return;
    _phase = (_phase + dt * 1.35) % 1;
    if (_movementActive) {
      _movementElapsed = math.min(_movementDuration, _movementElapsed + dt);
    }
    if (_returnActive) {
      _returnElapsed = math.min(_returnDuration, _returnElapsed + dt);
    }
    for (final animation in _turnAnimations.values) {
      animation.elapsed = math.min(animation.duration, animation.elapsed + dt);
    }
    _turnAnimations.removeWhere((_, animation) => animation.isComplete);
  }

  @override
  void render(Canvas canvas) {
    super.render(canvas);
    if (size.x <= 1 || size.y <= 1) return;

    final level = session.level;
    final layout = _KitchenLayout(
      size.x,
      size.y,
      level.nodePositions,
      safeTopInset,
    );
    final snapshot = session.visibleSnapshot;
    final menu = menus.forKitchen(
      level,
      kitchenSerial: session.kitchenSerial,
      runSeed: session.menuSeed,
    );
    final states = session.displayedSwitchStates;
    final movingEdges = <String>{
      for (final move in snapshot?.moves ?? const <PulseMove>[])
        '${move.from}>${move.to}',
    };

    _drawKitchenBackground(canvas);
    _drawOrderQueue(canvas);
    _drawTrashBin(canvas);
    _drawInfeedConveyors(canvas, layout, level);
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
          moving: _movementActive && movingEdges.contains('${node.id}>$target'),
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
        snapshot: snapshot,
        failed: node.id == failedNode,
      );
    }
    _drawQueuedMeals(canvas, menu);
    _drawMeals(canvas, layout, level, menu, snapshot);
    if (snapshot?.failure?.kind == PulseFailureKind.deadline) {
      _drawDeadlineFailure(canvas);
    }
    if (session.result?.succeeded ?? false) {
      _drawCelebration(canvas);
    }
  }

  double get _scale => math.min(size.x / 353, size.y / 620).clamp(.76, 1.12);

  void _drawKitchenBackground(Canvas canvas) {
    final bounds = Rect.fromLTWH(0, 0, size.x, size.y);
    canvas.drawRect(bounds, Paint()..color = KitchenColors.tile);
    final grout = Paint()
      ..color = Colors.white.withAlpha(72)
      ..strokeWidth = 1.4;
    final tileSize = 38 * _scale;
    for (var x = 0.0; x < size.x; x += tileSize) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.y), grout);
    }
    for (var y = 0.0; y < size.y; y += tileSize) {
      canvas.drawLine(Offset(0, y), Offset(size.x, y), grout);
    }
  }

  void _drawOrderQueue(Canvas canvas) {
    final queueWidth = oneFlipAheadQueueWidth(Size(size.x, size.y));
    final left = 7 * _scale;
    final top = 92 * _scale;
    final bottom = size.y - 94 * _scale;
    final belt = RRect.fromRectAndRadius(
      Rect.fromLTRB(left, top, queueWidth - 7 * _scale, bottom),
      Radius.circular(18 * _scale),
    );
    canvas
      ..drawRRect(
        belt,
        Paint()
          ..color = KitchenColors.woodDark
          ..style = PaintingStyle.stroke
          ..strokeWidth = 7 * _scale,
      )
      ..drawRRect(belt, Paint()..color = KitchenColors.belt);

    final roller = Paint()
      ..color = KitchenColors.beltDark.withAlpha(125)
      ..strokeWidth = 2.4 * _scale
      ..strokeCap = StrokeCap.round;
    final phaseOffset = _phase * 28 * _scale;
    for (var y = top + phaseOffset; y < bottom; y += 28 * _scale) {
      final centerX = (left + queueWidth - 7 * _scale) / 2;
      canvas
        ..drawLine(
          Offset(centerX - 11 * _scale, y - 5 * _scale),
          Offset(centerX, y + 5 * _scale),
          roller,
        )
        ..drawLine(
          Offset(centerX, y + 5 * _scale),
          Offset(centerX + 11 * _scale, y - 5 * _scale),
          roller,
        );
    }
  }

  void _drawInfeedConveyors(
    Canvas canvas,
    _KitchenLayout layout,
    OneFlipAheadLevel level,
  ) {
    final queueEdge = oneFlipAheadQueueWidth(Size(size.x, size.y)) - 7 * _scale;
    for (final source in level.puzzle.nodes.values.whereType<SourceNode>()) {
      final feeder = layout.point(source.id);
      _drawConveyor(
        canvas,
        Offset(queueEdge, feeder.dy),
        feeder,
        selected: false,
        moving: oneFlipAheadQueuedPulses(session)
            .any((pulse) => pulse.sourceId == source.id),
      );
    }
  }

  void _drawQueuedMeals(Canvas canvas, KitchenMenu menu) {
    final queued = oneFlipAheadQueuedPulses(session);
    final grouped = <int, List<PulseDefinition>>{};
    for (final pulse in queued) {
      grouped
          .putIfAbsent(pulse.launchBeat, () => <PulseDefinition>[])
          .add(pulse);
    }
    for (final pulse in queued) {
      final lane = grouped[pulse.launchBeat]!;
      final center = queuedDishPosition(
        pulse,
        Size(size.x, size.y),
        laneIndex: lane.indexOf(pulse),
        laneCount: lane.length,
      );
      final extent = (lane.length > 1 ? 34 : 42) * _scale;
      canvas.drawCircle(
        center.translate(0, 3 * _scale),
        extent * .52,
        Paint()..color = KitchenColors.woodDark.withAlpha(95),
      );
      _drawDish(canvas, menu.dishFor(pulse.id), center, extent);
    }
  }

  Offset get _trashMouth => oneFlipAheadTrashMouth(Size(size.x, size.y));

  void _drawTrashBin(Canvas canvas) {
    final mouth = _trashMouth;
    final body = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: mouth.translate(0, 28 * _scale),
        width: 48 * _scale,
        height: 54 * _scale,
      ),
      Radius.circular(7 * _scale),
    );
    if (_returnActive) {
      canvas.drawCircle(
        mouth,
        36 * _scale,
        Paint()..color = KitchenColors.tomato.withAlpha(50),
      );
    }
    canvas
      ..drawRRect(body, Paint()..color = KitchenColors.beltDark)
      ..drawRRect(
        body.deflate(5 * _scale),
        Paint()..color = const Color(0xFF7D918E),
      )
      ..drawOval(
        Rect.fromCenter(center: mouth, width: 54 * _scale, height: 18 * _scale),
        Paint()..color = KitchenColors.ink,
      );
    final rib = Paint()
      ..color = Colors.white.withAlpha(90)
      ..strokeWidth = 2 * _scale;
    for (final dx in <double>[-11, 0, 11]) {
      canvas.drawLine(
        mouth.translate(dx * _scale, 11 * _scale),
        mouth.translate(dx * _scale, 44 * _scale),
        rib,
      );
    }
    final lidY = _returnActive ? -13.0 : -5.0;
    canvas
      ..drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: mouth.translate(0, lidY * _scale),
            width: 58 * _scale,
            height: 9 * _scale,
          ),
          Radius.circular(4 * _scale),
        ),
        Paint()..color = const Color(0xFFAFC0BC),
      )
      ..drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: mouth.translate(0, (lidY - 6) * _scale),
            width: 19 * _scale,
            height: 7 * _scale,
          ),
          Radius.circular(3 * _scale),
        ),
        Paint()..color = KitchenColors.beltDark,
      );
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
    final width = 24 * _scale;
    canvas
      ..drawLine(
        from,
        to,
        Paint()
          ..color = KitchenColors.woodDark.withAlpha(190)
          ..strokeWidth = width + 7
          ..strokeCap = StrokeCap.round,
      )
      ..drawLine(
        from,
        to,
        Paint()
          ..color = selected
              ? KitchenColors.mustard.withAlpha(235)
              : KitchenColors.belt
          ..strokeWidth = width
          ..strokeCap = StrokeCap.round,
      );

    final roller = Paint()
      ..color = selected
          ? KitchenColors.tomatoDark.withAlpha(105)
          : KitchenColors.beltDark.withAlpha(92)
      ..strokeWidth = moving ? 3.2 : 2.2;
    final offset = moving ? _phase * 18 : 0.0;
    for (
      var distance = 12.0 + offset;
      distance < direction.distance - 8;
      distance += 18
    ) {
      final center = from + unit * distance;
      canvas.drawLine(
        center - perpendicular * width * .34,
        center + perpendicular * width * .34,
        roller,
      );
    }
  }

  void _drawStation(
    Canvas canvas,
    _KitchenLayout layout,
    OneFlipAheadLevel level,
    KitchenMenu menu,
    PulseNode node,
    SwitchState? state, {
    required BeatSnapshot? snapshot,
    required bool failed,
  }) {
    final center = layout.point(node.id);
    switch (node) {
      case SourceNode():
        _drawPrepPass(canvas, center);
      case TrackNode():
        canvas.drawCircle(
          center,
          6 * _scale,
          Paint()..color = KitchenColors.beltDark,
        );
      case MergeNode():
        canvas
          ..drawCircle(
            center.translate(0, 4 * _scale),
            22 * _scale,
            Paint()..color = KitchenColors.woodDark,
          )
          ..drawCircle(
            center,
            19 * _scale,
            Paint()..color = KitchenColors.mint,
          );
        final utensil = Paint()
          ..color = Colors.white
          ..strokeWidth = 3 * _scale
          ..strokeCap = StrokeCap.round;
        canvas
          ..drawLine(
            center.translate(-6 * _scale, -8 * _scale),
            center.translate(6 * _scale, 8 * _scale),
            utensil,
          )
          ..drawLine(
            center.translate(6 * _scale, -8 * _scale),
            center.translate(-6 * _scale, 8 * _scale),
            utensil,
          );
      case SwitchNode(:final left, :final right):
        final targetState = state ?? node.initialState;
        final targetId = targetState == SwitchState.left ? left : right;
        var angle = _angleTo(center, layout.point(targetId));
        final animation = _turnAnimations[node.id];
        if (animation != null) {
          final fromId = animation.from == SwitchState.left ? left : right;
          final toId = animation.to == SwitchState.left ? left : right;
          final fromAngle = _angleTo(center, layout.point(fromId));
          final toAngle = _shortestAngle(
            fromAngle,
            _angleTo(center, layout.point(toId)),
          );
          final curve = Curves.easeOutBack.transform(animation.progress);
          angle = ui.lerpDouble(fromAngle, toAngle, curve)!;
        }
        final isDecision = session.decisionSwitchIds.contains(node.id);
        if (isDecision) {
          final pulse = Curves.easeIn.transform(_serviceProgress);
          canvas.drawCircle(
            center,
            (38 + pulse * 9) * _scale,
            Paint()
              ..color = Color.lerp(
                KitchenColors.mint,
                KitchenColors.tomato,
                pulse,
              )!.withAlpha(82),
          );
        }
        canvas
          ..drawCircle(
            center.translate(0, 5 * _scale),
            30 * _scale,
            Paint()..color = KitchenColors.woodDark,
          )
          ..drawCircle(
            center,
            30 * _scale,
            Paint()
              ..color = failed ? KitchenColors.tomato : KitchenColors.paper,
          );
        for (var index = 0; index < 12; index += 1) {
          canvas.drawArc(
            Rect.fromCircle(center: center, radius: 26 * _scale),
            index * math.pi / 6,
            math.pi / 12,
            true,
            Paint()
              ..color = index.isEven
                  ? KitchenColors.tomato
                  : KitchenColors.mustard,
          );
        }
        canvas.drawCircle(
          center,
          14 * _scale,
          Paint()..color = KitchenColors.paper,
        );
        final arrowEnd =
            center + Offset(math.cos(angle), math.sin(angle)) * 22 * _scale;
        canvas.drawLine(
          center,
          arrowEnd,
          Paint()
            ..color = KitchenColors.tomatoDark
            ..strokeWidth = 4 * _scale
            ..strokeCap = StrokeCap.round,
        );
        canvas.drawCircle(
          arrowEnd,
          4.2 * _scale,
          Paint()..color = KitchenColors.tomatoDark,
        );
        if (failed) _drawCross(canvas, center, 23 * _scale);
      case ExitNode():
        final targetPulses = level.puzzle.pulses
            .where((pulse) => pulse.targetExitId == node.id)
            .toList(growable: false);
        _drawDiningTable(
          canvas,
          center,
          targetPulses,
          menu,
          snapshot,
          active: session.highlightedTargetExitIds.contains(node.id),
          failed: failed,
        );
    }
  }

  void _drawPrepPass(Canvas canvas, Offset center) {
    final base = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: center.translate(0, 8 * _scale),
        width: 52 * _scale,
        height: 34 * _scale,
      ),
      Radius.circular(7 * _scale),
    );
    final canopy = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: center.translate(0, -18 * _scale),
        width: 48 * _scale,
        height: 13 * _scale,
      ),
      Radius.circular(5 * _scale),
    );
    canvas
      ..drawRRect(base, Paint()..color = KitchenColors.woodDark)
      ..drawRRect(
        base.deflate(4 * _scale),
        Paint()..color = const Color(0xFFBAC8C5),
      )
      ..drawRRect(canopy, Paint()..color = KitchenColors.beltDark)
      ..drawRRect(
        canopy.deflate(3 * _scale),
        Paint()..color = const Color(0xFFDCE5E1),
      )
      ..drawRect(
        Rect.fromCenter(
          center: center.translate(0, -4 * _scale),
          width: 38 * _scale,
          height: 7 * _scale,
        ),
        Paint()..color = KitchenColors.mustard,
      );
    for (final dx in <double>[-16, 16]) {
      canvas.drawLine(
        center.translate(dx * _scale, -13 * _scale),
        center.translate(dx * _scale, 3 * _scale),
        Paint()
          ..color = KitchenColors.woodDark
          ..strokeWidth = 3 * _scale,
      );
    }
    canvas.drawCircle(
      center.translate(17 * _scale, 12 * _scale),
      3.5 * _scale,
      Paint()..color = KitchenColors.mintDark,
    );
  }

  void _drawDiningTable(
    Canvas canvas,
    Offset center,
    List<PulseDefinition> targetPulses,
    KitchenMenu menu,
    BeatSnapshot? snapshot, {
    required bool active,
    required bool failed,
  }) {
    final tableHeight = math.max(76.0, targetPulses.length * 48.0 + 16);
    final tabletop = Rect.fromCenter(
      center: center,
      width: 86 * _scale,
      height: tableHeight * _scale,
    );
    if (active) {
      final pulse = (math.sin(_phase * math.pi * 2) + 1) / 2;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          tabletop.inflate((7 + pulse * 3) * _scale),
          Radius.circular(32 * _scale),
        ),
        Paint()..color = KitchenColors.mustard.withAlpha(150),
      );
    }
    for (final dx in <double>[-45, 45]) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: center.translate(dx * _scale, 0),
            width: 16 * _scale,
            height: 36 * _scale,
          ),
          Radius.circular(6 * _scale),
        ),
        Paint()..color = KitchenColors.wood,
      );
    }
    final radius = Radius.circular(28 * _scale);
    canvas
      ..drawRRect(
        RRect.fromRectAndRadius(tabletop.shift(Offset(0, 5 * _scale)), radius),
        Paint()..color = KitchenColors.woodDark,
      )
      ..drawRRect(
        RRect.fromRectAndRadius(tabletop, radius),
        Paint()..color = KitchenColors.paper,
      )
      ..drawRRect(
        RRect.fromRectAndRadius(tabletop.deflate(3 * _scale), radius),
        Paint()
          ..color = failed ? KitchenColors.tomatoDark : KitchenColors.mintDark
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3 * _scale,
      );

    for (var index = 0; index < targetPulses.length; index += 1) {
      final pulse = targetPulses[index];
      final delivered = snapshot?.deliveredPulseIds.contains(pulse.id) ?? false;
      final arriving =
          _movementActive &&
          (snapshot?.moves.any(
                (move) =>
                    move.pulseId == pulse.id && move.to == pulse.targetExitId,
              ) ??
              false);
      final dishCenter = center.translate(
        0,
        (index - (targetPulses.length - 1) / 2) * 48 * _scale,
      );
      _drawDish(
        canvas,
        menu.dishFor(pulse.id),
        dishCenter,
        (targetPulses.length == 1 ? 58 : 48) * _scale,
      );
      // Keep the order recognizable before arrival. Completion gets its own
      // marker instead of making pending orders almost invisible.
      if (delivered && (!arriving || movementProgress > .92)) {
        final badge = dishCenter.translate(24 * _scale, 15 * _scale);
        canvas.drawCircle(
          badge,
          10 * _scale,
          Paint()..color = KitchenColors.mintDark,
        );
        canvas.drawPath(
          Path()
            ..moveTo(badge.dx - 5 * _scale, badge.dy)
            ..lineTo(badge.dx - 1 * _scale, badge.dy + 4 * _scale)
            ..lineTo(badge.dx + 5 * _scale, badge.dy - 4 * _scale),
          Paint()
            ..color = Colors.white
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.5 * _scale
            ..strokeCap = StrokeCap.round
            ..strokeJoin = StrokeJoin.round,
        );
      }
    }
    if (failed) _drawCross(canvas, center, 24 * _scale);
  }

  void _drawMeals(
    Canvas canvas,
    _KitchenLayout layout,
    OneFlipAheadLevel level,
    KitchenMenu menu,
    BeatSnapshot? snapshot,
  ) {
    if (_returnActive && snapshot != null) {
      final failureIds = snapshot.failure?.pulseIds.toSet() ?? const <String>{};
      final progress = Curves.easeInBack.transform(
        (_returnElapsed / _returnDuration).clamp(0, 1),
      );
      for (final entry in snapshot.pulsePositions.entries) {
        final start = layout.point(entry.value).translate(0, -31 * _scale);
        final failed = failureIds.contains(entry.key);
        final center = failed
            ? Offset.lerp(start, _trashMouth, progress)!
            : start;
        _drawDish(
          canvas,
          menu.dishFor(entry.key),
          center,
          51 * _scale * (failed ? 1 - progress * .45 : 1),
          opacity: failed ? 1 - progress * .45 : 1,
        );
      }
      return;
    }

    if (_movementActive && snapshot != null) {
      final raw = Curves.easeInOutCubic.transform(movementProgress);
      final progress = _movementReversed ? 1 - raw : raw;
      for (final move in snapshot.moves) {
        final from = layout.point(move.from);
        final to = layout.point(move.to);
        final center = Offset.lerp(from, to, progress)!.translate(
          0,
          -31 * _scale - math.sin(progress * math.pi) * 8 * _scale,
        );
        _drawDish(canvas, menu.dishFor(move.pulseId), center, 51 * _scale);
      }
      return;
    }

    final positions = snapshot?.pulsePositions ?? const <String, String>{};
    final grouped = <String, List<String>>{};
    for (final entry in positions.entries) {
      grouped.putIfAbsent(entry.value, () => <String>[]).add(entry.key);
    }
    for (final entry in grouped.entries) {
      final ids = entry.value..sort();
      for (var index = 0; index < ids.length; index += 1) {
        final center = layout
            .point(entry.key)
            .translate(
              (index - (ids.length - 1) / 2) * 32 * _scale,
              -31 * _scale,
            );
        final bounce = math.sin((_phase + index * .17) * math.pi * 2) * 2;
        _drawDish(
          canvas,
          menu.dishFor(ids[index]),
          center.translate(0, bounce),
          51 * _scale,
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
    canvas.drawImageRect(
      sheet,
      dish.sourceRect(sheet),
      Rect.fromCenter(center: center, width: extent, height: extent),
      Paint()
        ..isAntiAlias = true
        ..filterQuality = FilterQuality.medium
        ..color = Colors.white.withValues(alpha: opacity),
    );
  }

  void _drawDeadlineFailure(Canvas canvas) {
    final pulse = (math.sin(_phase * math.pi * 2) + 1) / 2;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(6, 6, size.x - 12, size.y - 12),
        const Radius.circular(18),
      ),
      Paint()
        ..color = KitchenColors.tomato.withAlpha((35 + pulse * 30).round())
        ..style = PaintingStyle.stroke
        ..strokeWidth = 7,
    );
  }

  void _drawCelebration(Canvas canvas) {
    final paint = Paint();
    final colors = <Color>[
      KitchenColors.tomato,
      KitchenColors.mustard,
      KitchenColors.mintDark,
      Colors.white,
    ];
    for (var index = 0; index < 18; index += 1) {
      final x = (index * 67.0 + _phase * 48) % size.x;
      final y = (index * 103.0 + _phase * size.y * .45) % size.y;
      paint.color = colors[index % colors.length].withAlpha(190);
      canvas.drawCircle(Offset(x, y), 2.5 + index % 3, paint);
    }
  }

  void _drawCross(Canvas canvas, Offset center, double radius) {
    final paint = Paint()
      ..color = Colors.white
      ..strokeWidth = 6 * _scale
      ..strokeCap = StrokeCap.round;
    canvas
      ..drawLine(
        center.translate(-radius, -radius),
        center.translate(radius, radius),
        paint,
      )
      ..drawLine(
        center.translate(radius, -radius),
        center.translate(-radius, radius),
        paint,
      );
  }
}

final class _TurnAnimation {
  _TurnAnimation({required this.from, required this.to});

  final SwitchState from;
  final SwitchState to;
  final double duration = .28;
  double elapsed = 0;

  double get progress => (elapsed / duration).clamp(0, 1);
  bool get isComplete => elapsed >= duration;
}

final class _KitchenLayout {
  _KitchenLayout(
    double width,
    double height,
    Map<String, NodePoint> points,
    double topInset,
  ) : _points = <String, Offset>{
        for (final entry in points.entries)
          entry.key: oneFlipAheadNodeOffset(
            entry.value,
            Size(width, height),
            topInset: topInset,
          ),
      };

  final Map<String, Offset> _points;

  Offset point(String id) => _points[id]!;
}

double oneFlipAheadQueueWidth(Size size) =>
    (size.width * .21).clamp(58.0, 82.0);

Offset oneFlipAheadNodeOffset(
  NodePoint point,
  Size size, {
  double topInset = 0,
}) {
  final left = oneFlipAheadQueueWidth(size) + 14;
  const right = 46.0;
  return Offset(
    left + point.x * (size.width - left - right),
    _verticalInset +
        topInset +
        point.y * (size.height - _verticalInset * 2 - topInset),
  );
}

List<String> oneFlipAheadQueuedPulseIds(OneFlipAheadSession session) {
  return List<String>.unmodifiable(
    oneFlipAheadQueuedPulses(session).map((pulse) => pulse.id),
  );
}

List<PulseDefinition> oneFlipAheadQueuedPulses(OneFlipAheadSession session) {
  final active = session.activePulseIds;
  final delivered = session.deliveredPulseIds;
  final queued =
      session.level.puzzle.pulses
          .where(
            (pulse) =>
                !active.contains(pulse.id) && !delivered.contains(pulse.id),
          )
          .toList()
        ..sort((a, b) {
          final launchOrder = b.launchBeat.compareTo(a.launchBeat);
          return launchOrder != 0 ? launchOrder : a.id.compareTo(b.id);
        });
  return List<PulseDefinition>.unmodifiable(queued);
}

Offset oneFlipAheadQueuedDishPosition(
  OneFlipAheadSession session,
  PulseDefinition pulse,
  Size size, {
  required double serviceProgress,
  required double topInset,
  required int laneIndex,
  required int laneCount,
}) {
  final scale = math.min(size.width / 353, size.height / 620).clamp(.76, 1.12);
  final beltLeft = 7 * scale;
  final beltRight = oneFlipAheadQueueWidth(size) - 7 * scale;
  final beltCenter = (beltLeft + beltRight) / 2;
  final laneOffset = laneCount <= 1
      ? 0.0
      : (laneIndex - (laneCount - 1) / 2) * 18 * scale;
  final start = Offset(beltCenter + laneOffset, 92 * scale + 24 * scale);
  final source = oneFlipAheadNodeOffset(
    session.level.nodePositions[pulse.sourceId]!,
    size,
    topInset: topInset,
  ).translate(0, -31 * scale);
  final lifetimeProgress =
      ((session.visibleBeat + serviceProgress.clamp(0, 1)) / pulse.launchBeat)
          .clamp(0, 1)
          .toDouble();
  const beltShare = .82;
  if (lifetimeProgress <= beltShare) {
    return Offset(
      start.dx,
      ui.lerpDouble(start.dy, source.dy, lifetimeProgress / beltShare)!,
    );
  }
  return Offset.lerp(
    Offset(start.dx, source.dy),
    source,
    (lifetimeProgress - beltShare) / (1 - beltShare),
  )!;
}

double _angleTo(Offset from, Offset to) =>
    math.atan2(to.dy - from.dy, to.dx - from.dx);

double _shortestAngle(double from, double to) {
  var adjusted = to;
  while (adjusted - from > math.pi) {
    adjusted -= math.pi * 2;
  }
  while (adjusted - from < -math.pi) {
    adjusted += math.pi * 2;
  }
  return adjusted;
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
