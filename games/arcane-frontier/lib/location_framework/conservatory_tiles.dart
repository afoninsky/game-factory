import 'dart:ui' as ui;

import 'package:flutter/services.dart';

import 'grid_location.dart';

/// A real RGBA atlas of one-cell tiles. Source paintings are materials and small
/// botanical sprites; none describes a room or decides a gameplay footprint.
class ConservatoryTileKit {
  ConservatoryTileKit._(this.atlas, this.slots, this.manifest);
  static const pixels = 64.0;
  static const columns = 16;
  final ui.Image atlas;
  final Map<String, ui.Rect> slots;
  final Map<String, Object> manifest;

  static Future<ui.Image> _load(String name) async {
    final data = await rootBundle.load(
      'assets/images/conservatory_tiles/$name.png',
    );
    final codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
    final frame = await codec.getNextFrame();
    codec.dispose();
    return frame.image;
  }

  static Future<ConservatoryTileKit> load() async {
    final images = await Future.wait([
      _load('floor-material'),
      _load('wall-material'),
      _load('plant-rosette'),
      _load('workstation'),
    ]);
    final plantSource = await _opaqueBounds(images[2]);
    final recorder = ui.PictureRecorder();
    final canvas = ui.Canvas(recorder);
    final slots = <String, ui.Rect>{};
    final records = <Map<String, Object>>[];
    void add(
      String id,
      void Function(ui.Canvas) paint, {
      int? mask,
      String? profile,
      int? variant,
    }) {
      final i = slots.length;
      final rect = ui.Rect.fromLTWH(
        (i % columns) * pixels,
        (i ~/ columns) * pixels,
        pixels,
        pixels,
      );
      slots[id] = rect;
      canvas.save();
      canvas.translate(rect.left, rect.top);
      canvas.clipRect(const ui.Rect.fromLTWH(0, 0, pixels, pixels));
      paint(canvas);
      canvas.restore();
      records.add({
        'id': id,
        'rect': [rect.left, rect.top, pixels, pixels],
        'footprint': [1, 1],
        'mask': ?mask,
        'profile': ?profile,
        'variant': ?variant,
        if (profile != null && TileProfile.values.any((p) => p.name == profile))
          'port': TilePort.forProfile(TileProfile.values.byName(profile))
              .toJson(),
        if (profile == 'conservatory-trellis')
          'ports': [
            for (final direction in Direction.cardinals)
              if ((mask ?? 0) & directionBit(direction) != 0)
                for (final section in [
                  ('conservatory-trellis', .10, .5),
                  ('conservatory-glazing-rail', .05, .1875),
                  ('conservatory-glazing-rail', .05, .8125),
                  ('conservatory-glass', .625, .5),
                ])
                  {
                    'direction': direction.name,
                    'profile': section.$1,
                    'width': section.$2,
                    'edgeOffset': section.$3,
                  },
          ],
      });
    }

    for (var phase = 0; phase < 64; phase++) {
      add('floor/$phase', (c) => _floor(c, images[0], phase), profile: 'floor');
    }
    for (var mask = 0; mask < 16; mask++) {
      for (var phase = 0; phase < 4; phase++) {
        for (var variant = 0; variant < 2; variant++) {
          add(
            'wall/$mask/$phase/$variant',
            (c) => _wall(c, images[1], mask, phase, variant),
            mask: mask,
            profile: 'wall',
            variant: variant,
          );
        }
      }
      for (var variant = 0; variant < 2; variant++) {
        add(
          'pipe/$mask/$variant',
          (c) => _service(c, mask, true, variant),
          mask: mask,
          profile: 'pipe',
          variant: variant,
        );
        add(
          'root/$mask/$variant',
          (c) => _service(c, mask, false, variant),
          mask: mask,
          profile: 'root',
          variant: variant,
        );
      }
      for (var variant = 0; variant < 3; variant++) {
        add(
          'trellis/$mask/$variant',
          (c) => _trellis(c, mask, variant),
          mask: mask,
          profile: 'conservatory-trellis',
          variant: variant,
        );
      }
    }
    for (var v = 0; v < 3; v++) {
      add(
        'plant/$v',
        (c) => _plant(c, images[2], plantSource, v, false),
        variant: v,
      );
      add(
        'planter/$v',
        (c) => _plant(c, images[2], plantSource, v, true),
        variant: v,
      );
      add('soil/$v', (c) => _soil(c, images[1], v), variant: v);
      add('moss/$v', (c) => _moss(c, v), variant: v);
    }
    for (var orientation = 0; orientation < 4; orientation++) {
      add('workstation/$orientation', (c) {
        c.translate(32, 32);
        c.rotate(orientation * 1.5707963267948966);
        c.translate(-32, -32);
        _sprite(c, images[3], const ui.Rect.fromLTWH(2, 2, 60, 60));
      });
      add('door/$orientation', (c) => _door(c, orientation));
      add('jamb/$orientation', (c) => _jamb(c, orientation));
    }
    final picture = recorder.endRecording();
    final height = ((slots.length + columns - 1) ~/ columns) * pixels.toInt();
    final raw = await picture.toImage(columns * pixels.toInt(), height);
    picture.dispose();
    for (final image in images) {
      image.dispose();
    }
    // Bilinear sampling may reach beyond a source rectangle. Extruded gutters
    // protect both opaque material edges and transparent service profiles.
    const gutter = 2.0, stride = pixels + gutter * 2;
    final paddedRecorder = ui.PictureRecorder();
    final paddedCanvas = ui.Canvas(paddedRecorder);
    final copy = ui.Paint()
      ..filterQuality = ui.FilterQuality.none
      ..isAntiAlias = false;
    var index = 0;
    for (final id in slots.keys.toList()) {
      final src = slots[id]!;
      final dst = ui.Rect.fromLTWH(
        (index % columns) * stride + gutter,
        (index ~/ columns) * stride + gutter,
        pixels,
        pixels,
      );
      paddedCanvas.drawImageRect(raw, src, dst, copy);
      final bands = <(ui.Rect, ui.Rect)>[
        (
          ui.Rect.fromLTWH(src.left, src.top, pixels, 1),
          ui.Rect.fromLTWH(dst.left, dst.top - gutter, pixels, gutter),
        ),
        (
          ui.Rect.fromLTWH(src.left, src.bottom - 1, pixels, 1),
          ui.Rect.fromLTWH(dst.left, dst.bottom, pixels, gutter),
        ),
        (
          ui.Rect.fromLTWH(src.left, src.top, 1, pixels),
          ui.Rect.fromLTWH(dst.left - gutter, dst.top, gutter, pixels),
        ),
        (
          ui.Rect.fromLTWH(src.right - 1, src.top, 1, pixels),
          ui.Rect.fromLTWH(dst.right, dst.top, gutter, pixels),
        ),
      ];
      for (final (from, to) in bands) {
        paddedCanvas.drawImageRect(raw, from, to, copy);
      }
      for (final right in [false, true]) {
        for (final bottom in [false, true]) {
          paddedCanvas.drawImageRect(
            raw,
            ui.Rect.fromLTWH(
              right ? src.right - 1 : src.left,
              bottom ? src.bottom - 1 : src.top,
              1,
              1,
            ),
            ui.Rect.fromLTWH(
              right ? dst.right : dst.left - gutter,
              bottom ? dst.bottom : dst.top - gutter,
              gutter,
              gutter,
            ),
            copy,
          );
        }
      }
      slots[id] = dst;
      records[index]['rect'] = [dst.left, dst.top, pixels, pixels];
      index++;
    }
    final paddedPicture = paddedRecorder.endRecording();
    final atlas = await paddedPicture.toImage(
      (columns * stride).toInt(),
      (((slots.length + columns - 1) ~/ columns) * stride).toInt(),
    );
    paddedPicture.dispose();
    raw.dispose();
    return ConservatoryTileKit._(atlas, slots, {
      'schema': 'conservatory-cell-kit-v1',
      'tilePixels': pixels.toInt(),
      'atlasPixels': [atlas.width, atlas.height],
      'columns': columns,
      'extrudedGutterPixels': 2,
      'stridePixels': 68,
      'tiles': records,
      'floorPhase': '8x8 mirrored material phase; adjacent phases advance by one in world cell coordinates',
      'wallPhase':
          '2x2 mirrored material phase; variant marks never touch endpoints',
      'glazingVariants': ['intact', 'broken pane', 'open pane'],
      'cornerTiles': 'Wall masks with two adjacent exposed edges contain joined corner trim; all16 masks supported',
      'doorTiles': 'Each threshold/jamb piece occupies one cell or less; orientation0=north then clockwise',
    });
  }

