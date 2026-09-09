import 'dart:math' as math;
import 'dart:ui';

import 'package:flame/components.dart';
import 'package:flame/game.dart';
import 'package:flutter/rendering.dart' show CustomPainter;

import '../model/knellburrow_game.dart';
import '../ui/palette.dart';

/// Temporal feedback only. All combat and turns belong to the Dart model.
class DungeonScene extends FlameGame {
  DungeonScene(this.model);
  KnellburrowGame model;
  bool reducedMotion = false;
  double elapsed = 0;
  double feedback = 0;
  String cue = '';
  Position? selected;

  @override
  Color backgroundColor() => Ink.background;
  @override
  Future<void> onLoad() async => add(_Chamber(this));
  void present(KnellburrowGame next, {String event = ''}) {
    model = next;
    if (event.isNotEmpty) {
      cue = event;
      feedback = 1;
    }
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (!reducedMotion) elapsed += dt.clamp(0, .05);
    feedback = math.max(0, feedback - dt * 3);
  }
}

class _Chamber extends Component {
  _Chamber(this.scene);
  final DungeonScene scene;
  final Paint brush = Paint();
  void rect(Canvas c, Rect r, Color color) => c.drawRect(
    r,
    brush
      ..color = color
      ..style = PaintingStyle.fill,
  );
  void line(Canvas c, Offset a, Offset b, Color color, [double width = 1]) =>
      c.drawLine(
        a,
        b,
        brush
          ..color = color
          ..strokeWidth = width
          ..style = PaintingStyle.stroke,
      );
  void circle(
    Canvas c,
    Offset o,
    double r,
    Color color, {
    bool fill = true,
    double width = 1,
  }) => c.drawCircle(
    o,
    r,
    brush
      ..color = color
      ..strokeWidth = width
      ..style = fill ? PaintingStyle.fill : PaintingStyle.stroke,
  );

