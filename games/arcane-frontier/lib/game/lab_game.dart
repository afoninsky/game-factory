import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flame/game.dart';
import 'package:flutter/material.dart' hide Intent;
import 'package:flutter/services.dart' show rootBundle;

import '../session.dart';
import '../ui/atlas_theme.dart';
import 'content_catalog.dart';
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
      for (final kind
          in GameContent.monsters
              .map((m) => m.art)
              .toSet()
              .where((art) => art != 'guardian')) {
        _art[kind] = await _loadImage('training_$kind.png');
      }
      assetError = null;
      assetsReady = true;
    } catch (_) {
      assetError = 'The field artwork could not be loaded.';
    }
    onAssetsChanged?.call();
  }

  Future<ui.Image> _loadImage(String name) async {
    if (images.containsKey(name)) {
      return images.fromCache(name);
    }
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
    final state = session.state;
    final limitX = state?.training == true
        ? 48.0 *
              (state!.tiles.keys.map((c) => c.x).reduce(math.max) -
                  state.tiles.keys.map((c) => c.x).reduce(math.min) +
                  2)
        : 400.0;
    final limitY = state?.training == true
        ? 48.0 *
              (state!.tiles.keys.map((c) => c.y).reduce(math.max) -
                  state.tiles.keys.map((c) => c.y).reduce(math.min) +
                  2)
        : 400.0;
    _pan = Offset(
      (_pan.dx + delta.dx).clamp(-limitX, limitX),
      (_pan.dy + delta.dy).clamp(-limitY, limitY),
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
    if (!reducedMotion && !session.suspended) {
      _ambient += dt;
    }
    _outcomeFlash = math.max(0, _outcomeFlash - dt);
    _progress = session.suspended || reducedMotion
        ? 1
        : math.min(1, _progress + dt / .24);
  }

  void _captureStep() {
    final state = session.state;
    final key = state == null ? '' : '${state.runId}:${state.revision}';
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
    if (state == null || size.x < 12 || size.y < 12 || _art.isEmpty) {
      return;
    }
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
          final edge = Direction.cardinals.any(
            (d) => state.tiles.containsKey(cell.toward(d)),
          );
          if (edge && (x * 17 + y * 7).abs() % 7 == 0) {
            _prop(
              canvas,
              'fern',
              rect.center.translate(0, s * .2),
              s * .9,
              s * 1.15,
            );
          }
          if (!state.training && edge && (x * 13 + y * 19).abs() % 13 == 3) {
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
    for (final entry in state.features.entries) {
      final rect = layout.rect(entry.key);
      if (!rect.inflate(s).overlaps(Offset.zero & Size(size.x, size.y))) {
        continue;
      }
      final base = entry.value.floor;
      if (base != null) {
        _feature(canvas, base, rect);
      }
      _feature(canvas, entry.value, rect);
      final gate = entry.value.gate;
      if (gate?.link != null) {
        final linked = layout.rect(gate!.link!).center;
        canvas.drawLine(
          rect.center,
          linked,
          Paint()
            ..color = atlasCopper.withAlpha(85)
            ..strokeWidth = 1,
        );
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
      final action = actor.intent.kind;
      if (action == ActionKind.windup ||
          action == ActionKind.charge ||
          action == ActionKind.sweep) {
        final charging = actor.behavior == Behavior.charger;
        final trace = charging
            ? chargePath(actor, state.tiles, state.actors, state.features)
            : null;
        final cells = charging
            ? [...trace!.cells, if (trace.contact != null) trace.contact!]
            : actorRay(actor, state.tiles, state.features);
        final color = charging ? atlasCopper : const Color(0xff237f91);
        for (final cell in cells) {
          final rect = layout.rect(cell).deflate(s * .1);
          canvas.drawRect(
            rect,
            Paint()
              ..color = color.withAlpha(action == ActionKind.windup ? 30 : 60),
          );
          _corners(
            canvas,
            rect,
            color,
            action == ActionKind.windup ? 1.5 : 2.5,
          );
          if (action != ActionKind.windup) {
            _hatch(canvas, rect, color.withAlpha(90));
          }
        }
        if (cells.isNotEmpty) {
          _arrow(
            canvas,
            layout.rect(actor.cell).center,
            layout.rect(cells.last).center,
            color,
            s * .04,
          );
        }
      }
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
        for (final entry in state.features.entries.where(
          (e) => e.value.movable && cells.contains(e.key),
        )) {
          final dest = entry.key.toward(p.direction!);
          final blocked = !canPushFeature(state, entry.key, p.direction!);
          final rect = layout.rect(dest).deflate(s * .1);
          _corners(canvas, rect, blocked ? atlasCopper : color, 2);
          if (blocked) {
            _hatch(canvas, rect, atlasCopper.withAlpha(180));
          }
        }
      }
    }
    final actors = <Actor>[...state.actors.values];
    if (_progress < 1 && _previous != null) {
      for (final a in _previous!.creatures) {
        if (!state.actors.containsKey(a.id)) {
          actors.add(a.copy(hp: 0));
        }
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
    if (_progress < 1 && _previous != null) {
      for (final actor in _previous!.creatures.where(
        (a) => a.intent.kind == ActionKind.sweep,
      )) {
        final current = state.actors[actor.id];
        // A displaced sentinel had its committed attack interrupted by Force.
        if (current != null && current.cell != actor.cell) {
          continue;
        }
        final cells = actorRay(actor, _previous!.tiles, _previous!.features);
        if (cells.isEmpty) {
          continue;
        }
        final color = const Color(0xff96e9e6)
            .withAlpha((220 * math.sin(_progress * math.pi)).round());
        canvas.drawLine(
          layout.rect(actor.cell).center,
          layout.rect(cells.last).center,
          Paint()
            ..color = color
            ..strokeWidth = s * .12
            ..strokeCap = StrokeCap.round,
        );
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
    if (image == null) {
      return;
    }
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

  void _feature(Canvas c, Feature feature, Rect r) {
    final s = r.width, center = r.center;
    final outline = Paint()
      ..color = atlasInk
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * .022;
    final foot = r.bottomCenter.translate(0, -s * .10);
    switch (feature.kind) {
      case FeatureKind.crate:
        _prop(c, 'crates', foot, s * .85, s * .87);
      case FeatureKind.stone:
        final block = Path()
          ..moveTo(r.left + s * .18, r.top + s * .30)
          ..lineTo(r.left + s * .64, r.top + s * .21)
          ..lineTo(r.left + s * .84, r.top + s * .39)
          ..lineTo(r.left + s * .79, r.top + s * .81)
          ..lineTo(r.left + s * .29, r.top + s * .89)
          ..lineTo(r.left + s * .14, r.top + s * .66)
          ..close();
        c.save();
        c.clipPath(block);
        _terrain(c, r, Terrain.wall, 0, 0);
        c.restore();
        c.drawPath(block, outline);
        c.drawPath(
          Path()
            ..moveTo(r.left + s * .18, r.top + s * .30)
            ..lineTo(r.left + s * .35, r.top + s * .47)
            ..lineTo(r.left + s * .84, r.top + s * .39),
          outline,
        );
        c.drawLine(
          Offset(r.left + s * .35, r.top + s * .47),
          Offset(r.left + s * .29, r.top + s * .89),
          outline,
        );
        c.drawCircle(
          center.translate(s * .04, s * .16),
          s * .07,
          Paint()..color = atlasCopper,
        );
      case FeatureKind.plate:
        final plate = Rect.fromCenter(
          center: center.translate(0, s * .12),
          width: s * .76,
          height: s * .58,
        );
        c.drawRRect(
          RRect.fromRectAndRadius(plate, Radius.circular(s * .08)),
          Paint()..color = const Color(0xff9e8860),
        );
        c.drawRRect(
          RRect.fromRectAndRadius(
            plate.deflate(s * .055),
            Radius.circular(s * .04),
          ),
          outline,
        );
        for (final point in [
          plate.topLeft,
          plate.topRight,
          plate.bottomLeft,
          plate.bottomRight,
        ]) {
          final inner = Offset.lerp(point, plate.center, .18)!;
          c.drawCircle(inner, s * .022, Paint()..color = atlasRaised);
        }
        c.drawPath(
          Path()
            ..moveTo(plate.center.dx - s * .12, plate.center.dy + s * .08)
            ..lineTo(plate.center.dx, plate.center.dy - s * .10)
            ..lineTo(plate.center.dx + s * .12, plate.center.dy + s * .08)
            ..close(),
          outline,
        );
      case FeatureKind.gate:
        for (final x in [r.left + s * .06, r.right - s * .20]) {
          final post = Rect.fromLTWH(x, r.top + s * .04, s * .14, s * .88);
          _terrain(c, post, Terrain.wall, 0, 0);
          c.drawRect(post, outline);
          c.drawRect(
            Rect.fromLTWH(x - s * .025, r.top + s * .04, s * .19, s * .09),
            Paint()..color = atlasCopper,
          );
        }
        if (!feature.open) {
          final gate = Rect.fromLTWH(
            r.left + s * .21,
            r.top + s * .13,
            s * .58,
            s * .72,
          );
          _terrain(c, gate, Terrain.wall, 0, 0);
          c.drawRect(gate, outline);
          for (final y in [.31, .67]) {
            c.drawLine(
              Offset(gate.left, r.top + s * y),
              Offset(gate.right, r.top + s * y),
              Paint()
                ..color = atlasCopper
                ..strokeWidth = s * .06,
            );
          }
          c.drawCircle(gate.center, s * .07, Paint()..color = atlasRaised);
        } else {
          _corners(c, r.deflate(s * .22), const Color(0xff237f91), s * .03);
        }
      case FeatureKind.spellDevice:
      case FeatureKind.summonDevice:
      case FeatureKind.materialDevice:
      case FeatureKind.studyDevice:
        final color = switch (feature.kind) {
          FeatureKind.summonDevice => const Color(0xff72569c),
          FeatureKind.materialDevice => atlasCopper,
          FeatureKind.studyDevice => atlasInk,
          _ => const Color(0xff237f91),
        };
        c.drawOval(
          Rect.fromCenter(
            center: foot.translate(0, -s * .03),
            width: s * .8,
            height: s * .24,
          ),
          Paint()..color = atlasInk.withAlpha(60),
        );
        _corners(c, r.deflate(s * .10), color.withAlpha(140), s * .018);
        _prop(c, 'bench', foot, s * .85, s * .74);
        final top = center.translate(0, -s * .27);
        if (feature.kind == FeatureKind.summonDevice) {
          final glow = reducedMotion ? .5 : .5 + math.sin(_ambient * 1.4) * .12;
          c.drawCircle(
            top,
            s * .33,
            Paint()
              ..shader = ui.Gradient.radial(top, s * .33, [
                color.withAlpha((100 * glow).round()),
                color.withAlpha(0),
              ]),
          );
          final diamond = Path()
            ..moveTo(top.dx, top.dy - s * .26)
            ..lineTo(top.dx + s * .14, top.dy)
            ..lineTo(top.dx, top.dy + s * .21)
            ..lineTo(top.dx - s * .14, top.dy)
            ..close();
          c.drawPath(
            diamond,
            Paint()
              ..shader = ui.Gradient.linear(
                top - Offset(s * .14, 0),
                top + Offset(s * .14, 0),
                [atlasRaised, color],
              ),
          );
          c.drawPath(diamond, outline);
          c.drawOval(
            Rect.fromCenter(center: top, width: s * .48, height: s * .15),
            Paint()
              ..color = atlasCopper
              ..style = PaintingStyle.stroke
              ..strokeWidth = s * .024,
          );
        } else if (feature.kind == FeatureKind.materialDevice) {
          final cabinet = Rect.fromCenter(
            center: top.translate(0, s * .06),
            width: s * .55,
            height: s * .52,
          );
          c.drawRRect(
            RRect.fromRectAndRadius(cabinet, Radius.circular(s * .03)),
            Paint()..color = const Color(0xffa67b45),
          );
          c.drawRRect(
            RRect.fromRectAndRadius(cabinet, Radius.circular(s * .03)),
            outline,
          );
          for (var row = 0; row < 3; row++) {
            final drawer = Rect.fromLTWH(
              cabinet.left + s * .05,
              cabinet.top + s * (.045 + row * .15),
              cabinet.width - s * .10,
              s * .12,
            );
            c.drawRect(drawer, outline);
            c.drawCircle(drawer.center, s * .018, Paint()..color = atlasRaised);
          }
        } else {
          if (feature.kind == FeatureKind.studyDevice) {
            for (var i = 0; i < 3; i++) {
              final book = Rect.fromCenter(
                center: top.translate(
                  -s * .04 + i * s * .025,
                  s * (.10 - i * .045),
                ),
                width: s * .58,
                height: s * .09,
              );
              c.drawRect(
                book,
                Paint()
                  ..color = i.isEven ? const Color(0xff57664b) : atlasCopper,
              );
              c.drawRect(book, outline);
            }
          }
          final book = Path()
            ..moveTo(top.dx - s * .32, top.dy - s * .14)
            ..quadraticBezierTo(
              top.dx - s * .12,
              top.dy - s * .19,
              top.dx,
              top.dy - s * .08,
            )
            ..quadraticBezierTo(
              top.dx + s * .12,
              top.dy - s * .19,
              top.dx + s * .32,
              top.dy - s * .14,
            )
            ..lineTo(top.dx + s * .29, top.dy + s * .12)
            ..quadraticBezierTo(
              top.dx + s * .12,
              top.dy + s * .04,
              top.dx,
              top.dy + s * .14,
            )
            ..quadraticBezierTo(
              top.dx - s * .12,
              top.dy + s * .04,
              top.dx - s * .29,
              top.dy + s * .12,
            )
            ..close();
          c.drawPath(book, Paint()..color = atlasPaper);
          c.drawPath(book, outline);
          c.drawLine(
            top.translate(0, -s * .08),
            top.translate(0, s * .14),
            outline,
          );
          for (var i = 0; i < 3; i++) {
            c.drawLine(
              top.translate(-s * .24, s * (-.055 + i * .045)),
              top.translate(-s * .07, s * (-.035 + i * .045)),
              Paint()
                ..color = color.withAlpha(180)
                ..strokeWidth = s * .013,
            );
          }
          c.drawCircle(
            top.translate(s * .15, s * .015),
            s * .07,
            Paint()
              ..color = color
              ..style = PaintingStyle.stroke
              ..strokeWidth = s * .019,
          );
        }
    }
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
    final content = a.behavior.definition;
    final cutout = content != null && content.art != 'guardian';
    final image = cutout
        ? _art[content.art]
        : _art['${hero ? 'researcher' : 'guardian'}_${direction.artFacing.name}'];
    if (image == null) {
      return;
    }
    final dead = a.hp <= 0;
    final hit = before != null && a.hp < before.hp && _progress < 1;
    final casting =
        _progress < 1 &&
        ((hero && _action?.kind == ActionKind.cast) ||
            (!hero &&
                const [
                  ActionKind.strike,
                  ActionKind.charge,
                  ActionKind.sweep,
                ].contains(before?.intent.kind)));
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
    final h =
            s *
            (hero
                ? 1.56
                : cutout
                ? 1.26
                : 1.52),
        idle = reducedMotion
            ? 0
            : math.sin(_ambient * (hero ? 1.6 : 1.0) + a.cell.x) * s * .006;
    var rect = Rect.fromLTWH(
      foot.dx - h / 2,
      foot.dy - h + s * .09 + idle,
      h,
      h,
    );
    if (cutout) {
      final w = math.min(s * 1.12, h * image.width / image.height);
      final height = w * image.height / image.width;
      final hop = moving && _progress < 1 && !reducedMotion
          ? math.sin(_progress * math.pi) * s * .08
          : 0.0;
      rect = Rect.fromLTWH(
        foot.dx - w / 2,
        foot.dy - height + idle - hop,
        w,
        height,
      );
    }
    c.save();
    if (cutout) {
      if (direction.artFacing == Direction.west) {
        c.translate(position.dx * 2, 0);
        c.scale(-1, 1);
      }
      if ((hit || casting) && !reducedMotion) {
        c.translate(position.dx, foot.dy);
        c.rotate(math.sin(_progress * math.pi) * (hit ? -.08 : .06));
        c.translate(-position.dx, -foot.dy);
      }
    }
    c.drawImageRect(
      image,
      cutout
          ? Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble())
          : Rect.fromLTWH(frame * 192.0, row * 192.0, 192, 192),
      rect,
      Paint()
        ..filterQuality = FilterQuality.medium
        ..color = Colors.white.withAlpha(
          dead && _progress < 1 ? (255 * (1 - _progress * .8)).round() : 255,
        ),
    );
    c.restore();
    if (!hero && a.hp > 0) {
      final bar = Rect.fromCenter(
        center: Offset(foot.dx, cutout ? rect.top - s * .08 : foot.dy - h * .9),
        width: s * .42,
        height: 3,
      );
      c.drawRect(bar, Paint()..color = atlasInk.withAlpha(130));
      c.drawRect(
        Rect.fromLTWH(
          bar.left,
          bar.top,
          bar.width * (a.hp / (content?.health ?? 3)).clamp(0, 1),
          bar.height,
        ),
        Paint()..color = atlasCopper,
      );
      if (a.intent.kind == ActionKind.windup ||
          a.intent.kind == ActionKind.charge ||
          a.intent.kind == ActionKind.sweep ||
          a.intent.kind == ActionKind.recover ||
          (a.behavior == Behavior.territorial && a.phase == 0)) {
        final label = switch (a.intent.kind) {
          ActionKind.windup => 'WINDUP',
          ActionKind.charge => 'CHARGE',
          ActionKind.sweep => 'RAY',
          ActionKind.recover => 'RECOVER',
          _ => 'GUARD',
        };
        final painter = TextPainter(
          text: TextSpan(
            text: label,
            style: TextStyle(
              fontFamily: 'SourceSans3',
              fontSize: math.max(9, s * .17),
              fontWeight: FontWeight.w700,
              color: atlasRaised,
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        final point = Offset(
          bar.center.dx - painter.width / 2,
          bar.top - painter.height - s * .03,
        );
        c.drawRRect(
          RRect.fromRectAndRadius(
            (point & painter.size).inflate(2),
            const Radius.circular(2),
          ),
          Paint()..color = atlasInk.withAlpha(230),
        );
        painter.paint(c, point);
        painter.dispose();
      } else if (a.behavior == Behavior.walker) {
        _arrow(
          c,
          foot.translate(-s * .18, s * .07),
          foot.translate(s * .20, s * .07),
          atlasCopper,
          s * .03,
        );
      }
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
    if (delta.distance < 1) {
      return;
    }
    final unit = delta / delta.distance,
        side = Offset(-unit.dy, unit.dx),
        tip = b - unit * 7;
    c.drawLine(a + unit * 14, tip, paint);
    c.drawLine(tip, tip - unit * 7 + side * 5, paint);
    c.drawLine(tip, tip - unit * 7 - side * 5, paint);
  }
}
