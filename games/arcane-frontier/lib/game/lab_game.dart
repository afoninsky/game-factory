import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flame/game.dart';
import 'package:flutter/material.dart' hide Intent;
import 'package:flutter/services.dart' show rootBundle;

import '../session.dart';
import '../ui/atlas_theme.dart';
import 'laboratory.dart';

const ink = atlasInk, parchment = atlasPaper, gold = atlasCopper;
Color magicColor(Magic m) => elementColor(m);

class BoardLayout {
  BoardLayout(
    LabState state,
    double width,
    double height, {
    Offset pan = Offset.zero,
    Offset? focus,
    Iterable<Cell> reveal = const [],
    Rect? view,
  }) {
    final area = view ?? Rect.fromLTWH(0, 0, width, height);
    width = area.width;
    height = area.height;
    minX = state.tiles.keys.map((c) => c.x).reduce(math.min) - 1;
    minY = state.tiles.keys.map((c) => c.y).reduce(math.min) - 1;
    columns = state.tiles.keys.map((c) => c.x).reduce(math.max) - minX + 2;
    rows = state.tiles.keys.map((c) => c.y).reduce(math.max) - minY + 2;
    final fit = math.min((width - 8) / columns, (height - 8) / rows);
    side = fit.clamp(48.0, 100.0);
    var center =
        focus ??
        Offset(state.hero.cell.x.toDouble(), state.hero.cell.y.toDouble());
    if (reveal.isNotEmpty) {
      final points = [state.hero.cell, ...reveal];
      final left = points.map((c) => c.x).reduce(math.min),
          right = points.map((c) => c.x).reduce(math.max);
      final top = points.map((c) => c.y).reduce(math.min),
          bottom = points.map((c) => c.y).reduce(math.max);
      side = math
          .min(
            side,
            math.min(
              (width - 24) / (right - left + 2),
              (height - 24) / (bottom - top + 2),
            ),
          )
          .clamp(32.0, 100.0);
      center = Offset((left + right) / 2, (top + bottom) / 2);
    }
    final x = columns * side <= width
        ? (width - columns * side) / 2
        : width / 2 - (center.dx - minX + .5) * side;
    final y = rows * side <= height
        ? (height - rows * side) / 2
        : height / 2 - (center.dy - minY + .5) * side;
    origin = area.topLeft + Offset(x, y) + pan;
  }
  late final int minX, minY, columns, rows;
  late double side;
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

class LabGame extends FlameGame {
  LabGame(this.session, this.select) {
    session.addListener(_captureStep);
  }
  final LabSession session;
  final void Function(Cell) select;
  Intent? preview;
  Rect? viewRegion;
  Spell? targetSpell;
  List<Cell> route = const [];
  Cell? inspected;
  Direction facing = Direction.east;
  bool reducedMotion = false;
  final Map<String, ui.Image> _art = {};
  double _ambient = 0, _progress = 1, _outcomeFlash = 0;
  String _key = '';
  LabState? _previous;
  Intent? _action;
  Offset _pan = Offset.zero;
  String? assetError;
  bool assetsReady = false;
  VoidCallback? onAssetsChanged;
  static const _textures = [
    'ground',
    'ground_alt',
    'wall',
    'water',
    'ice',
    'fuel',
    'roots',
    'spent',
    'paper',
    'fern',
    'bench',
    'briar',
    'specimen',
    'crates',
    'entrance',
  ];

  @override
  Future<void> onLoad() async {
    session.removeListener(_captureStep);
    session.addListener(_captureStep);
    _captureStep();
    await _loadArt();
  }

  @override
  void onMount() {
    super.onMount();
    session.removeListener(_captureStep);
    session.addListener(_captureStep);
    _captureStep();
  }

  Future<void> _loadArt() async {
    assetsReady = false;
    try {
      images.prefix = 'assets/images/';
      for (final name in _textures) {
        _art[name] = await _loadImage('$name.png');
      }
      for (final kind in ['researcher', 'guardian']) {
        for (final d in Direction.cardinals) {
          _art['${kind}_${d.name}'] = await _loadImage(
            '${kind}_${d.name}_motion.png',
          );
        }
      }
      assetError = null;
      assetsReady = true;
    } catch (_) {
      assetError = 'The field artwork could not be loaded.';
    }
    onAssetsChanged?.call();
  }

