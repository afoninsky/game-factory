import 'dart:math' as math;
import 'dart:ui';

import 'package:flame/game.dart';
import 'package:flutter/material.dart'
    show Alignment, Colors, LinearGradient, RadialGradient;

import '../ui/shardsway_theme.dart';
import 'shardsway_rules.dart';

final class ShardswayGame extends FlameGame {
  ShardswayGame({
    required this.session,
    required this.onEvent,
    this.reducedMotion = false,
  });

  final ShardswaySession session;
  final void Function(ShardswayEvent event) onEvent;
  bool reducedMotion;

  double _phase = 0;
  double _bankGlow = 0;
  double _impactGlow = 0;

  @override
  Color backgroundColor() => ShardswayColors.ink;

  @override
  void update(double dt) {
    super.update(dt);
    session.advance(dt);
    _phase = (_phase + dt * (reducedMotion ? .08 : .22)) % 1;
    _bankGlow = math.max(0, _bankGlow - dt * 1.7);
    _impactGlow = math.max(0, _impactGlow - dt * 1.15);
    for (final event in session.drainEvents()) {
      switch (event.type) {
        case ShardswayEventType.shardsBanked:
          _bankGlow = 1;
        case ShardswayEventType.coreHit:
          _impactGlow = 1;
        case ShardswayEventType.shardCaught || ShardswayEventType.recoveryReady:
          break;
      }
      onEvent(event);
    }
  }

  @override
  void render(Canvas canvas) {
    super.render(canvas);
    if (size.x < 2 || size.y < 2) return;
    final bounds = Rect.fromLTWH(0, 0, size.x, size.y);
    final center = Offset(size.x / 2, size.y * .51);
    final fieldRadius = math.min(size.x * .46, size.y * .43);
    _drawBackground(canvas, bounds, center, fieldRadius);
    _drawFieldGuides(canvas, center, fieldRadius);
    for (final shard in session.shards) {
      _drawShard(canvas, center, fieldRadius, shard);
    }
    if (session.haloActive) {
      _drawHalo(canvas, center, fieldRadius);
    }
    _drawRecovery(canvas, center, fieldRadius);
    _drawCore(canvas, center, fieldRadius);
  }