  @override
  void render(Canvas c) {
    final game = scene.model;
    final floor = game.floor;
    final t = math.min(scene.size.x / floor.width, scene.size.y / floor.height);
    final ox = (scene.size.x - floor.width * t) / 2;
    final oy = (scene.size.y - floor.height * t) / 2;
    c.save();
    c.translate(ox, oy);
    final danger = <Position>{
      for (final intent in game.visibleIntentions) ...intent.cells,
    };
    for (var y = 0; y < floor.height; y++) {
      for (var x = 0; x < floor.width; x++) {
        final p = Position(x, y);
        final r = Rect.fromLTWH(x * t, y * t, t, t);
        final visible = floor.isVisible(p);
        if (!floor.isRemembered(p)) {
          if ((x * 17 + y * 7) % 11 == 0) {
            circle(c, r.center, .8, Ink.edge.withValues(alpha: .18));
          }
          continue;
        }
        final tile = floor.tileAt(p);
        final hash = (x * 31 + y * 17 + game.seed) % 7;
        if (tile == TileType.wall) {
          rect(
            c,
            r.deflate(.5),
            visible ? const Color(0xFF2B3B42) : const Color(0xFF172129),
          );
          rect(
            c,
            r.deflate(2),
            visible ? const Color(0xFF34464A) : const Color(0xFF1A282E),
          );
          rect(
            c,
            Rect.fromLTWH(r.left + 2, r.bottom - 7, t - 4, 5),
            const Color(0xFF0C151B),
          );
          line(
            c,
            Offset(r.left + 3, r.top + 3),
            Offset(r.right - 4, r.top + 3),
            visible ? const Color(0xFF526060) : const Color(0xFF26363C),
          );
          if (hash < 3 && visible) {
            line(
              c,
              r.topLeft + Offset(t * .6, 3),
              r.center + Offset(2, -2),
              const Color(0xFF233039),
            );
            line(
              c,
              r.center + Offset(2, -2),
              r.center + Offset(t * .22, t * .23),
              const Color(0xFF233039),
            );
          }
        } else {
          rect(
            c,
            r.deflate(.7),
            visible
                ? (hash < 3 ? const Color(0xFF1A2B31) : const Color(0xFF1D2F34))
                : const Color(0xFF101E25),
          );
          if (visible) {
            line(
              c,
              r.bottomLeft + const Offset(3, -3),
              r.bottomRight + const Offset(-3, -3),
              const Color(0xFF263D41),
            );
            if (hash == 2) {
              line(
                c,
                r.topLeft + Offset(t * .2, t * .3),
                r.topLeft + Offset(t * .36, t * .35),
                Ink.muted.withValues(alpha: .2),
              );
            }
          }
          if (tile == TileType.hazard) {
            final active = floor.isHazardActive(p);
            final color = !visible
                ? Ink.edge
                : active
                ? Ink.coral
                : Ink.brass;
            final crack = Path()
              ..moveTo(r.left + t * .2, r.top + t * .2)
              ..lineTo(r.left + t * .55, r.top + t * .42)
              ..lineTo(r.left + t * .35, r.top + t * .65)
              ..lineTo(r.left + t * .7, r.top + t * .83);
            c.drawPath(
              crack,
              brush
                ..color = color.withValues(alpha: visible ? .8 : .35)
                ..strokeWidth = (active ? 2 : 1)
                ..style = PaintingStyle.stroke,
            );
            if (active && visible) {
              circle(c, r.center, t * .32, color.withValues(alpha: .08));
            }
          }
          if (tile == TileType.stairs || tile == TileType.exit) {
            final color = visible ? Ink.teal : Ink.edge;
            for (var i = 0; i < 4; i++) {
              line(
                c,
                r.topLeft +
                    Offset(t * .22 + i * t * .055, t * .28 + i * t * .16),
                r.topRight +
                    Offset(-t * .22 - i * t * .055, t * .28 + i * t * .16),
                color,
                2,
              );
            }
          }
          if (tile == TileType.seal && !game.player.hasSeal) {
            glyph(
              c,
              r.center,
              t * .68,
              'seal',
              visible ? Ink.brass : Ink.edge,
              0,
            );
          }
        }
        if (danger.contains(p) && visible) {
          rect(c, r.deflate(1), Ink.coral.withValues(alpha: .16));
          for (var i = 0; i < 3; i++) {
            line(
              c,
              r.topLeft + Offset(t * .12 + i * t * .25, t * .22),
              r.topLeft + Offset(t * .28 + i * t * .25, t * .78),
              Ink.coral.withValues(alpha: .55),
              1.5,
            );
          }
          line(
            c,
            r.topLeft + const Offset(2, 2),
            r.topRight + const Offset(-2, 2),
            Ink.coral,
            2,
          );
        }
      }
    }
    for (final pickup in floor.pickups) {
      if (floor.isVisible(pickup.position)) {
        final color = switch (pickup.type) {
          PickupType.salve => Ink.coral,
          PickupType.charge => Ink.teal,
          PickupType.shards => Ink.brass,
        };
        glyph(
          c,
          Offset((pickup.position.x + .5) * t, (pickup.position.y + .5) * t),
          t * .55,
          pickup.type.name,
          color,
          scene.elapsed,
        );
      }
    }
    for (final enemy in game.visibleEnemies) {
      final center = Offset(
        (enemy.position.x + .5) * t,
        (enemy.position.y + .5) * t,
      );
      final color = switch (enemy.type) {
        EnemyType.shardling => Ink.coral,
        EnemyType.husk => const Color(0xFFD9AF86),
        EnemyType.cantor => Ink.violet,
        EnemyType.bellheart => Ink.brass,
      };
      glyph(c, center, t * .8, enemy.type.name, color, scene.elapsed);
      final bar = Rect.fromLTWH(
        center.dx - t * .29,
        center.dy + t * .33,
        t * .58,
        2.5,
      );
      rect(c, bar, Ink.background);
      rect(
        c,
        Rect.fromLTWH(
          bar.left,
          bar.top,
          bar.width * enemy.hp / enemy.maxHp,
          bar.height,
        ),
        color,
      );
      if (enemy.intent != null) {
        circle(c, center + Offset(t * .3, -t * .3), t * .11, Ink.coral);
        line(
          c,
          center + Offset(t * .3, -t * .36),
          center + Offset(t * .3, -t * .28),
          Ink.background,
          1.6,
        );
      }
      if (enemy.stunned) circle(c, center, t * .42, Ink.teal, fill: false);
    }
    final hero = Offset(
      (game.player.position.x + .5) * t,
      (game.player.position.y + .5) * t,
    );
    circle(c, hero, t * .47, Ink.teal.withValues(alpha: .08));
    glyph(c, hero, t * .84, 'hero', Ink.teal, scene.elapsed);
    if (game.player.guarding) {
      circle(c, hero, t * .45, Ink.brass, fill: false, width: 2);
    }
    if (scene.selected case final p?) {
      final r = Rect.fromLTWH(p.x * t + 1, p.y * t + 1, t - 2, t - 2);
      c.drawRRect(
        RRect.fromRectAndRadius(r, const Radius.circular(3)),
        brush
          ..color = Ink.brass
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5,
      );
    }
    if (scene.feedback > 0 && !scene.reducedMotion) {
      if (scene.cue == 'pulse') {
        circle(
          c,
          hero,
          t * (.5 + (1 - scene.feedback) * 2.7),
          Ink.teal.withValues(alpha: scene.feedback * .8),
          fill: false,
          width: 2,
        );
      }
      if (scene.cue == 'hit') {
        rect(
          c,
          Rect.fromLTWH(0, 0, floor.width * t, floor.height * t),
          Ink.coral.withValues(alpha: scene.feedback * .12),
        );
      }
      if ([
        'pickup',
        'kill',
        'seal',
        'levelUp',
        'upgrade',
        'heal',
      ].contains(scene.cue)) {
        for (var i = 0; i < 8; i++) {
          final a = i * math.pi / 4;
          final dist = (1 - scene.feedback) * t * .9;
          circle(
            c,
            hero + Offset(math.cos(a) * dist, math.sin(a) * dist),
            1 + scene.feedback,
            Ink.brass.withValues(alpha: scene.feedback),
          );
        }
      }
    }
    c.restore();
  }
}