  Future<ui.Image> _loadImage(String name) async {
    if (images.containsKey(name)) return images.fromCache(name);
    // Cache successful decodes only. Flame's pending-image cache retains
    // rejected futures and creates an unhandled error continuation on failure.
    final data = await rootBundle.load('assets/images/$name');
    final codec = await ui.instantiateImageCodec(
      data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
    );
    try {
      final frame = await codec.getNextFrame();
      images.add(name, frame.image);
      return frame.image;
    } finally {
      codec.dispose();
    }
  }

  void retryAssets() {
    _loadArt();
  }

  void panBy(Offset delta) {
    _pan = Offset(
      (_pan.dx + delta.dx).clamp(-400, 400),
      (_pan.dy + delta.dy).clamp(-400, 400),
    );
  }

  void recenter() {
    _pan = Offset.zero;
  }

  BoardLayout layoutFor(double width, double height) {
    final state = session.state!;
    Offset center = Offset(
      state.hero.cell.x.toDouble(),
      state.hero.cell.y.toDouble(),
    );
    if (inspected != null) {
      center = Offset(inspected!.x.toDouble(), inspected!.y.toDouble());
    } else if (_previous != null && _progress < 1) {
      center = Offset.lerp(
        Offset(
          _previous!.hero.cell.x.toDouble(),
          _previous!.hero.cell.y.toDouble(),
        ),
        center,
        Curves.easeInOut.transform(_progress),
      )!;
    }
    final reveal = <Cell>[];
    if (preview?.kind == ActionKind.cast) {
      reveal.addAll(footprint(state, preview!.spell!, preview!.direction!));
      if (preview!.spell!.magic == Magic.force) {
        for (final actor in state.actors.values) {
          if (reveal.contains(actor.cell)) {
            reveal.add(actor.cell.toward(preview!.direction!));
          }
        }
      }
    } else if (preview?.kind == ActionKind.move) {
      reveal.add(state.hero.cell.toward(preview!.direction!));
    }
    if (targetSpell != null) {
      final all = <Cell>{
        state.hero.cell,
        for (final d in Direction.values) ...footprint(state, targetSpell!, d),
      };
      final area = viewRegion ?? Rect.fromLTWH(0, 0, width, height);
      final spanX =
          all.map((c) => c.x).reduce(math.max) -
          all.map((c) => c.x).reduce(math.min) +
          2;
      final spanY =
          all.map((c) => c.y).reduce(math.max) -
          all.map((c) => c.y).reduce(math.min) +
          2;
      // Keep all rays visible where possible, retaining usable world targets.
      if (math.min((area.width - 24) / spanX, (area.height - 24) / spanY) >=
          32) {
        reveal.addAll(all);
      }
    }
    return BoardLayout(
      state,
      width,
      height,
      pan: _pan,
      view: viewRegion,
      focus: center,
      reveal: reveal,
    );
  }

  @override
  Color backgroundColor() => const Color(0xff52594a);
  @override
  void update(double dt) {
    super.update(dt);
    if (!reducedMotion && !session.suspended) _ambient += dt;
    _outcomeFlash = math.max(0, _outcomeFlash - dt);
    _progress = session.suspended || reducedMotion
        ? 1
        : math.min(1, _progress + dt / .24);
  }

  void _captureStep() {
    final state = session.state;
    final key = state == null ? '' : '${state.runId}:${state.step}';
    if (key != _key) {
      _key = key;
      _previous = session.previous;
      _outcomeFlash = _previous == null ? 0 : .45;
      _action = session.performed;
      _progress = _previous == null || reducedMotion || session.suspended
          ? 1
          : 0;
      _pan = Offset.zero;
    }
  }

  bool get showingOutcomeHighlight => reducedMotion && _outcomeFlash > 0;

  @override
  void onDispose() {
    session.removeListener(_captureStep);
    super.onDispose();
  }

