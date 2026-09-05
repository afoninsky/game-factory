import 'dart:math' as math;

import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:flutter/material.dart' hide Intent;

import '../session.dart';
import 'laboratory.dart';

const ink = Color(0xFF11231D),
    parchment = Color(0xFFF0E6CD),
    gold = Color(0xFFD9B67A);
Color magicColor(Magic m) => switch (m) {
  Magic.heat => const Color(0xFFFFA276),
  Magic.cold => const Color(0xFF9FD9E9),
  Magic.force => const Color(0xFFC3B3ED),
};

class BoardLayout {
  BoardLayout(LabState state, double width, double height) {
    minX = state.tiles.keys.map((c) => c.x).reduce(math.min) - 1;
    minY = state.tiles.keys.map((c) => c.y).reduce(math.min) - 1;
    columns = state.tiles.keys.map((c) => c.x).reduce(math.max) - minX + 2;
    rows = state.tiles.keys.map((c) => c.y).reduce(math.max) - minY + 2;
    side = math.min((width - 12) / columns, (height - 12) / rows);
    origin = Offset((width - columns * side) / 2, (height - rows * side) / 2);
  }
  late final int minX, minY, columns, rows;
  late final double side;
  late final Offset origin;
  Rect rect(Cell c) => Rect.fromLTWH(
    origin.dx + (c.x - minX) * side,
    origin.dy + (c.y - minY) * side,
    side,
    side,
  );
  Cell cellAt(Offset p) => Cell(
    ((p.dx - origin.dx) / side).floor() + minX,
    ((p.dy - origin.dy) / side).floor() + minY,
  );
}

class LabGame extends FlameGame with TapCallbacks {
  LabGame(this.session, this.select);
  final LabSession session;
  final void Function(Cell) select;
  Intent? preview;
  Cell? inspected;
  bool reducedMotion = false;
  double _ambient = 0, _progress = 1;
  String _key = '';
  LabState? _previous;
  Intent? _action;
  @override
  Color backgroundColor() => const Color(0xFF192D24);
  @override
  void update(double dt) {
    super.update(dt);
    if (!reducedMotion) _ambient += dt;
    final state = session.state;
    final key = state == null ? '' : '${state.runId}:${state.step}';
    if (_key != key) {
      _key = key;
      _previous = session.previous;
      _action = session.performed;
      _progress = _previous == null || reducedMotion ? 1 : 0;
    }
    _progress = math.min(1, _progress + dt / 0.24);
  }

  @override
  void onTapDown(TapDownEvent event) {
    final state = session.state;
    if (state == null || session.busy) return;
    select(
      BoardLayout(
        state,
        size.x,
        size.y,
      ).cellAt(Offset(event.localPosition.x, event.localPosition.y)),
    );
  }