  Future<Uint8List> pngBytes() async =>
      (await atlas.toByteData(format: ui.ImageByteFormat.png))!.buffer
          .asUint8List();
  void paint(
    ui.Canvas canvas,
    String id,
    ui.Rect destination, {
    double opacity = 1,
  }) {
    canvas.drawImageRect(
      atlas,
      slots[id]!,
      destination,
      ui.Paint()
        ..color = ui.Color.fromRGBO(255, 255, 255, opacity)
        ..filterQuality = ui.FilterQuality.low
        ..isAntiAlias = false,
    );
  }

  static int floorPhase(Cell c) => (c.y % 8) * 8 + c.x % 8;
  static int wallPhase(Cell c) => (c.y % 2) * 2 + c.x % 2;

  static void _sprite(ui.Canvas c, ui.Image image, ui.Rect dst) =>
      c.drawImageRect(
        image,
        ui.Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
        dst,
        ui.Paint()
          ..filterQuality = ui.FilterQuality.high
          ..isAntiAlias = false,
      );

  static Future<ui.Rect> _opaqueBounds(ui.Image image) async {
    final data = (await image.toByteData(format: ui.ImageByteFormat.rawRgba))!;
    var left = image.width, top = image.height, right = 0, bottom = 0;
    for (var y = 0; y < image.height; y++) {
      for (var x = 0; x < image.width; x++) {
        // Ignore faint extraction specks outside the actual botanical sprite.
        if (data.getUint8((y * image.width + x) * 4 + 3) <= 16) continue;
        if (x < left) left = x;
        if (x >= right) right = x + 1;
        if (y < top) top = y;
        if (y >= bottom) bottom = y + 1;
      }
    }
    if (right <= left || bottom <= top) {
      throw StateError('Plant sprite has no visible alpha');
    }
    return ui.Rect.fromLTRB(
      left.toDouble(),
      top.toDouble(),
      right.toDouble(),
      bottom.toDouble(),
    );
  }