  @override
  void render(Canvas canvas) {
    super.render(canvas);
    final state = session.state;
    if (state == null || size.x < 12 || size.y < 12 || _art.isEmpty) return;
    final layout = layoutFor(size.x, size.y), s = layout.side;
    canvas.save();
    canvas.clipRect(Rect.fromLTWH(0, 0, size.x, size.y));
    final topLeft = layout.cellAt(Offset.zero),
        bottomRight = layout.cellAt(Offset(size.x, size.y));
    for (var y = topLeft.y; y <= bottomRight.y; y++) {
      for (var x = topLeft.x; x <= bottomRight.x; x++) {
        final cell = Cell(x, y), rect = layout.rect(cell), t = state.at(cell);
        _terrain(canvas, rect, t, x, y);
        if (t == Terrain.wall) {
          final south = state.at(cell.toward(Direction.south));
          if (south != Terrain.wall) {
            canvas.drawRect(
              Rect.fromLTWH(rect.left, rect.bottom - s * .13, s, s * .13),
              Paint()..color = const Color(0xff394238),
            );
            canvas.drawRect(
              Rect.fromLTWH(rect.left, rect.bottom, s, s * .08),
              Paint()..color = atlasInk.withAlpha(40),
            );
          }
          final edge = state.tiles.keys.any((c) => c.distance(cell) == 1);
          if (edge && (x * 17 + y * 7).abs() % 7 == 0) {
            _prop(
              canvas,
              'fern',
              rect.center.translate(0, s * .2),
              s * .9,
              s * 1.15,
            );
          }
          if (edge && (x * 13 + y * 19).abs() % 13 == 3) {
            _prop(
              canvas,
              'crates',
              rect.center.translate(0, s * .2),
              s * .9,
              s * .8,
            );
          }
        }
      }
    }
    _prop(
      canvas,
      'entrance',
      layout.rect(state.entrance).center + sOffset(0, .30, s),
      s * .8,
      s * .8,
    );
    if (state.sampleCell != null && state.sample == SampleStatus.ground) {
      final center = layout.rect(state.sampleCell!).center;
      canvas.drawOval(
        Rect.fromCenter(
          center: center.translate(0, s * .16),
          width: s * .56,
          height: s * .25,
        ),
        Paint()..color = atlasCopper.withAlpha(35),
      );
      _prop(canvas, 'specimen', center.translate(0, s * .2), s * .56, s * .60);
      _corners(
        canvas,
        layout.rect(state.sampleCell!).deflate(s * .24),
        atlasCopper.withAlpha(185),
        1.5,
      );
    }
    // Ground-level intention and targeting marks never obscure the actors.
    for (final actor in state.creatures) {
      if (actor.intent.kind == ActionKind.strike &&
          actor.intent.target != null) {
        final r = layout.rect(actor.intent.target!).deflate(s * .09);
        canvas.drawRect(
          r,
          Paint()..color = const Color(0xffb85029).withAlpha(24),
        );
        _arrow(
          canvas,
          layout.rect(actor.cell).center,
          r.center,
          atlasCopper,
          s * .035,
        );
        _corners(canvas, r, atlasCopper, 2);
      } else if (actor.intent.kind == ActionKind.move) {
        _arrow(
          canvas,
          layout.rect(actor.cell).center,
          layout.rect(actor.cell.toward(actor.intent.direction!)).center,
          atlasInk.withAlpha(190),
          s * .03,
        );
      }
    }
    if (route.isNotEmpty) {
      final path = Path()
        ..moveTo(
          layout.rect(state.hero.cell).center.dx,
          layout.rect(state.hero.cell).center.dy,
        );
      for (final cell in route) {
        final center = layout.rect(cell).center;
        path.lineTo(center.dx, center.dy);
        canvas.drawCircle(center, s * .055, Paint()..color = atlasRaised);
      }
      canvas.drawPath(
        path,
        Paint()
          ..color = atlasRaised.withAlpha(180)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
      _corners(
        canvas,
        layout.rect(route.last).deflate(s * .12),
        atlasRaised,
        2,
      );
    }
    if (targetSpell != null) {
      final color = elementColor(targetSpell!.magic);
      for (final d in Direction.values) {
        for (final cell in footprint(state, targetSpell!, d)) {
          _corners(
            canvas,
            layout.rect(cell).deflate(s * .08),
            color.withAlpha(150),
            1.5,
          );
        }
      }
    }
    final p = preview;
    if (p != null && p.direction != null) {
      final cells = p.kind == ActionKind.cast
          ? footprint(state, p.spell!, p.direction!)
          : [state.hero.cell.toward(p.direction!)];
      final color = p.spell == null ? atlasInk : elementColor(p.spell!.magic);
      for (final c in cells) {
        final r = layout.rect(c).deflate(s * .04);
        canvas.drawRect(r, Paint()..color = color.withAlpha(42));
        _corners(canvas, r, color, 2.5);
      }
      _arrow(
        canvas,
        layout.rect(state.hero.cell).center,
        layout.rect(state.hero.cell.toward(p.direction!)).center,
        color,
        s * .035,
      );
      if (p.spell?.magic == Magic.force) {
        for (final actor in state.creatures.where(
          (a) => cells.contains(a.cell),
        )) {
          final dest = actor.cell.toward(p.direction!);
          final blocked = !canStep(
            state,
            actor.cell,
            p.direction!,
            movingId: actor.id,
          );
          final r = layout.rect(dest).deflate(s * .1);
          _corners(canvas, r, blocked ? atlasCopper : color, 2);
          if (blocked) {
            _hatch(canvas, r, atlasCopper.withAlpha(180));
          } else {
            canvas.drawCircle(
              r.center,
              s * .12,
              Paint()
                ..color = color
                ..style = PaintingStyle.stroke
                ..strokeWidth = 2,
            );
          }
        }
      }
    }
    final actors = <Actor>[...state.actors.values];
    if (_progress < 1 && _previous != null) {
      for (final a in _previous!.creatures) {
        if (!state.actors.containsKey(a.id)) actors.add(a.copy(hp: 0));
      }
    }
    actors.sort(
      (a, b) => a.cell.y == b.cell.y
          ? a.cell.x.compareTo(b.cell.x)
          : a.cell.y.compareTo(b.cell.y),
    );
    for (final actor in actors) {
      _actor(canvas, state, actor, layout);
    }
    // Roots are an actual obstacle; use a raised silhouette, not foliage on safe floor.
    for (final entry in state.tiles.entries.where(
      (e) => e.value == Terrain.roots,
    )) {
      _prop(
        canvas,
        'briar',
        layout.rect(entry.key).bottomCenter.translate(0, -s * .04),
        s * .94,
        s * 1.14,
      );
    }
    for (final entry in state.tiles.entries.where(
      (e) => e.value == Terrain.fire,
    )) {
      _fire(canvas, layout.rect(entry.key));
    }
    if (_progress < 1 &&
        _action?.kind == ActionKind.cast &&
        _previous != null) {
      final color = elementColor(_action!.spell!.magic);
      for (final c in footprint(
        _previous!,
        _action!.spell!,
        _action!.direction!,
      )) {
        final r = layout.rect(c), pulse = math.sin(_progress * math.pi);
        canvas.drawCircle(
          r.center,
          s * (.18 + .38 * _progress),
          Paint()
            ..color = color.withAlpha((170 * pulse).round())
            ..style = PaintingStyle.stroke
            ..strokeWidth = s * .05,
        );
        for (var i = 0; i < 7; i++) {
          final a = i * math.pi * 2 / 7;
          canvas.drawCircle(
            r.center + Offset(math.cos(a), math.sin(a)) * s * .42 * _progress,
            s * .035,
            Paint()..color = color.withAlpha((230 * pulse).round()),
          );
        }
      }
    }
    if (inspected != null) {
      _corners(canvas, layout.rect(inspected!).deflate(3), atlasInk, 3);
    }
    // Cosmetic light and motes use render time only. HUD is a separate Flutter layer.
    for (var i = 0; i < 12; i++) {
      final x = (i * 137.0 + math.sin(_ambient * .24 + i) * 16) % size.x;
      final y = (i * 83.0 + _ambient * 4) % size.y;
      canvas.drawCircle(
        Offset(x, y),
        .9,
        Paint()..color = atlasRaised.withAlpha(55),
      );
    }
    if (reducedMotion && _outcomeFlash > 0) {
      final affected = <Cell>{state.hero.cell};
      if (_action?.kind == ActionKind.cast && _previous != null) {
        affected.addAll(
          footprint(_previous!, _action!.spell!, _action!.direction!),
        );
      }
      for (final cell in affected) {
        _corners(
          canvas,
          layout.rect(cell).deflate(3),
          _action?.spell == null
              ? atlasRaised
              : magicColor(_action!.spell!.magic),
          3,
        );
      }
    }
    canvas.restore();
  }

  Offset sOffset(double x, double y, double s) => Offset(x * s, y * s);
  void _terrain(Canvas c, Rect r, Terrain t, int x, int y) {
    final name = switch (t) {
      Terrain.ground => (x + y).isEven ? 'ground' : 'ground_alt',
      Terrain.fire => 'spent',
      _ => t.name,
    };
    final image = _art[name];
    if (image != null) {
      c.drawImageRect(
        image,
        Rect.fromLTWH(1, 1, image.width - 2.0, image.height - 2.0),
        r,
        Paint()..filterQuality = FilterQuality.low,
      );
    }
    c.drawRect(
      r.deflate(.5),
      Paint()
        ..color = atlasInk.withAlpha(t == Terrain.wall ? 60 : 25)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );
    if (t == Terrain.water) {
      for (var i = 0; i < 3; i++) {
        final phase = (_ambient * .17 + i * .29 + x * .13 + y * .21) % 1;
        final ripple = Rect.fromCenter(
          center: r.center.translate(0, (i - 1) * r.height * .23),
          width: r.width * (.3 + phase * .45),
          height: r.height * .10,
        );
        c.drawArc(
          ripple,
          .2,
          2.4,
          false,
          Paint()
            ..color = atlasRaised.withAlpha((65 * (1 - phase)).round())
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1,
        );
      }
    }
  }

  void _prop(Canvas c, String key, Offset foot, double width, double height) {
    final image = _art[key];
    if (image == null) return;
    final scale = math.min(width / image.width, height / image.height);
    final rect = Rect.fromLTWH(
      foot.dx - image.width * scale / 2,
      foot.dy - image.height * scale,
      image.width * scale,
      image.height * scale,
    );
    c.drawImageRect(
      image,
      Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
      rect,
      Paint()..filterQuality = FilterQuality.medium,
    );
  }

  void _actor(Canvas c, LabState state, Actor a, BoardLayout l) {
    final hero = a.id == 'hero', s = l.side, before = _previous?.actors[a.id];
    var position = l.rect(a.cell).center;
    final moving = before != null && before.cell != a.cell;
    if (moving && _progress < 1) {
      position = Offset.lerp(
        l.rect(before.cell).center,
        position,
        Curves.easeInOut.transform(_progress),
      )!;
    }
    Direction direction = hero ? facing : a.intent.direction ?? Direction.south;
    if (!hero && a.intent.target != null) {
      final target = a.intent.target!;
      if (target.x != a.cell.x) {
        direction = target.x < a.cell.x ? Direction.west : Direction.east;
      } else {
        direction = target.y < a.cell.y ? Direction.north : Direction.south;
      }
    }
    if (moving && _progress < 1) {
      final delta = Cell(a.cell.x - before.cell.x, a.cell.y - before.cell.y);
      direction = delta.x != 0
          ? (delta.x > 0 ? Direction.east : Direction.west)
          : (delta.y > 0 ? Direction.south : Direction.north);
    }
    final image =
        _art['${hero ? 'researcher' : 'guardian'}_${direction.artFacing.name}'];
    if (image == null) return;
    final dead = a.hp <= 0;
    final hit = before != null && a.hp < before.hp && _progress < 1;
    final casting =
        _progress < 1 &&
        ((hero && _action?.kind == ActionKind.cast) ||
            (!hero && before?.intent.kind == ActionKind.strike));
    final row = dead
        ? 4
        : hit
        ? 3
        : moving && _progress < 1
        ? 1
        : casting
        ? 2
        : 0;
    final frame = row == 0 ? 0 : math.min(7, (_progress * 7).round());
    final foot = position.translate(0, s * .32);
    c.drawOval(
      Rect.fromCenter(
        center: foot.translate(0, -s * .03),
        width: s * (hero ? .50 : .64),
        height: s * .20,
      ),
      Paint()..color = atlasInk.withAlpha(64),
    );
    if (hero) {
      c.drawOval(
        Rect.fromCenter(
          center: foot.translate(0, -s * .025),
          width: s * .6,
          height: s * .24,
        ),
        Paint()
          ..color = const Color(0xff248b86)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6,
      );
    }
    final h = s * (hero ? 1.56 : 1.52),
        idle = reducedMotion
            ? 0
            : math.sin(_ambient * (hero ? 1.6 : 1.0) + a.cell.x) * s * .006;
    final rect = Rect.fromLTWH(
      foot.dx - h / 2,
      foot.dy - h + s * .09 + idle,
      h,
      h,
    );
    c.drawImageRect(
      image,
      Rect.fromLTWH(frame * 192.0, row * 192.0, 192, 192),
      rect,
      Paint()
        ..filterQuality = FilterQuality.medium
        ..color = Colors.white.withAlpha(
          dead && _progress < 1 ? (255 * (1 - _progress * .8)).round() : 255,
        ),
    );
    if (!hero && a.hp > 0) {
      final bar = Rect.fromCenter(
        center: foot.translate(0, -h * .9),
        width: s * .42,
        height: 3,
      );
      c.drawRect(bar, Paint()..color = atlasInk.withAlpha(130));
      c.drawRect(
        Rect.fromLTWH(
          bar.left,
          bar.top,
          bar.width * (a.hp / 3).clamp(0, 1),
          bar.height,
        ),
        Paint()..color = atlasCopper,
      );
    }
    if (hero && state.sample == SampleStatus.carried) {
      _prop(c, 'specimen', foot.translate(s * .30, -s * .40), s * .25, s * .28);
    }
  }

  void _fire(Canvas c, Rect r) {
    final light = Paint()
      ..shader = ui.Gradient.radial(r.center, r.width * .9, [
        const Color(0xfff4a341).withAlpha(80),
        const Color(0x00f4a341),
      ]);
    c.drawCircle(r.center, r.width * .9, light);
    for (var i = 0; i < 5; i++) {
      final x = r.left + r.width * (.18 + i * .16),
          pulse = math.sin(_ambient * 5 + i * 1.8) * .08;
      final p = Path()
        ..moveTo(x - r.width * .1, r.bottom - r.height * .12)
        ..quadraticBezierTo(
          x - r.width * .20,
          r.center.dy,
          x + r.width * pulse,
          r.top + r.height * (.12 + (i % 2) * .18),
        )
        ..quadraticBezierTo(
          x + r.width * .22,
          r.center.dy,
          x + r.width * .11,
          r.bottom - r.height * .12,
        )
        ..close();
      c.drawPath(
        p,
        Paint()
          ..shader = ui.Gradient.linear(
            r.topCenter,
            r.bottomCenter,
            [
              const Color(0x00e68b35),
              const Color(0xd9c76c2c),
              const Color(0xfff3bd61),
              const Color(0x99a14424),
            ],
            [0, .28, .72, 1],
          )
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, r.width * .012),
      );
      c.drawOval(
        Rect.fromCenter(
          center: Offset(x, r.bottom - r.height * .23),
          width: r.width * .11,
          height: r.height * .26,
        ),
        Paint()
          ..shader = ui.Gradient.radial(
            Offset(x, r.bottom - r.height * .25),
            r.height * .25,
            [const Color(0xffffebae), const Color(0x00eaa344)],
          )
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, r.width * .02),
      );
    }
  }