/// Original vector silhouettes shared by the chamber and field guide.
void glyph(
  Canvas c,
  Offset center,
  double size,
  String kind,
  Color color,
  double time,
) {
  c.save();
  c.translate(center.dx, center.dy);
  c.scale(size / 32);
  final p = Paint()..color = color;
  void path(List<Offset> pts, {Color? fill}) {
    c.drawPath(
      Path()..addPolygon(pts, true),
      p
        ..color = fill ?? color
        ..style = PaintingStyle.fill,
    );
  }

  void stroke(Offset a, Offset b, [Color? col, double width = 1.4]) =>
      c.drawLine(
        a,
        b,
        p
          ..color = col ?? color
          ..strokeWidth = width
          ..style = PaintingStyle.stroke,
      );
  void dot(Offset o, double r, [Color? col]) => c.drawCircle(
    o,
    r,
    p
      ..color = col ?? color
      ..style = PaintingStyle.fill,
  );
  c.drawOval(
    const Rect.fromLTWH(-11, 8, 23, 7),
    p
      ..color = const Color(0x99070E14)
      ..style = PaintingStyle.fill,
  );
  switch (kind) {
    case 'hero':
      path([
        const Offset(-9, 12),
        const Offset(-6, -4),
        const Offset(0, -12),
        const Offset(7, -4),
        const Offset(10, 12),
      ], fill: const Color(0xFF47776B));
      path([
        const Offset(-6, 0),
        const Offset(-5, -5),
        const Offset(0, -10),
        const Offset(5, -4),
        const Offset(6, 0),
      ]);
      path([
        const Offset(-4, -3),
        const Offset(4, -3),
        const Offset(2, 3),
        const Offset(-2, 3),
      ], fill: Ink.background);
      stroke(const Offset(-3, -1), const Offset(3, -1), Ink.brass, 1.2);
      stroke(const Offset(-6, 5), const Offset(7, 7), Ink.brass, 2);
      stroke(const Offset(11, 12), const Offset(11, -12), Ink.brass, 1.6);
      stroke(const Offset(8, -13), const Offset(8, -7), Ink.brass, 1.5);
      stroke(const Offset(14, -13), const Offset(14, -7), Ink.brass, 1.5);
      stroke(const Offset(8, -7), const Offset(14, -7), Ink.brass, 1.5);
    case 'shardling':
      for (final side in [-1, 1]) {
        stroke(Offset(side * 5, 0), Offset(side * 12, -5), color, 1.8);
        stroke(Offset(side * 6, 4), Offset(side * 13, 8), color, 1.8);
      }
      path([
        const Offset(0, -11),
        const Offset(8, -2),
        const Offset(5, 9),
        const Offset(0, 13),
        const Offset(-6, 6),
        const Offset(-7, -3),
      ]);
      path([
        const Offset(0, -7),
        const Offset(3, -1),
        const Offset(0, 8),
        const Offset(-3, -1),
      ], fill: Ink.background);
      dot(const Offset(-3, -3), 1.4, Ink.paper);
      dot(const Offset(3, -3), 1.4, Ink.paper);
    case 'husk':
      path([
        const Offset(-11, 11),
        const Offset(-11, -3),
        const Offset(-7, -9),
        const Offset(7, -9),
        const Offset(11, -3),
        const Offset(12, 11),
      ]);
      path([
        const Offset(-6, -9),
        const Offset(-2, -14),
        const Offset(5, -12),
        const Offset(7, -6),
      ], fill: const Color(0xFFE0C4A0));
      stroke(const Offset(-7, -2), const Offset(7, -2), Ink.background, 2.5);
      stroke(const Offset(-3, 2), const Offset(-5, 9), Ink.background, 1.5);
      stroke(const Offset(5, 3), const Offset(2, 7), Ink.background, 1.5);
    case 'cantor':
      path([
        const Offset(0, -14),
        const Offset(9, -1),
        const Offset(11, 12),
        const Offset(3, 8),
        const Offset(-3, 12),
        const Offset(-10, 10),
        const Offset(-8, -1),
      ]);
      c.drawOval(
        const Rect.fromLTWH(-4, -7, 8, 10),
        p
          ..color = Ink.background
          ..style = PaintingStyle.fill,
      );
      stroke(const Offset(-3, -3), const Offset(3, -3), Ink.paper, 1.4);
      c.drawArc(
        const Rect.fromLTWH(-14, -15, 28, 17),
        math.pi * .15,
        math.pi * .7,
        false,
        p
          ..color = color.withValues(alpha: .7)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1,
      );
    case 'bellheart':
      path([
        const Offset(-13, 10),
        const Offset(-9, 4),
        const Offset(-8, -7),
        const Offset(-3, -12),
        const Offset(4, -12),
        const Offset(9, -7),
        const Offset(10, 4),
        const Offset(14, 10),
      ]);
      stroke(const Offset(-10, 5), const Offset(10, 5), Ink.background, 2);
      path([
        const Offset(0, -7),
        const Offset(5, 0),
        const Offset(0, 5),
        const Offset(-5, 0),
      ], fill: Ink.coral);
      dot(const Offset(0, 12), 3, Ink.brass);
      stroke(const Offset(-7, -10), const Offset(-11, -15), Ink.brass, 2);
      stroke(const Offset(7, -10), const Offset(11, -15), Ink.brass, 2);
    case 'salve':
      c.drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(-7, -6, 14, 18),
          const Radius.circular(4),
        ),
        p
          ..color = color
          ..style = PaintingStyle.fill,
      );
      c.drawRect(const Rect.fromLTWH(-4, -11, 8, 5), p..color = Ink.brass);
      stroke(const Offset(-4, 3), const Offset(4, 3), Ink.background, 2);
      stroke(const Offset(0, -1), const Offset(0, 7), Ink.background, 2);
    case 'charge':
      path([
        const Offset(2, -13),
        const Offset(-9, 3),
        const Offset(-1, 3),
        const Offset(-3, 13),
        const Offset(10, -3),
        const Offset(2, -3),
      ]);
    case 'shards':
      path([
        const Offset(-5, -10),
        const Offset(2, -2),
        const Offset(-3, 10),
        const Offset(-11, 2),
      ]);
      path([
        const Offset(6, -5),
        const Offset(12, 1),
        const Offset(7, 10),
        const Offset(2, 4),
      ], fill: Ink.paper);
    case 'seal':
      c.drawCircle(
        Offset.zero,
        10,
        p
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
      path([
        const Offset(0, -6),
        const Offset(5, 0),
        const Offset(0, 6),
        const Offset(-5, 0),
      ]);
      stroke(const Offset(0, -14), const Offset(0, -11));
      stroke(const Offset(0, 11), const Offset(0, 14));
      stroke(const Offset(-14, 0), const Offset(-11, 0));
      stroke(const Offset(11, 0), const Offset(14, 0));
    default:
      dot(Offset.zero, 6);
  }
  c.restore();
}