  static void _floor(ui.Canvas c, ui.Image image, int phase) {
    final x = phase % 8, y = phase ~/ 8;
    final sx = x < 4 ? x : 7 - x, sy = y < 4 ? y : 7 - y;
    c.save();
    if (x >= 4) {
      c.translate(64, 0);
      c.scale(-1, 1);
    }
    if (y >= 4) {
      c.translate(0, 64);
      c.scale(1, -1);
    }
    c.drawImageRect(
      image,
      ui.Rect.fromLTWH(
        sx * image.width / 4,
        sy * image.height / 4,
        image.width / 4,
        image.height / 4,
      ),
      const ui.Rect.fromLTWH(0, 0, 64, 64),
      ui.Paint()
        ..isAntiAlias = false
        ..filterQuality = ui.FilterQuality.low,
    );
    c.restore();
    // One global wash keeps every material phase quiet without introducing
    // bright/dark tile choices or a new pattern at phase boundaries.
    c.drawRect(
      const ui.Rect.fromLTWH(0, 0, 64, 64),
      ui.Paint()
        ..color = const ui.Color(0xd2e8e2cf)
        ..isAntiAlias = false,
    );
  }

  static void _wall(
    ui.Canvas c,
    ui.Image material,
    int mask,
    int phase,
    int variant,
  ) {
    c.drawRect(
      const ui.Rect.fromLTWH(0, 0, 64, 64),
      ui.Paint()
        ..color = const ui.Color(0xffb6aa8e)
        ..isAntiAlias = false,
    );
    c.save();
    if (phase % 2 == 1) {
      c.translate(64, 0);
      c.scale(-1, 1);
    }
    if (phase ~/ 2 == 1) {
      c.translate(0, 64);
      c.scale(1, -1);
    }
    _sprite(c, material, const ui.Rect.fromLTWH(0, 0, 64, 64));
    c.restore();
    c.drawRect(
      const ui.Rect.fromLTWH(0, 0, 64, 64),
      ui.Paint()
        ..color = const ui.Color(0xe6c8bca1)
        ..isAntiAlias = false,
    );
    for (var i = 0; i < 4; i++) {
      if (mask & (1 << i) != 0) continue;
      c.save();
      c.translate(32, 32);
      c.rotate(i * 1.5707963267948966);
      c.translate(-32, -32);
      // Profile from the outer masonry face toward the raised stone cap.
      // All bands span the cell so consecutive wall pieces share the sill.
      c.drawRect(
        const ui.Rect.fromLTWH(0, 0, 64, 11),
        ui.Paint()
          ..color = const ui.Color(0xff6b7563)
          ..isAntiAlias = false,
      );
      c.drawRect(
        const ui.Rect.fromLTWH(0, 2, 64, 7),
        ui.Paint()
          ..color = ui.Color(i < 2 ? 0xffa49a7e : 0xff867e67)
          ..isAntiAlias = false,
      );
      c.drawRect(
        const ui.Rect.fromLTWH(0, 8, 64, 4),
        ui.Paint()
          ..color = const ui.Color(0xffeee3c7)
          ..isAntiAlias = false,
      );
      c.drawRect(
        const ui.Rect.fromLTWH(0, 5, 64, 2),
        ui.Paint()
          ..color = const ui.Color(0xff49766b)
          ..isAntiAlias = false,
      );
      c.drawLine(
        const ui.Offset(0, 7.25),
        const ui.Offset(64, 7.25),
        ui.Paint()
          ..color = const ui.Color(0xffb39a62)
          ..strokeWidth = 1,
      );
      c.restore();
    }
    const cornerCenters = [
      ui.Offset(50, 14),
      ui.Offset(50, 50),
      ui.Offset(14, 50),
      ui.Offset(14, 14),
    ];
    for (var i = 0; i < 4; i++) {
      if (mask & (1 << i) == 0 && mask & (1 << ((i + 1) % 4)) == 0) {
        _stoneSupport(c, cornerCenters[i], 14, 18);
      }
    }
    final degree = Direction.cardinals
        .where((d) => mask & directionBit(d) != 0)
        .length;
    if (degree >= 3 && phase == 0) {
      _stoneSupport(c, const ui.Offset(32, 32), 22, 28);
    }
    if (variant == 1) {
      final flourish = ui.Path()
        ..moveTo(23, 40)
        ..quadraticBezierTo(25, 28, 38, 23)
        ..moveTo(27, 34)
        ..quadraticBezierTo(20, 29, 24, 25)
        ..moveTo(31, 30)
        ..quadraticBezierTo(37, 34, 41, 28);
      c.drawPath(
        flourish,
        ui.Paint()
          ..color = const ui.Color(0xffaca183)
          ..style = ui.PaintingStyle.stroke
          ..strokeWidth = 1.8,
      );
    }
  }