  void _corners(Canvas c, Rect r, Color color, double width) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = width;
    final d = r.width * .22;
    for (final corner in [r.topLeft, r.topRight, r.bottomRight, r.bottomLeft]) {
      final sx = corner.dx == r.left ? 1 : -1, sy = corner.dy == r.top ? 1 : -1;
      c.drawPath(
        Path()
          ..moveTo(corner.dx + sx * d, corner.dy)
          ..lineTo(corner.dx, corner.dy)
          ..lineTo(corner.dx, corner.dy + sy * d),
        paint,
      );
    }
  }

  void _hatch(Canvas c, Rect r, Color color) {
    c.save();
    c.clipRect(r);
    for (double x = r.left - r.height; x < r.right; x += 8) {
      c.drawLine(
        Offset(x, r.bottom),
        Offset(x + r.height, r.top),
        Paint()
          ..color = color
          ..strokeWidth = 1.5,
      );
    }
    c.restore();
  }

  void _arrow(Canvas c, Offset a, Offset b, Color color, double width) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = width
      ..strokeCap = StrokeCap.round;
    final delta = b - a;
    if (delta.distance < 1) return;
    final unit = delta / delta.distance,
        side = Offset(-unit.dy, unit.dx),
        tip = b - unit * 7;
    c.drawLine(a + unit * 14, tip, paint);
    c.drawLine(tip, tip - unit * 7 + side * 5, paint);
    c.drawLine(tip, tip - unit * 7 - side * 5, paint);
  }
}