  @override
  void render(Canvas canvas) {
    super.render(canvas);
    final state = session.state;
    if (state == null || size.x <= 12 || size.y <= 12) return;
    final layout = BoardLayout(state, size.x, size.y);
    final s = layout.side;
    for (var y = layout.minY; y < layout.minY + layout.rows; y++) {
      for (var x = layout.minX; x < layout.minX + layout.columns; x++) {
        final c = Cell(x, y), r = layout.rect(Cell(x, y));
        _terrain(canvas, r, state.at(c), x, y);
      }
    }
    final entrance = layout.rect(state.entrance).deflate(s * .17);
    canvas.drawOval(entrance, Paint()..color = gold.withAlpha(60));
    canvas.drawOval(
      entrance.deflate(s * .06),
      Paint()
        ..color = gold
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );
    _text(canvas, '↟', entrance.center.translate(0, -s * .18), s * .3, gold);
    if (state.sampleCell != null && state.sample == SampleStatus.ground) {
      _sample(canvas, layout.rect(state.sampleCell!).center, s);
    }
    for (final actor in state.creatures) {
      if (actor.intent.kind == ActionKind.move) {
        final from = layout.rect(actor.cell).center;
        final dest = layout
            .rect(actor.cell.toward(actor.intent.direction!))
            .center;
        canvas.drawLine(
          from,
          dest,
          Paint()
            ..color = parchment.withAlpha(140)
            ..strokeWidth = 2,
        );
        _text(canvas, '◇', dest.translate(0, -s * .12), s * .25, parchment);
      }
      if (actor.intent.kind == ActionKind.strike &&
          actor.intent.target != null) {
        final r = layout.rect(actor.intent.target!).deflate(s * .08);
        canvas.drawRRect(
          RRect.fromRectAndRadius(r, Radius.circular(s * .15)),
          Paint()..color = const Color(0xFFFF9D83).withAlpha(36),
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(r, Radius.circular(s * .15)),
          Paint()
            ..color = const Color(0xFFFFB199)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2,
        );
        _text(
          canvas,
          '!',
          r.topCenter.translate(0, s * .06),
          s * .21,
          const Color(0xFFFFBEA2),
        );
      }
    }
    final p = preview;
    if (p != null && p.direction != null) {
      final cells = p.kind == ActionKind.cast
          ? footprint(state, p.spell!, p.direction!)
          : [state.hero.cell.toward(p.direction!)];
      final color = p.spell == null ? gold : magicColor(p.spell!.magic);
      for (final c in cells) {
        final r = layout.rect(c).deflate(2);
        canvas.drawRRect(
          RRect.fromRectAndRadius(r, const Radius.circular(8)),
          Paint()..color = color.withAlpha(45),
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(r, const Radius.circular(8)),
          Paint()
            ..color = color
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.5,
        );
      }
      if (p.spell?.magic == Magic.force) {
        for (final a in state.creatures.where((a) => cells.contains(a.cell))) {
          final dest = a.cell.toward(p.direction!);
          final ok = walkable(state.at(dest)) && state.occupant(dest) == null;
          canvas.drawLine(
            layout.rect(a.cell).center,
            layout.rect(dest).center,
            Paint()
              ..color = ok ? color : const Color(0xFFFFAC98)
              ..strokeWidth = 3
              ..strokeCap = StrokeCap.round,
          );
          _text(
            canvas,
            ok ? '◇' : '×',
            layout.rect(dest).center.translate(0, -s * .15),
            s * .3,
            color,
          );
        }
      }
    }
    if (inspected != null) {
      canvas.drawOval(
        layout.rect(inspected!).deflate(s * .09),
        Paint()
          ..color = parchment
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5,
      );
    }
    final drawActors = state.actors.values.toList()
      ..sort((a, b) => a.cell.y.compareTo(b.cell.y));
    for (final actor in drawActors) {
      var center = layout.rect(actor.cell).center;
      final old = _previous?.actors[actor.id];
      if (old != null && _progress < 1) {
        center = Offset.lerp(
          layout.rect(old.cell).center,
          center,
          Curves.easeInOut.transform(_progress),
        )!;
      }
      if (actor.id == 'hero') {
        _wizard(canvas, center, s, actor.hp == 0);
        if (state.sample == SampleStatus.carried) {
          _sample(canvas, center.translate(s * .22, -s * .14), s * .5);
        }
      } else {
        _creature(canvas, center, s);
        _text(
          canvas,
          '${actor.hp}',
          center.translate(s * .25, -s * .38),
          s * .2,
          parchment,
        );
      }
    }
    _impacts(canvas, state, layout);
  }