  static void _stoneSupport(
    ui.Canvas c,
    ui.Offset center,
    double width,
    double height,
  ) {
    final rect = ui.Rect.fromCenter(
      center: center,
      width: width,
      height: height,
    );
    c.drawRRect(
      ui.RRect.fromRectAndRadius(
        rect.shift(const ui.Offset(1, 2)),
        const ui.Radius.circular(2),
      ),
      ui.Paint()..color = const ui.Color(0xff807963),
    );
    c.drawRRect(
      ui.RRect.fromRectAndRadius(rect, const ui.Radius.circular(2)),
      ui.Paint()..color = const ui.Color(0xffe4d9ba),
    );
    c.drawRect(
      ui.Rect.fromLTWH(
        rect.left + 3,
        rect.top + 4,
        rect.width - 6,
        rect.height - 8,
      ),
      ui.Paint()..color = const ui.Color(0xffbcb397),
    );
    c.drawLine(
      ui.Offset(rect.left + 2, rect.top + 2),
      ui.Offset(rect.right - 2, rect.top + 2),
      ui.Paint()
        ..color = const ui.Color(0xfff5ecd3)
        ..strokeWidth = 2,
    );
  }

  static void _service(ui.Canvas c, int mask, bool pipe, int variant) {
    if (!pipe) {
      _root(c, mask, variant);
      return;
    }
    const center = ui.Offset(32, 32);
    const ends = [
      ui.Offset(32, 0),
      ui.Offset(64, 32),
      ui.Offset(32, 64),
      ui.Offset(0, 32),
    ];
    final width =
        TilePort.forProfile(pipe ? TileProfile.pipe : TileProfile.root).width *
        64;
    for (var d = 0; d < 4; d++) {
      if (mask & (1 << d) == 0) continue;
      final path = ui.Path()..moveTo(center.dx, center.dy);
      path.lineTo(ends[d].dx, ends[d].dy);
      c.drawPath(
        path,
        ui.Paint()
          ..color = pipe
              ? const ui.Color(0xff513e24)
              : const ui.Color(0xff3c291d)
          ..strokeWidth = width
          ..style = ui.PaintingStyle.stroke,
      );
      c.drawPath(
        path,
        ui.Paint()
          ..color = pipe
              ? const ui.Color(0xffc9a861)
              : const ui.Color(0xffae8044)
          ..strokeWidth = width - 2
          ..style = ui.PaintingStyle.stroke,
      );
      if (pipe) {
        c.drawPath(
          path,
          ui.Paint()
            ..color = const ui.Color(0xff88d6cd)
            ..strokeWidth = width - 5
            ..style = ui.PaintingStyle.stroke,
        );
      }
    }
    final straight = mask == 5 || mask == 10;
    if (!straight) {
      c.drawCircle(
        center,
        width / 2,
        ui.Paint()
          ..color = pipe
              ? const ui.Color(0xff513e24)
              : const ui.Color(0xff3c291d),
      );
      c.drawCircle(
        center,
        width / 2 - 1,
        ui.Paint()
          ..color = pipe
              ? const ui.Color(0xffc9a861)
              : const ui.Color(0xffae8044),
      );
      if (pipe) {
        c.drawCircle(
          center,
          width / 2 - 2.5,
          ui.Paint()..color = const ui.Color(0xff88d6cd),
        );
      }
    }
    if (mask != 0 && mask & (mask - 1) == 0) {
      c.drawCircle(
        center,
        width / 2 + 2,
        ui.Paint()
          ..color = pipe
              ? const ui.Color(0xffd7bf7a)
              : const ui.Color(0xff755436)
          ..style = ui.PaintingStyle.stroke
          ..strokeWidth = 1.7,
      );
    }
    if (!pipe && variant == 1 && !straight) {
      c.drawPath(
        ui.Path()
          ..moveTo(32, 32)
          ..quadraticBezierTo(39, 22, 45, 23),
        ui.Paint()
          ..color = const ui.Color(0xffbca369)
          ..strokeWidth = 1.6
          ..style = ui.PaintingStyle.stroke,
      );
    }
  }

