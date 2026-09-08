import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../game/laboratory.dart' show Cell, Direction;
import '../location_framework/conservatory_renderer.dart';
import '../location_framework/conservatory_tiles.dart';
import 'campaign_content.dart';
import 'campaign_model.dart';
import 'campaign_session.dart';

/// Camera coordinates never enter the campaign save or perception rules.
class GlasshouseCamera {
  Size size = const Size(390, 844);
  Offset player = Offset.zero;
  Offset? manualCenter;
  double zoom = 1;
  double get cellSize => 48 * zoom;
  // Center in the playable area between the fixed HUD and thumb controls.
  Offset get anchor => Offset(size.width / 2, (size.height - 120) / 2);
  Offset get center => manualCenter ?? player;
  Offset get origin => anchor - center * cellSize;
  Offset worldAt(Offset screen) => (screen - origin) / cellSize;
  Offset screenAt(Offset world) => origin + world * cellSize;
  Cell cellAt(Offset screen) {
    final p = worldAt(screen);
    return Cell(p.dx.floor(), p.dy.floor());
  }

  void follow() => manualCenter = null;
  void pan(Offset delta) => manualCenter = center - delta / cellSize;
  void zoomAt(double value, Offset focal) {
    final before = worldAt(focal);
    zoom = value.clamp(.75, 1.75);
    manualCenter = before - (focal - anchor) / cellSize;
  }
}

class GlasshouseGame extends FlameGame {
  GlasshouseGame(this.session) {
    session.addListener(_changed);
    _changed();
  }
  final CampaignSession session;
  final view = GlasshouseCamera();
  final Map<String, ui.Image> _art = {};
  ConservatoryTileKit? _kit;
  ui.Picture? _ground;
  CampaignState? _previous, _current;
  CampaignPreview? preview;
  CampaignCommand? command;
  Cell? inspected;
  bool reducedMotion = false;
  bool assetsReady = false;
  bool _released = false;
  String? assetError;
  VoidCallback? onReady;
  double _elapsed = 1;
  Direction _facing = Direction.south;
  static Offset point(Cell c) => Offset(c.x + .5, c.y + .5);

  void _changed() {
    final next = session.state;
    if (next == null || identical(next, _current)) return;
    _previous = _current;
    _current = next;
    if (_previous?.site == next.site && _previous!.player != next.player) {
      final old = _previous!.player;
      _facing = next.player.x != old.x
          ? next.player.x > old.x
                ? Direction.east
                : Direction.west
          : next.player.y > old.y
          ? Direction.south
          : Direction.north;
      _elapsed = 0;
    }
    view.player = point(next.player);
  }

  @override
  Future<void> onLoad() async => loadArt();

  Future<void> loadArt() async {
    try {
      _kit ??= await ConservatoryTileKit.load();
      if (_released) {
        _kit?.atlas.dispose();
        return;
      }
      for (final name in [
        'researcher_north_motion',
        'researcher_south_motion',
        'researcher_east_motion',
        'researcher_west_motion',
        'glasshouse_warden',
        'glasshouse_sentinel',
        'mera',
        'glasshouse_valve',
        'glasshouse_basin',
        'glasshouse_record',
        'entrance',
        'ground',
        'glasshouse_roof',
        'wall',
        'specimen',
        'fuel',
        'spent',
      ]) {
        if (_art.containsKey(name)) continue;
        final data = await rootBundle.load('assets/images/$name.png');
        final codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
        final image = (await codec.getNextFrame()).image;
        codec.dispose();
        if (_released) {
          image.dispose();
          return;
        }
        _art[name] = image;
      }
      final layers = session.pack!.locations[CampaignSiteId.glasshouse]!.layers;
      final painter = ConservatoryPainter(
        layers: layers,
        kit: _kit!,
        view: ConservatoryView.finalView,
        groundOnly: true,
        gameplayGround: _art['ground'],
        gameplayWall: _art['wall'],
      );
      final recorder = ui.PictureRecorder();
      painter.paint(
        Canvas(recorder),
        Size(layers.location.columns * 32, layers.location.rows * 32),
      );
      _ground?.dispose();
      _ground = recorder.endRecording();
      assetError = null;
      assetsReady = true;
    } catch (_) {
      assetError =
          'The field artwork could not load. Retry or open the journal.';
    }
    if (!_released) onReady?.call();
  }

  @override
  void onGameResize(Vector2 size) {
    super.onGameResize(size);
    view.size = Size(size.x, size.y);
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (session.suspended) return;
    _elapsed = math.min(1, _elapsed + dt / .16);
    final state = _current;
    if (state != null) {
      view.player = _previous?.site == state.site && !reducedMotion
          ? Offset.lerp(
              point(_previous!.player),
              point(state.player),
              Curves.easeOut.transform(_elapsed),
            )!
          : point(state.player);
    }
  }