  void _drawBackground(
    Canvas canvas,
    Rect bounds,
    Offset center,
    double fieldRadius,
  ) {
    canvas.drawRect(
      bounds,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[
            Color(0xFF070A15),
            ShardswayColors.deepBlue,
            Color(0xFF120D26),
          ],
        ).createShader(bounds),
    );
    canvas.drawCircle(
      center,
      fieldRadius * 1.06,
      Paint()
        ..shader = RadialGradient(
          colors: <Color>[
            ShardswayColors.violet.withAlpha(24),
            Colors.transparent,
          ],
        ).createShader(Rect.fromCircle(center: center, radius: fieldRadius)),
    );
    final starPaint = Paint()..color = ShardswayColors.lavender.withAlpha(68);
    for (var index = 0; index < 34; index += 1) {
      final x = (math.sin(index * 91.7 + 1.4) * .5 + .5) * size.x;
      final y = (math.sin(index * 47.3 + 3.2) * .5 + .5) * size.y;
      final pulse = .55 + .45 * math.sin((_phase + index * .17) * math.pi * 2);
      canvas.drawCircle(
        Offset(x, y),
        (index % 3 == 0 ? 1.25 : .75) * pulse,
        starPaint,
      );
    }
  }

  void _drawFieldGuides(Canvas canvas, Offset center, double fieldRadius) {
    final guide = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = ShardswayColors.lavender.withAlpha(24);
    for (final radius in <double>[.28, .52, .76, 1]) {
      canvas.drawCircle(center, fieldRadius * radius, guide);
    }
    for (var index = 0; index < 8; index += 1) {
      final angle = math.pi * 2 * index / 8 + .12;
      canvas.drawLine(
        center + _polar(fieldRadius * .16, angle),
        center + _polar(fieldRadius, angle),
        guide,
      );
    }
  }

  void _drawShard(
    Canvas canvas,
    Offset center,
    double fieldRadius,
    ShardswayShard shard,
  ) {
    final point = center + _polar(fieldRadius * shard.radius, shard.angle);
    final scale = (fieldRadius / 170).clamp(.78, 1.34);
    final danger = shard.radius < .34;
    final tailLength = 18 * scale;
    final tailStart = point + _polar(tailLength, shard.angle);
    canvas.drawLine(
      tailStart,
      point,
      Paint()
        ..shader = LinearGradient(
          colors: <Color>[
            Colors.transparent,
            (danger ? ShardswayColors.danger : ShardswayColors.violet)
                .withAlpha(180),
          ],
        ).createShader(Rect.fromPoints(tailStart, point))
        ..strokeWidth = 3 * scale
        ..strokeCap = StrokeCap.round,
    );
    if (!reducedMotion) {
      canvas.drawCircle(
        point,
        12 * scale,
        Paint()
          ..color = (danger ? ShardswayColors.danger : ShardswayColors.violet)
              .withAlpha(danger ? 52 : 30),
      );
    }
    _drawDiamond(
      canvas,
      point,
      8.5 * scale,
      danger ? ShardswayColors.danger : ShardswayColors.violet,
      rotation: shard.angle,
    );
  }

  void _drawHalo(Canvas canvas, Offset center, double fieldRadius) {
    final radius = fieldRadius * session.haloRadius;
    final atCapacity = session.capturedCount == session.config.capacity;
    final color = atCapacity ? ShardswayColors.coral : ShardswayColors.mint;
    if (!reducedMotion) {
      canvas.drawCircle(
        center,
        radius,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 12
          ..color = color.withAlpha(26),
      );
    }
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = atCapacity ? 4.8 : 3.2
        ..color = color,
    );
    for (var index = 0; index < session.config.capacity; index += 1) {
      final angle =
          -math.pi / 2 + index * math.pi * 2 / session.config.capacity;
      final point = center + _polar(radius, angle);
      if (index < session.capturedCount) {
        _drawDiamond(canvas, point, 8, ShardswayColors.ivory, rotation: angle);
      } else {
        canvas.drawCircle(
          point,
          5,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2
            ..color = color.withAlpha(180),
        );
      }
    }
    if (atCapacity) {
      final warning = Paint()
        ..color = ShardswayColors.coral.withAlpha(190)
        ..strokeWidth = 2.2
        ..strokeCap = StrokeCap.round;
      for (var index = 0; index < 12; index += 2) {
        final angle = index * math.pi / 6 + _phase * .1;
        canvas.drawLine(
          center + _polar(radius + 9, angle),
          center + _polar(radius + 15, angle),
          warning,
        );
      }
    }
  }

  void _drawRecovery(Canvas canvas, Offset center, double fieldRadius) {
    if (session.recoveryRemaining <= 0) return;
    final radius = fieldRadius * session.config.coreRadius + 15;
    final track = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round
      ..color = ShardswayColors.quiet.withAlpha(50);
    canvas.drawCircle(center, radius, track);
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      math.pi * 2 * session.recoveryProgress,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round
        ..color = ShardswayColors.mint,
    );
  }

  void _drawCore(Canvas canvas, Offset center, double fieldRadius) {
    final radius = fieldRadius * session.config.coreRadius;
    final danger = session.nearestShardRadius < .34;
    final glowColor = _impactGlow > 0 || danger
        ? ShardswayColors.danger
        : _bankGlow > 0
        ? ShardswayColors.mint
        : ShardswayColors.ivory;
    final glow = 18 + 28 * math.max(_bankGlow, _impactGlow);
    canvas.drawCircle(
      center,
      radius + glow,
      Paint()
        ..shader = RadialGradient(
          colors: <Color>[glowColor.withAlpha(100), Colors.transparent],
        ).createShader(Rect.fromCircle(center: center, radius: radius + glow)),
    );
    canvas.drawCircle(
      center,
      radius + 4,
      Paint()
        ..color = glowColor.withAlpha(65)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );
    canvas.drawCircle(center, radius, Paint()..color = ShardswayColors.ivory);
    canvas.drawCircle(
      center.translate(-radius * .28, -radius * .3),
      radius * .28,
      Paint()..color = Colors.white.withAlpha(150),
    );
    if (session.phase == ShardswayPhase.gameOver) {
      final crack = Paint()
        ..color = ShardswayColors.ink
        ..strokeWidth = 2.3
        ..strokeCap = StrokeCap.round;
      canvas
        ..drawLine(
          center.translate(-7, -radius),
          center.translate(1, -3),
          crack,
        )
        ..drawLine(center.translate(1, -3), center.translate(-5, 5), crack)
        ..drawLine(center.translate(1, -3), center.translate(8, 4), crack)
        ..drawLine(center.translate(8, 4), center.translate(4, radius), crack);
    }
  }

  void _drawDiamond(
    Canvas canvas,
    Offset center,
    double radius,
    Color color, {
    required double rotation,
  }) {
    final path = Path();
    for (var index = 0; index < 4; index += 1) {
      final angle = rotation + index * math.pi / 2;
      final point =
          center + _polar(index.isEven ? radius * 1.35 : radius, angle);
      if (index == 0) {
        path.moveTo(point.dx, point.dy);
      } else {
        path.lineTo(point.dx, point.dy);
      }
    }
    path.close();
    canvas.drawPath(path, Paint()..color = color);
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = Colors.white.withAlpha(115),
    );
  }

  Offset _polar(double radius, double angle) =>
      Offset(math.cos(angle) * radius, math.sin(angle) * radius);
}