  static void _root(ui.Canvas c, int mask, int variant) {
    final hub = ui.Offset(variant == 0 ? 30 : 34, variant == 0 ? 34 : 30);
    const ends = [
      ui.Offset(32, 0),
      ui.Offset(64, 32),
      ui.Offset(32, 64),
      ui.Offset(0, 32),
    ];
    final width = TilePort.forProfile(TileProfile.root).width * 64;
    for (var i = 0; i < 4; i++) {
      if (mask & (1 << i) == 0) continue;
      final direction = Direction.cardinals[i];
      final axis = ui.Offset(direction.dx.toDouble(), direction.dy.toDouble());
      final cross = ui.Offset(-axis.dy, axis.dx);
      final end = ends[i], collar = end - axis * 12;
      final bend = (i + variant).isEven ? 7.0 : -7.0;
      final first = hub + axis * 9 + cross * bend;
      final second = collar - axis * 6 + cross * bend;
      final path = ui.Path()
        ..moveTo(hub.dx, hub.dy)
        ..cubicTo(
          first.dx,
          first.dy,
          second.dx,
          second.dy,
          collar.dx,
          collar.dy,
        )
        ..lineTo(end.dx, end.dy);
      c.drawPath(
        path,
        ui.Paint()
          ..color = const ui.Color(0xff503f2c)
          ..style = ui.PaintingStyle.stroke
          ..strokeWidth = width,
      );
      c.drawPath(
        path,
        ui.Paint()
          ..color = const ui.Color(0xff987b4d)
          ..style = ui.PaintingStyle.stroke
          ..strokeWidth = width - 2,
      );
      c.drawPath(
        path,
        ui.Paint()
          ..color = const ui.Color(0xffc1a675)
          ..style = ui.PaintingStyle.stroke
          ..strokeWidth = 1.1,
      );
    }
    c.drawOval(
      ui.Rect.fromCenter(center: hub, width: 8, height: 6),
      ui.Paint()..color = const ui.Color(0xff977b50),
    );
    if (variant == 1 || mask & (mask - 1) == 0) {
      final tip =
          hub + ui.Offset(variant == 0 ? -13 : 13, variant == 0 ? -11 : 12);
      final branch = ui.Path()
        ..moveTo(hub.dx, hub.dy)
        ..quadraticBezierTo(
          hub.dx + (tip.dx - hub.dx) * .25,
          tip.dy,
          tip.dx,
          tip.dy,
        );
      c.drawPath(
        branch,
        ui.Paint()
          ..color = const ui.Color(0xff78623e)
          ..style = ui.PaintingStyle.stroke
          ..strokeWidth = 2.5
          ..strokeCap = ui.StrokeCap.round,
      );
      c.drawPath(
        branch,
        ui.Paint()
          ..color = const ui.Color(0xffb09a67)
          ..style = ui.PaintingStyle.stroke
          ..strokeWidth = .8
          ..strokeCap = ui.StrokeCap.round,
      );
    }
  }