  Cell hitCell(Offset screen) {
    final state = _current!;
    final visible = CampaignRules.visibleCells(state, session.pack!);
    final world = view.worldAt(screen) * 32;
    final hits = <(Cell, Rect)>[];
    for (final actor in state.actors.values.where(
      (a) => a.alive && a.site == state.site && visible.contains(a.cell),
    )) {
      final p = point(actor.cell) * 32;
      final halfWidth = actor.id == 'warden' ? 29.0 : 15.0;
      hits.add((
        actor.cell,
        Rect.fromLTWH(p.dx - halfWidth, p.dy - 48, halfWidth * 2, 60),
      ));
    }
    for (final p in session.pack!.locations[state.site]!.points.values.where(
      (p) =>
          visible.contains(p.cell) &&
          pointPresent(state, p) &&
          !['researcher', 'inhabitant', 'sentinel'].contains(p.kind),
    )) {
      final center = point(p.cell) * 32;
      hits.add((p.cell, Rect.fromLTWH(center.dx - 17, center.dy - 24, 34, 36)));
    }
    hits.sort((a, b) => b.$1.y.compareTo(a.$1.y));
    for (final hit in hits) {
      if (hit.$2.contains(world)) return hit.$1;
    }
    return view.cellAt(screen);
  }

  @override
  Color backgroundColor() => const Color(0xff283e35);

