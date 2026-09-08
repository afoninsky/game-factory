import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'campaign_content.dart';
import 'campaign_model.dart';
import 'campaign_session.dart';
import '../location_presentation/production.dart';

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

class CampaignLocationGame extends FlameGame {
  CampaignLocationGame(this.session) : site = session.state!.site {
    session.addListener(_changed);
    _changed();
  }
  final CampaignSession session;
  final CampaignSiteId site;
  late final biome = productionBiomes.require(switch (site) {
    CampaignSiteId.refuge => 'field-refuge',
    CampaignSiteId.glasshouse => 'buried-glasshouse',
    CampaignSiteId.serviceCourt => 'breached-service-court',
  });
  final view = GlasshouseCamera();
  final Map<String, ui.Image> _art = {};
  LocationRenderer? _environment;
  final environmentStage =
      switch (Uri.base.queryParameters['glasshouse-stage']) {
        'base' => SceneStage.base,
        'architecture' => SceneStage.architecture,
        _ => SceneStage.complete,
      };
  bool get diagnosticEnvironment =>
      site == CampaignSiteId.glasshouse &&
      environmentStage != SceneStage.complete;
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
      final locationArt = switch (site) {
        CampaignSiteId.refuge => const [
          'bench',
          'crates',
          'seamless_study/archive_station',
        ],
        CampaignSiteId.glasshouse => const [
          'glasshouse_warden',
          'glasshouse_sentinel',
          'mera',
          'glasshouse_valve',
          'glasshouse_basin',
          'glasshouse_record',
          'specimen',
          'fuel',
          'spent',
        ],
        CampaignSiteId.serviceCourt => const [
          'researcher_south',
          'guardian_south',
          'glasshouse_sentinel',
          'glasshouse_warden',
          'glasshouse_record',
          'crates',
          'briar',
          'seamless_study/lectern',
          'seamless_study/service_station',
          'seamless_study/copper_pipe_cluster',
        ],
      };
      for (final name in <String>{
        'researcher_north_motion',
        'researcher_south_motion',
        'researcher_east_motion',
        'researcher_west_motion',
        'entrance',
        ...locationArt,
        ...biome.assets.keys,
      }) {
        if (_art.containsKey(name)) continue;
        final data = await rootBundle.load(
          biome.assets[name]?.path ?? 'assets/images/$name.png',
        );
        final codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
        final image = (await codec.getNextFrame()).image;
        codec.dispose();
        if (_released) {
          image.dispose();
          return;
        }
        _art[name] = image;
      }
      final location = session.pack!.locations[site]!;
      _environment?.dispose();
      _environment = createCampaignLocationPresentation(
        biomeId: biome.id,
        layers: location.layers,
        images: _art,
        objectFootprints: {
          for (final p in location.points.values) p.id: {p.cell},
        },
      );
      assetError = null;
      assetsReady = true;
    } catch (error, stack) {
      debugPrint('Campaign location artwork failed for ${site.name}: $error');
      debugPrintStack(stackTrace: stack);
      assetError =
          'The location artwork could not load. Retry or open the journal.';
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
      final center = _environment!.plan.objects[p.id]!.anchor;
      hits.add((p.cell, Rect.fromLTWH(center.dx - 17, center.dy - 24, 34, 36)));
    }
    hits.sort((a, b) => b.$1.y.compareTo(a.$1.y));
    for (final hit in hits) {
      if (hit.$2.contains(world)) return hit.$1;
    }
    return view.cellAt(screen);
  }

  @override
  Color backgroundColor() => switch (site) {
    CampaignSiteId.refuge => const Color(0xff344234),
    CampaignSiteId.glasshouse => const Color(0xff283e35),
    CampaignSiteId.serviceCourt => const Color(0xff273438),
  };

  @override
  void render(Canvas canvas) {
    super.render(canvas);
    final state = _current;
    if (!assetsReady || state == null || state.site != site) {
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
    _environment!.updateKnowledge(visible, seen);
    _environment!.paint(canvas, environmentStage);
    if (diagnosticEnvironment) {
      canvas.restore();
      return;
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
    final content = <SceneContent>[
      SceneContent(
        supports: [location.construction.exit],
        draw: (c) {
          _sprite(c, 'entrance', point(location.construction.exit) * 32, 32);
          _label(
            c,
            point(location.construction.exit) * 32 + const Offset(0, -26),
            site == CampaignSiteId.refuge ? 'FIELD GATE' : 'REFUGE',
            const Color(0xffe9dcac),
          );
        },
      ),
      for (final p in location.points.values)
        if (pointPresent(state, p) && p.kind == 'water')
          SceneContent(supports: [p.cell], draw: (c) => _basin(c, p, state)),
      for (final p in location.points.values)
        if (pointPresent(state, p))
          SceneContent(supports: [p.cell], draw: (c) => _object(c, p, state)),
      for (final actor in state.actors.values)
        if (actor.alive && actor.site == state.site)
          SceneContent(
            supports: [actor.cell],
            draw: (c) {
              _sprite(
                c,
                switch (actor.id) {
                  'mera' => 'mera',
                  'sile' => 'researcher_south',
                  'porter' => 'guardian_south',
                  _ when actor.kind == 'sentinel' => 'glasshouse_sentinel',
                  _ => 'glasshouse_warden',
                },
                point(actor.cell) * 32,
                actor.kind == 'sentinel' ? 61 : 57,
              );
            },
          ),
      SceneContent(
        supports: [state.player],
        draw: (c) => _sheet(
          c,
          'researcher_${_facing.name}_motion',
          view.player * 32,
          61,
          _elapsed < 1 && !reducedMotion,
        ),
      ),
    ];
    _environment!.paintContent(canvas, content);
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
    final at = _environment!.plan.objects[p.id]!.anchor;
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
    final siteObject = switch (p.id) {
      'archive' => ('seamless_study/archive_station', 42.0),
      'workbench' => ('bench', 38.0),
      'recovery-cot' => ('crates', 32.0),
      'service-gate' => ('seamless_study/service_station', 48.0),
      'fragile-paper' || 'court-history' => ('seamless_study/lectern', 34.0),
      'root-patch' => ('briar', 35.0),
      'weight' || 'weight-target' => ('crates', 30.0),
      'contrast-marker' => ('seamless_study/copper_pipe_cluster', 34.0),
      _ => null,
    };
    if (siteObject != null) {
      _sprite(c, siteObject.$1, at, siteObject.$2);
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
    final at = _environment!.plan.objects[p.id]!.anchor;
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
    _environment?.dispose();
    for (final image in _art.values) {
      image.dispose();
    }
  }
}