  static void _trellis(ui.Canvas c, int mask, int variant) {
    const ends = [
      ui.Offset(32, 0),
      ui.Offset(64, 32),
      ui.Offset(32, 64),
      ui.Offset(0, 32),
    ];
    var glazing = ui.Path()..addRect(const ui.Rect.fromLTWH(12, 12, 40, 40));
    const arms = [
      ui.Rect.fromLTWH(12, 0, 40, 32),
      ui.Rect.fromLTWH(32, 12, 32, 40),
      ui.Rect.fromLTWH(12, 32, 40, 32),
      ui.Rect.fromLTWH(0, 12, 32, 40),
    ];
    for (var d = 0; d < 4; d++) {
      if (mask & (1 << d) != 0) {
        glazing = ui.Path.combine(
          ui.PathOperation.union,
          glazing,
          ui.Path()..addRect(arms[d]),
        );
      }
    }
    c.drawPath(
      glazing,
      ui.Paint()
        ..color = const ui.Color(0xa082c7ae)
        ..isAntiAlias = false,
    );
    // Damage stays inside a pane: boundary collars retain identical glass and
    // metal sections for every variant, including fully open interior bays.
    if (variant != 0) {
      final opening = variant == 1
          ? (ui.Path()
              ..moveTo(15, 20)
              ..lineTo(26, 16)
              ..lineTo(29, 24)
              ..lineTo(24, 30)
              ..lineTo(29, 38)
              ..lineTo(17, 46)
              ..close())
          : (ui.Path()
              ..addRect(const ui.Rect.fromLTWH(15, 16, 14, 31))
              ..addRect(const ui.Rect.fromLTWH(35, 18, 14, 28)));
      c.drawPath(opening, ui.Paint()..blendMode = ui.BlendMode.clear);
    }
    final rail = ui.Paint()
      ..color = const ui.Color(0xff30564c)
      ..strokeWidth = 3.2;
    final glint = ui.Paint()
      ..color = const ui.Color(0xffb9cdb4)
      ..strokeWidth = 1;
    void line(ui.Offset a, ui.Offset b) {
      c.drawLine(a, b, rail);
      c.drawLine(a, b, glint);
    }

    const innerSides = [
      (ui.Offset(12, 12), ui.Offset(52, 12)),
      (ui.Offset(52, 12), ui.Offset(52, 52)),
      (ui.Offset(12, 52), ui.Offset(52, 52)),
      (ui.Offset(12, 12), ui.Offset(12, 52)),
    ];
    for (var d = 0; d < 4; d++) {
      if (mask & (1 << d) == 0) {
        line(innerSides[d].$1, innerSides[d].$2);
      } else if (d == 0 || d == 2) {
        final from = d == 0 ? 0.0 : 52.0, to = d == 0 ? 12.0 : 64.0;
        line(ui.Offset(12, from), ui.Offset(12, to));
        line(ui.Offset(52, from), ui.Offset(52, to));
      } else {
        final from = d == 3 ? 0.0 : 52.0, to = d == 3 ? 12.0 : 64.0;
        line(ui.Offset(from, 12), ui.Offset(to, 12));
        line(ui.Offset(from, 52), ui.Offset(to, 52));
      }
    }
    for (var d = 0; d < 4; d++) {
      if (mask & (1 << d) != 0) {
        c.drawLine(
          const ui.Offset(32, 32),
          ends[d],
          ui.Paint()
            ..color = const ui.Color(0xff496455)
            ..strokeWidth = 6.4,
        );
        c.drawLine(
          const ui.Offset(32, 32),
          ends[d],
          ui.Paint()
            ..color = const ui.Color(0xffcfbd85)
            ..strokeWidth = 2,
        );
      }
    }
    // Bowed ribs meet the side rails and center spine; reflected glass edges
    // remain visibly attached instead of becoming loose decorative shards.
    for (final y in [22.0, 43.0]) {
      final rib = ui.Path()
        ..moveTo(12, y)
        ..quadraticBezierTo(22, y - 6, 32, y - 3)
        ..quadraticBezierTo(42, y - 6, 52, y);
      c.drawPath(
        rib,
        ui.Paint()
          ..color = const ui.Color(0xff5b7b66)
          ..style = ui.PaintingStyle.stroke
          ..strokeWidth = 2,
      );
      c.drawPath(
        rib,
        ui.Paint()
          ..color = const ui.Color(0xffd0dfc4)
          ..style = ui.PaintingStyle.stroke
          ..strokeWidth = .7,
      );
    }
    if (variant != 2) {
      c.drawPath(
        ui.Path()
          ..moveTo(37, 16)
          ..lineTo(46, 20)
          ..lineTo(39, 30),
        ui.Paint()
          ..color = const ui.Color(0x90e1f2de)
          ..style = ui.PaintingStyle.stroke
          ..strokeWidth = 1.5,
      );
    }
  }