  @override
  void render(Canvas canvas) {
    super.render(canvas);
    final state = _current;
    if (!assetsReady ||
        state == null ||
        state.site != CampaignSiteId.glasshouse) {
      return;
    }
    final pack = session.pack!;
    final location = pack.locations[state.site]!;
    final visible = CampaignRules.visibleCells(state, pack);
    final seen = state.seenCells[state.site.name] ?? <Cell>{};
    final origin = view.origin;
    canvas.save();
    canvas.translate(origin.dx, origin.dy);
    canvas.scale(view.cellSize / 32);
    canvas.drawPicture(_ground!);
    final painter = ConservatoryPainter(
      layers: location.layers,
      kit: _kit!,
      view: ConservatoryView.finalView,
      groundOnly: true,
      gameplayGround: _art['ground'],
      gameplayWall: _art['wall'],
    );
    // Knowledge masking covers architecture as well as props. Panning never
    // exposes unseen cells or a remembered actor as a current target.
    final left = view.worldAt(Offset.zero).dx.floor() - 1;
    final top = view.worldAt(Offset.zero).dy.floor() - 1;
    final right =
        view.worldAt(Offset(view.size.width, view.size.height)).dx.ceil() + 1;
    final bottom =
        view.worldAt(Offset(view.size.width, view.size.height)).dy.ceil() + 1;
    for (var y = top; y <= bottom; y++) {
      for (var x = left; x <= right; x++) {
        final c = Cell(x, y);
        if (visible.contains(c)) continue;
        final r = Rect.fromLTWH(x * 32, y * 32, 32.1, 32.1);
        if (seen.contains(c)) {
          canvas.drawRect(r, Paint()..color = const Color(0x88283e35));
        } else {
          // Opaque overhead glazing carries no hidden terrain or actor data.
          // Its eight-cell material repeat stays anchored while the camera pans.
          final roof = _art['glasshouse_roof']!;
          final sx = roof.width / 8, sy = roof.height / 8;
          canvas.drawImageRect(
            roof,
            Rect.fromLTWH((x % 8) * sx, (y % 8) * sy, sx, sy),
            r,
            Paint()..filterQuality = FilterQuality.medium,
          );
          canvas.drawRect(r, Paint()..color = const Color(0x80283e35));
        }
      }
    }
    for (final cell in visible) {
      final r = Rect.fromLTWH(cell.x * 32, cell.y * 32, 32, 32);
      for (final direction in Direction.cardinals) {
        if (visible.contains(cell.toward(direction))) continue;
        final (from, to) = switch (direction) {
          Direction.north => (r.topCenter, r.bottomCenter),
          Direction.south => (r.bottomCenter, r.topCenter),
          Direction.west => (r.centerLeft, r.centerRight),
          _ => (r.centerRight, r.centerLeft),
        };
        canvas.drawRect(
          r,
          Paint()
            ..shader = ui.Gradient.linear(
              from,
              to,
              [const Color(0xff283e35), const Color(0x00283e35)],
              [0, .85],
            ),
        );
      }
    }
    if (inspected != null && visible.contains(inspected)) {
      _cue(canvas, inspected!, const Color(0xffe7cf99), dashed: true);
    }
    if (command?.kind == 'move' && preview?.valid == true) {
      _cue(canvas, command!.target!, const Color(0xffc4f2de));
    }
    for (final actor in state.actors.values.where(
      (a) => a.alive && a.site == state.site && visible.contains(a.cell),
    )) {
      final intent = state.intentions[actor.id];
      if (intent == null || ['wait', 'channel'].contains(intent.kind)) continue;
      _cue(
        canvas,
        intent.target,
        intent.kind == 'warning'
            ? const Color(0xfff1c878)
            : const Color(0xffe48263),
        dashed: true,
      );
    }
    final rows = location.layers.location.rows;
    for (var y = 0; y < rows; y++) {
      if (location.construction.exit.y == y &&
          visible.contains(location.construction.exit)) {
        _sprite(canvas, 'entrance', point(location.construction.exit) * 32, 32);
        _label(
          canvas,
          point(location.construction.exit) * 32 + const Offset(0, -26),
          'REFUGE',
          const Color(0xffe9dcac),
        );
      }

      // Ground effects belong beneath the feet of actors and objects.
      for (final p in location.points.values.where((p) => p.cell.y == y)) {
        if (!visible.contains(p.cell) || !pointPresent(state, p)) continue;
        if (p.kind == 'water') _basin(canvas, p, state);
      }
      for (final p in location.points.values.where((p) => p.cell.y == y)) {
        if (!visible.contains(p.cell) || !pointPresent(state, p)) continue;
        _object(canvas, p, state);
      }
      for (final actor in state.actors.values.where(
        (a) =>
            a.alive &&
            a.site == state.site &&
            a.cell.y == y &&
            visible.contains(a.cell),
      )) {
        final position = point(actor.cell) * 32;
        if (actor.kind == 'sentinel') {
          _sprite(canvas, 'glasshouse_sentinel', position, 61);
        } else if (actor.id == 'mera') {
          _sprite(canvas, 'mera', position, 57);
        } else {
          _sprite(canvas, 'glasshouse_warden', position, 57);
        }
      }
      if (state.player.y == y) {
        _sheet(
          canvas,
          'researcher_${_facing.name}_motion',
          view.player * 32,
          61,
          _elapsed < 1 && !reducedMotion,
        );
      }
      painter.paintForegroundRow(canvas, y, known: visible.union(seen));
    }
    if (state.sigilSite == state.site &&
        state.sigilCell != null &&
        visible.contains(state.sigilCell)) {
      _cue(
        canvas,
        state.sigilCell!,
        effectColor(state.sigilEffect!),
        dashed: true,
      );
      _label(
        canvas,
        point(state.sigilCell!) * 32 + const Offset(0, -15),
        'SIGIL',
        effectColor(state.sigilEffect!),
      );
    }
    for (final actor in state.actors.values.where(
      (a) => a.alive && a.site == state.site && visible.contains(a.cell),
    )) {
      if (actor.shield > 0) _ward(canvas, point(actor.cell) * 32, actor.shield);
    }
    if (state.shield > 0) _ward(canvas, view.player * 32, state.shield);
    if (command?.kind == 'cast' && preview?.valid == true) {
      final recipe = campaignRecipes[command!.detail]!;
      final color = effectColor(recipe.effect);
      for (final c in preview!.cells.where(visible.contains)) {
        final r = Rect.fromLTWH(c.x * 32 + 2, c.y * 32 + 2, 28, 28);
        canvas.drawRRect(
          RRect.fromRectAndRadius(r, const Radius.circular(5)),
          Paint()..color = color.withAlpha(45),
        );
        _cue(canvas, c, color, dashed: true);
        // An outlined elemental mark denotes a forecast, never an active hazard.
        _label(canvas, point(c) * 32 + const Offset(0, -26), 'PREVIEW', color);
      }
    }
    canvas.restore();
  }

  static Color effectColor(String effect) => switch (effect) {
    'heat' || 'gentleHeat' => const Color(0xffedb18b),
    'cold' => const Color(0xffa1ded9),
    'guard' => const Color(0xffcde5aa),
    _ => const Color(0xffc8b0ea),
  };

  static bool pointPresent(CampaignState s, BoundPoint p) {
    if (p.id == 'nursery-specimen') return s.nurseryHp > 0;
    if (p.kind == 'water') {
      final nursery = s.waterAllocation == 'leftOnly'
          ? 2
          : s.waterAllocation == 'split'
          ? 1
          : 0;
      final count = p.id.contains('nursery') ? nursery : 2 - nursery;
      return p.id.endsWith('0') ? count > 0 : count > 1;
    }
    return true;
  }

  void _shadow(Canvas c, Offset p, double width) => c.drawOval(
    Rect.fromCenter(center: p + const Offset(0, 9), width: width, height: 8),
    Paint()..color = const Color(0x46233028),
  );