  void _impacts(Canvas canvas, LabState state, BoardLayout layout) {
    final old = _previous, action = _action;
    if (old == null || action == null || _progress >= 1 || reducedMotion) {
      return;
    }
    final s = layout.side;
    final alpha = ((1 - _progress) * 220).round();
    void pulse(Cell cell, Color color) {
      canvas.drawCircle(
        layout.rect(cell).center,
        s * (.15 + .35 * _progress),
        Paint()
          ..color = color.withAlpha(alpha)
          ..style = PaintingStyle.stroke
          ..strokeWidth = s * .045,
      );
    }

    if (action.kind == ActionKind.cast) {
      final color = magicColor(action.spell!.magic);
      for (final cell in footprint(old, action.spell!, action.direction!)) {
        canvas.drawLine(
          layout.rect(old.hero.cell).center,
          layout.rect(cell).center,
          Paint()
            ..color = color.withAlpha(alpha)
            ..strokeWidth = s * .04
            ..strokeCap = StrokeCap.round,
        );
        pulse(cell, color);
      }
    }
    for (final actor in old.creatures) {
      final current = state.actors[actor.id];
      final pushed =
          action.spell?.magic == Magic.force &&
          footprint(
            old,
            action.spell!,
            action.direction!,
          ).contains(actor.cell) &&
          walkable(old.at(actor.cell.toward(action.direction!))) &&
          old.occupant(actor.cell.toward(action.direction!)) == null;
      if (actor.intent.kind == ActionKind.strike && !pushed) {
        pulse(actor.intent.target!, const Color(0xFFFFB199));
      }
      if (current == null) {
        canvas.saveLayer(
          layout.rect(actor.cell),
          Paint()..color = Colors.white.withAlpha(alpha),
        );
        _creature(canvas, layout.rect(actor.cell).center, s);
        canvas.restore();
      }
    }
    for (final actor in state.actors.values) {
      final previous = old.actors[actor.id];
      if (previous != null && previous.hp > actor.hp) {
        _text(
          canvas,
          '−${previous.hp - actor.hp}',
          layout
              .rect(actor.cell)
              .center
              .translate(0, -s * (.35 + .25 * _progress)),
          s * .25,
          const Color(0xFFFFC7AC).withAlpha(alpha),
        );
      }
    }
    for (final cell in state.tiles.keys) {
      if (old.at(cell) != state.at(cell)) pulse(cell, gold);
    }
  }