  static void _plant(
    ui.Canvas c,
    ui.Image image,
    ui.Rect source,
    int variant,
    bool planter,
  ) {
    if (planter) {
      c.drawRRect(
        ui.RRect.fromRectAndRadius(
          const ui.Rect.fromLTWH(5, 5, 54, 54),
          const ui.Radius.circular(9),
        ),
        ui.Paint()..color = const ui.Color(0xff604934),
      );
      c.drawRRect(
        ui.RRect.fromRectAndRadius(
          const ui.Rect.fromLTWH(7, 7, 50, 50),
          const ui.Radius.circular(8),
        ),
        ui.Paint()
          ..color = const ui.Color(0xffb7ad7b)
          ..style = ui.PaintingStyle.stroke
          ..strokeWidth = 3,
      );
      c.drawOval(
        const ui.Rect.fromLTWH(10, 10, 44, 44),
        ui.Paint()..color = const ui.Color(0xff2c3c26),
      );
    }
    c.save();
    // Fuller foliage is still confined to one cell. Four small collar windows
    // keep every possible trellis endpoint readable regardless of its mask.
    var foliageClip = ui.Path()
      ..addRRect(
        ui.RRect.fromRectAndRadius(
          const ui.Rect.fromLTWH(4, 4, 56, 56),
          const ui.Radius.circular(12),
        ),
      );
    for (final collar in [
      const ui.Rect.fromLTWH(26, 0, 12, 11),
      const ui.Rect.fromLTWH(53, 26, 11, 12),
      const ui.Rect.fromLTWH(26, 53, 12, 11),
      const ui.Rect.fromLTWH(0, 26, 11, 12),
    ]) {
      foliageClip = ui.Path.combine(
        ui.PathOperation.difference,
        foliageClip,
        ui.Path()..addRect(collar),
      );
    }
    c.clipPath(foliageClip);
    if (!planter) {
      const bed = ui.Rect.fromLTWH(9, 38, 46, 14);
      c.drawRRect(
        ui.RRect.fromRectAndRadius(bed, const ui.Radius.circular(3)),
        ui.Paint()..color = const ui.Color(0xff355347),
      );
      c.drawRect(
        const ui.Rect.fromLTWH(11, 39, 42, 5),
        ui.Paint()..color = const ui.Color(0xff413d27),
      );
      c.drawLine(
        const ui.Offset(10, 46),
        const ui.Offset(54, 46),
        ui.Paint()
          ..color = const ui.Color(0xffb8aa74)
          ..strokeWidth = 2,
      );
      for (final x in [13.0, 50.0]) {
        c.drawLine(
          ui.Offset(x, 44),
          ui.Offset(x + 1, 52),
          ui.Paint()
            ..color = const ui.Color(0xff94865b)
            ..strokeWidth = 3,
        );
      }
      for (final x in [24.0, 33.0, 41.0]) {
        c.drawPath(
          ui.Path()
            ..moveTo(x, 43)
            ..quadraticBezierTo(x - 3, 34, 31, 28),
          ui.Paint()
            ..color = const ui.Color(0xff897147)
            ..style = ui.PaintingStyle.stroke
            ..strokeWidth = 2,
        );
      }
    }
    void stamp(ui.Offset center, double size, double angle, {ui.Rect? crop}) {
      c.save();
      c.translate(center.dx, center.dy);
      c.rotate(angle);
      c.drawImageRect(
        image,
        crop ?? source,
        ui.Rect.fromCenter(center: ui.Offset.zero, width: size, height: size),
        ui.Paint()
          ..filterQuality = ui.FilterQuality.high
          ..isAntiAlias = false,
      );
      c.restore();
    }

    if (variant == 0) {
      stamp(const ui.Offset(31, 32), 59, -.12);
    } else if (variant == 1) {
      stamp(const ui.Offset(25, 27), 48, .55);
      stamp(const ui.Offset(43, 40), 37, 2.1);
    } else {
      stamp(const ui.Offset(33, 35), 56, 3.8);
      final fronds = ui.Rect.fromLTWH(
        source.left,
        source.top,
        source.width * .55,
        source.height * .5,
      );
      stamp(const ui.Offset(18, 21), 34, -.35, crop: fronds);
    }
    c.restore();
  }