class SigilPainter extends CustomPainter {
  const SigilPainter({this.kind = 'hero', this.color = Ink.teal});
  final String kind;
  final Color color;
  @override
  void paint(Canvas canvas, Size size) => glyph(
    canvas,
    Offset(size.width / 2, size.height / 2),
    math.min(size.width, size.height) * .86,
    kind,
    color,
    0,
  );
  @override
  bool shouldRepaint(SigilPainter old) =>
      old.kind != kind || old.color != color;
}

class Frontispiece extends CustomPainter {
  @override
  void paint(Canvas c, Size s) {
    final p = Paint();
    final mid = s.width / 2;
    final bottom = s.height * .94;
    c.drawRect(
      Offset.zero & s,
      p
        ..shader = Gradient.radial(Offset(mid, s.height * .48), s.height * .7, [
          const Color(0xFF213B3D),
          Ink.background,
        ]),
    );
    p.shader = null;
    for (var i = 0; i < 5; i++) {
      final w = s.width * (.68 - i * .095);
      final top = s.height * (.03 + i * .075);
      final r = Rect.fromLTRB(mid - w / 2, top, mid + w / 2, bottom);
      c.drawRRect(
        RRect.fromRectAndCorners(
          r,
          topLeft: Radius.circular(w / 2),
          topRight: Radius.circular(w / 2),
        ),
        p
          ..color = Ink.edge.withValues(alpha: .65 - i * .08)
          ..style = PaintingStyle.stroke
          ..strokeWidth = i == 0 ? 6 : 3,
      );
      for (var j = 0; j < 3; j++) {
        c.drawLine(
          Offset(mid - w / 2, top + w / 2 + j * 31),
          Offset(mid - w / 2 + 8, top + w / 2 + j * 31),
          p
            ..color = Ink.background
            ..strokeWidth = 2,
        );
      }
    }
    for (var i = 0; i < 5; i++) {
      final w = s.width * (.23 + i * .10);
      c.drawLine(
        Offset(mid - w / 2, bottom - 10 + i * 7),
        Offset(mid + w / 2, bottom - 10 + i * 7),
        p
          ..color = Ink.edge
          ..strokeWidth = 2,
      );
    }
    glyph(
      c,
      Offset(mid, s.height * .37),
      s.height * .36,
      'bellheart',
      Ink.brass,
      0,
    );
    c.drawLine(
      Offset(mid, s.height * .02),
      Offset(mid, s.height * .2),
      p
        ..color = Ink.brass.withValues(alpha: .5)
        ..strokeWidth = 1,
    );
    glyph(c, Offset(mid, s.height * .79), s.height * .27, 'hero', Ink.teal, 0);
    for (var i = 0; i < 22; i++) {
      final x = (i * 67.0 + 17) % s.width;
      final y = (i * 43.0 + 11) % s.height;
      c.drawCircle(
        Offset(x, y),
        i % 3 == 0 ? 1.4 : .7,
        p
          ..style = PaintingStyle.fill
          ..color = Ink.brass.withValues(alpha: .18),
      );
    }
  }

  @override
  bool shouldRepaint(Frontispiece old) => false;
}