  void _terrain(Canvas c, Rect r, Terrain t, int x, int y) {
    final s = r.width;
    if (t == Terrain.wall) {
      c.drawRRect(
        RRect.fromRectAndRadius(r.deflate(s * .035), Radius.circular(s * .14)),
        Paint()..color = Color((x + y).isEven ? 0xFF283B2D : 0xFF2D4030),
      );
      c.drawLine(
        r.topLeft.translate(s * .16, s * .16),
        r.topRight.translate(-s * .17, s * .16),
        Paint()
          ..color = const Color(0xFF4B5840)
          ..strokeWidth = 1.2,
      );
      if ((x * 3 + y) % 4 == 0) {
        c.drawOval(
          Rect.fromCenter(
            center: r.center.translate(s * .12, -s * .08),
            width: s * .42,
            height: s * .14,
          ),
          Paint()..color = const Color(0xFF475E38),
        );
      }
      return;
    }
    c.drawRect(r, Paint()..color = const Color(0xFF8C8969));
    c.drawRRect(
      RRect.fromRectAndRadius(r.deflate(s * .025), Radius.circular(s * .1)),
      Paint()..color = Color((x + y).isEven ? 0xFF969174 : 0xFF908B6E),
    );
    if (t == Terrain.water || t == Terrain.ice) {
      c.drawRRect(
        RRect.fromRectAndRadius(r.deflate(1), Radius.circular(s * .08)),
        Paint()
          ..color = t == Terrain.water
              ? const Color(0xFF426F74)
              : const Color(0xFFA8CFCA),
      );
      for (var n = 0; n < 3; n++) {
        final yy = r.top + s * (.23 + n * .25);
        final path = Path()
          ..moveTo(r.left + s * .12, yy)
          ..quadraticBezierTo(
            r.center.dx,
            yy + math.sin(_ambient * 1.5 + n + x) * s * .045,
            r.right - s * .12,
            yy,
          );
        c.drawPath(
          path,
          Paint()
            ..color = t == Terrain.water
                ? const Color(0xFF88B8B5)
                : const Color(0xFFF0F7E3)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.5,
        );
      }
      if (t == Terrain.ice) {
        c.drawLine(
          r.topLeft.translate(s * .2, s * .12),
          r.bottomRight.translate(-s * .2, -s * .16),
          Paint()
            ..color = parchment
            ..strokeWidth = 1,
        );
      }
    }
    if (t == Terrain.roots || t == Terrain.fuel) {
      for (var i = 0; i < 5; i++) {
        final path = Path()
          ..moveTo(r.left + s * .05, r.top + s * (.12 + i * .18))
          ..cubicTo(
            r.center.dx - s * .1,
            r.bottom,
            r.center.dx + s * .3,
            r.top,
            r.right - s * .03,
            r.top + s * (.18 + i * .17),
          );
        c.drawPath(
          path,
          Paint()
            ..color = t == Terrain.roots
                ? const Color(0xFF4F442B)
                : const Color(0xFF625E3F)
            ..style = PaintingStyle.stroke
            ..strokeWidth = s * (t == Terrain.roots ? .075 : .026)
            ..strokeCap = StrokeCap.round,
        );
      }
      if (t == Terrain.roots) {
        for (var i = 0; i < 3; i++) {
          c.drawOval(
            Rect.fromCenter(
              center: r.center.translate(
                (i - 1) * s * .22,
                math.sin(i) * s * .13,
              ),
              width: s * .25,
              height: s * .12,
            ),
            Paint()..color = const Color(0xFF64774A),
          );
        }
      }
    }
    if (t == Terrain.spent || t == Terrain.fire) {
      c.drawOval(r.deflate(s * .12), Paint()..color = const Color(0xFF4E4F3C));
      if (t == Terrain.fire) {
        c.drawCircle(
          r.center,
          s * .4,
          Paint()..color = const Color(0xFFEE9957).withAlpha(50),
        );
        for (var i = 0; i < 3; i++) {
          final mid = r.center.translate((i - 1) * s * .19, s * .12);
          final height = s * (.4 + math.sin(_ambient * 5 + i) * .04);
          final flame = Path()
            ..moveTo(mid.dx - s * .13, mid.dy)
            ..quadraticBezierTo(
              mid.dx - s * .2,
              mid.dy - height * .55,
              mid.dx,
              mid.dy - height,
            )
            ..quadraticBezierTo(
              mid.dx + s * .05,
              mid.dy - height * .3,
              mid.dx + s * .12,
              mid.dy,
            )
            ..quadraticBezierTo(
              mid.dx,
              mid.dy + s * .12,
              mid.dx - s * .13,
              mid.dy,
            );
          c.drawPath(
            flame,
            Paint()
              ..color = i == 1
                  ? const Color(0xFFFFDC8C)
                  : const Color(0xFFEB955D),
          );
        }
      }
    }
  }