  static void _soil(ui.Canvas c, ui.Image material, int variant) {
    c.drawRect(
      const ui.Rect.fromLTWH(0, 0, 64, 64),
      ui.Paint()
        ..color = const ui.Color(0xff495749)
        ..isAntiAlias = false,
    );
    c.saveLayer(
      const ui.Rect.fromLTWH(0, 0, 64, 64),
      ui.Paint()..color = const ui.Color(0x30ffffff),
    );
    _sprite(c, material, const ui.Rect.fromLTWH(0, 0, 64, 64));
    c.restore();
    for (var i = 0; i < 5; i++) {
      final x = 8.0 + (i * 17 + variant * 7) % 48,
          y = 8.0 + (i * 23 + variant * 11) % 48;
      c.drawOval(
        ui.Rect.fromCenter(center: ui.Offset(x, y), width: 4, height: 2),
        ui.Paint()..color = const ui.Color(0xff5c6850),
      );
    }
  }

  static void _moss(ui.Canvas c, int variant) {
    for (var i = 0; i < 6; i++) {
      final x = 14.0 + (i * 11 + variant * 13) % 35,
          y = 14.0 + (i * 17 + variant * 7) % 35;
      c.drawOval(
        ui.Rect.fromCenter(center: ui.Offset(x, y), width: 10, height: 6),
        ui.Paint()..color = const ui.Color(0x704c783e),
      );
    }
  }

  static void _door(ui.Canvas c, int orientation) {
    c.translate(32, 32);
    c.rotate(orientation * 1.5707963267948966);
    c.translate(-32, -32);
    c.drawRect(
      const ui.Rect.fromLTWH(0, 0, 64, 7),
      ui.Paint()
        ..color = const ui.Color(0xffeddcaa)
        ..isAntiAlias = false,
    );
    c.drawLine(
      const ui.Offset(0, 2),
      const ui.Offset(64, 2),
      ui.Paint()
        ..color = const ui.Color(0xff9b7539)
        ..strokeWidth = 2,
    );
    c.drawLine(
      const ui.Offset(0, 6),
      const ui.Offset(64, 6),
      ui.Paint()
        ..color = const ui.Color(0xfffff4cf)
        ..strokeWidth = 1,
    );
  }

  static void _jamb(ui.Canvas c, int orientation) {
    c.translate(32, 32);
    c.rotate(orientation * 1.5707963267948966);
    c.translate(-32, -32);
    c.drawRRect(
      ui.RRect.fromRectAndRadius(
        const ui.Rect.fromLTWH(9, 4, 46, 56),
        const ui.Radius.circular(6),
      ),
      ui.Paint()..color = const ui.Color(0xff345449),
    );
    c.drawRRect(
      ui.RRect.fromRectAndRadius(
        const ui.Rect.fromLTWH(11, 6, 42, 52),
        const ui.Radius.circular(5),
      ),
      ui.Paint()
        ..color = const ui.Color(0xffd7bf84)
        ..style = ui.PaintingStyle.stroke
        ..strokeWidth = 3,
    );
    c.drawOval(
      const ui.Rect.fromLTWH(23, 13, 18, 36),
      ui.Paint()..color = const ui.Color(0xffa1c3ae),
    );
    c.drawLine(
      const ui.Offset(32, 15),
      const ui.Offset(32, 48),
      ui.Paint()
        ..color = const ui.Color(0xff826738)
        ..strokeWidth = 2,
    );
    c.drawCircle(
      const ui.Offset(32, 31),
      5,
      ui.Paint()..color = const ui.Color(0xffe4ce92),
    );
  }
}