  void _sheet(Canvas c, String name, Offset p, double height, bool moving) {
    final image = _art[name]!;
    _shadow(c, p, 21);
    final frame = moving ? math.min(7, (_elapsed * 7).floor()) : 0;
    c.drawImageRect(
      image,
      Rect.fromLTWH(frame * 192.0, moving ? 192 : 0, 192, 192),
      Rect.fromLTWH(p.dx - height / 2, p.dy - height + 13, height, height),
      Paint()..filterQuality = FilterQuality.medium,
    );
  }

  void _sprite(Canvas c, String name, Offset p, double height) {
    final image = _art[name]!;
    final width = height * image.width / image.height;
    _shadow(c, p, 24);
    c.drawImageRect(
      image,
      Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
      Rect.fromLTWH(p.dx - width / 2, p.dy - height + 10, width, height),
      Paint()..filterQuality = FilterQuality.medium,
    );
  }

  void _object(Canvas c, BoundPoint p, CampaignState s) {
    final at = point(p.cell) * 32;
    switch (p.kind) {
      case 'researcher':
      case 'inhabitant':
      case 'sentinel':
      case 'water':
        return;
      case 'specimen':
        _sprite(c, 'specimen', at, 37);
        if (s.nurseryShield > 0) _ward(c, at, s.nurseryShield);
        return;
      case 'timber':
        _sprite(c, s.timberSpent ? 'spent' : 'fuel', at, 32);
        if (s.timberBurning) {
          for (var i = 0; i < 3; i++) {
            final x = at.dx + (i - 1) * 7;
            final flame = Path()
              ..moveTo(x - 5, at.dy + 4)
              ..quadraticBezierTo(x - 8, at.dy - 7, x + 2, at.dy - 22)
              ..quadraticBezierTo(x, at.dy - 9, x + 6, at.dy - 6)
              ..quadraticBezierTo(x + 9, at.dy + 3, x - 5, at.dy + 4);
            c.drawPath(flame, Paint()..color = const Color(0xeef6a35a));
          }
        }
        return;
    }
    _sprite(
      c,
      p.id == 'spring-valve' ? 'glasshouse_valve' : 'glasshouse_record',
      at,
      p.id == 'spring-valve' ? 34 : 30,
    );
  }

  void _basin(Canvas c, BoundPoint p, CampaignState s) {
    final at = point(p.cell) * 32;
    _sprite(c, 'glasshouse_basin', at, 25);
    if (s.frozenWater.contains(p.id)) {
      final r = Rect.fromCenter(
        center: at + const Offset(0, -5),
        width: 24,
        height: 12,
      );
      c.drawRRect(
        RRect.fromRectAndRadius(r, const Radius.circular(4)),
        Paint()..color = const Color(0xe5c4eeeb),
      );
      c.drawLine(
        r.topLeft + const Offset(5, 2),
        r.bottomRight - const Offset(5, 2),
        Paint()
          ..color = const Color(0xfff1fff8)
          ..strokeWidth = 1.5,
      );
      _label(c, at + const Offset(0, -22), 'ICE', const Color(0xffbce5e0));
    }
  }

  void _ward(Canvas c, Offset at, int shield) {
    c.drawOval(
      Rect.fromCenter(center: at + const Offset(0, -14), width: 32, height: 46),
      Paint()..color = const Color(0x357ed5b5),
    );
    c.drawArc(
      Rect.fromCenter(center: at + const Offset(0, -14), width: 32, height: 46),
      3.4,
      2.8,
      false,
      Paint()
        ..color = const Color(0xffb6ead0)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );
    _label(
      c,
      at + const Offset(0, -44),
      'WARD $shield',
      const Color(0xffb6ead0),
    );
  }

  void _cue(Canvas c, Cell cell, Color color, {bool dashed = false}) {
    final r = Rect.fromCenter(
      center: point(cell) * 32 + const Offset(0, 6),
      width: 25,
      height: 12,
    );
    final pen = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8;
    if (dashed) {
      for (var i = 0; i < 4; i++) {
        c.drawArc(r, i * math.pi / 2, .8, false, pen);
      }
    } else {
      c.drawOval(r, pen);
    }
  }

  void _label(Canvas c, Offset p, String text, Color color) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          fontFamily: 'SourceSans3',
          fontSize: 8,
          fontWeight: FontWeight.bold,
          color: color,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    final r = Rect.fromCenter(
      center: p,
      width: tp.width + 8,
      height: tp.height + 4,
    );
    c.drawRRect(
      RRect.fromRectAndRadius(r, const Radius.circular(2)),
      Paint()..color = const Color(0xed19372e),
    );
    tp.paint(c, r.topLeft + const Offset(4, 2));
  }

  void release() {
    _released = true;
    onReady = null;
    session.removeListener(_changed);
    _ground?.dispose();
    _kit?.atlas.dispose();
    for (final image in _art.values) {
      image.dispose();
    }
  }
}