  void _wizard(Canvas c, Offset p, double s, bool fallen) {
    c.drawOval(
      Rect.fromCenter(
        center: p.translate(0, s * .26),
        width: s * .6,
        height: s * .2,
      ),
      Paint()..color = Colors.black.withAlpha(75),
    );
    if (fallen) {
      c.drawOval(
        Rect.fromCenter(center: p, width: s * .5, height: s * .22),
        Paint()..color = const Color(0xFF628F88),
      );
      return;
    }
    final cloak = Path()
      ..moveTo(p.dx, p.dy - s * .28)
      ..quadraticBezierTo(p.dx - s * .3, p.dy, p.dx - s * .28, p.dy + s * .27)
      ..quadraticBezierTo(p.dx, p.dy + s * .4, p.dx + s * .26, p.dy + s * .25)
      ..quadraticBezierTo(p.dx + s * .2, p.dy - s * .1, p.dx, p.dy - s * .28);
    c.drawPath(cloak, Paint()..color = const Color(0xFF315D60));
    c.drawPath(
      Path()
        ..moveTo(p.dx, p.dy - s * .16)
        ..lineTo(p.dx - s * .07, p.dy + s * .28)
        ..lineTo(p.dx + s * .15, p.dy + s * .24)
        ..close(),
      Paint()..color = const Color(0xFF659790),
    );
    c.drawCircle(
      p.translate(0, -s * .12),
      s * .105,
      Paint()..color = const Color(0xFFE4CBA5),
    );
    final hat = Path()
      ..moveTo(p.dx - s * .24, p.dy - s * .16)
      ..lineTo(p.dx - s * .05, p.dy - s * .47)
      ..quadraticBezierTo(
        p.dx + s * .06,
        p.dy - s * .43,
        p.dx + s * .06,
        p.dy - s * .26,
      )
      ..lineTo(p.dx + s * .23, p.dy - s * .16)
      ..close();
    c.drawPath(hat, Paint()..color = const Color(0xFF2A5056));
    c.drawLine(
      p.translate(s * .3, s * .27),
      p.translate(s * .26, -s * .27),
      Paint()
        ..color = const Color(0xFF735839)
        ..strokeWidth = s * .035
        ..strokeCap = StrokeCap.round,
    );
    c.drawCircle(
      p.translate(s * .26, -s * .29),
      s * .065,
      Paint()..color = const Color(0xFFEFD59A),
    );
  }

  void _creature(Canvas c, Offset p, double s) {
    c.drawOval(
      Rect.fromCenter(
        center: p.translate(0, s * .24),
        width: s * .63,
        height: s * .18,
      ),
      Paint()..color = Colors.black.withAlpha(70),
    );
    final body = Path()
      ..moveTo(p.dx - s * .28, p.dy + s * .2)
      ..quadraticBezierTo(p.dx - s * .32, p.dy - s * .24, p.dx, p.dy - s * .32)
      ..quadraticBezierTo(
        p.dx + s * .3,
        p.dy - s * .21,
        p.dx + s * .27,
        p.dy + s * .2,
      )
      ..close();
    c.drawPath(body, Paint()..color = const Color(0xFF6F7460));
    c.drawOval(
      Rect.fromCenter(
        center: p.translate(0, -s * .12),
        width: s * .39,
        height: s * .32,
      ),
      Paint()..color = const Color(0xFFB3B18C),
    );
    for (final dx in [-.08, .08]) {
      c.drawCircle(
        p.translate(s * dx, -s * .14),
        s * .027,
        Paint()..color = const Color(0xFF302F29),
      );
    }
    c.drawLine(
      p.translate(s * .28, s * .22),
      p.translate(s * .3, -s * .3),
      Paint()
        ..color = const Color(0xFF786446)
        ..strokeWidth = s * .04,
    );
    c.drawOval(
      Rect.fromCenter(
        center: p.translate(s * .3, -s * .29),
        width: s * .09,
        height: s * .2,
      ),
      Paint()..color = const Color(0xFFBCC0A4),
    );
  }

  void _sample(Canvas c, Offset p, double s) {
    c.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: p, width: s * .26, height: s * .34),
        Radius.circular(s * .03),
      ),
      Paint()..color = const Color(0xFFF3DBA5),
    );
    c.drawLine(
      p.translate(-s * .06, -s * .04),
      p.translate(s * .06, -s * .04),
      Paint()
        ..color = const Color(0xFF826A45)
        ..strokeWidth = 1.5,
    );
    c.drawCircle(
      p.translate(0, s * .065),
      s * .04,
      Paint()..color = const Color(0xFF537968),
    );
  }

  void _text(Canvas c, String value, Offset p, double size, Color color) {
    final text = TextPainter(
      text: TextSpan(
        text: value,
        style: TextStyle(
          fontSize: size,
          color: color,
          fontWeight: FontWeight.w700,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    text.paint(c, p.translate(-text.width / 2, 0));
  }
}
