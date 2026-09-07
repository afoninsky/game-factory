import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'location_scene.dart';

/// Owns decoded image and shader resources for one mounted study screen.
class StudyArt {
  StudyArt._(this.images);
  static const assetNames = [
    'limestone_dust',
    'earth',
    'moss',
    'water',
    'ash',
    'limestone',
    'fern',
    'ivy',
    'reeds',
    'stump',
    'fallen_column',
    'boulders',
    'valve',
    'specimen',
    'lectern',
    'lantern',
    'sentinel',
    'instrument',
    'vault_floor',
    'wall_stone',
    'broken_arch',
    'archive_shelves',
    'copper_pipe_cluster',
    'conservatory_edge',
    'archive_edge',
    'service_edge',
    'conservatory_station',
    'archive_station',
    'service_station',
    'threshold_arch',
  ];
  final Map<String, ui.Image> images;
  final Map<String, ui.ImageShader> _shaders = {};
  StudyScene? _cachedScene;
  ui.Picture? _terrain;
  bool _disposed = false;

  static Future<StudyArt> load({AssetBundle? bundle}) async {
    final images = <String, ui.Image>{};
    final source = bundle ?? rootBundle;
    try {
      for (final name in assetNames) {
        final data = await source.load(
          'assets/images/seamless_study/$name.png',
        );
        final codec = await ui.instantiateImageCodec(
          data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
        );
        try {
          images[name] = (await codec.getNextFrame()).image;
        } finally {
          codec.dispose();
        }
      }
      return StudyArt._(images);
    } catch (_) {
      for (final image in images.values) {
        image.dispose();
      }
      rethrow;
    }
  }

  int get decodedBytes => images.values.fold(
    0,
    (sum, image) => sum + image.width * image.height * 4,
  );

  ui.ImageShader shader(String asset) => _shaders.putIfAbsent(asset, () {
    // All surfaces use one world origin and the verified periodic asset edges.
    final transform = Float64List.fromList([
      .9,
      0,
      0,
      0,
      0,
      .9,
      0,
      0,
      0,
      0,
      1,
      0,
      0,
      0,
      0,
      1,
    ]);
    return ui.ImageShader(
      images[asset]!,
      ui.TileMode.repeated,
      ui.TileMode.repeated,
      transform,
      filterQuality: FilterQuality.medium,
    );
  });

  ui.Picture terrain(StudyScene scene) {
    if (!identical(_cachedScene, scene)) {
      _terrain?.dispose();
      final recorder = ui.PictureRecorder();
      _paintTerrain(Canvas(recorder), scene, this);
      _terrain = recorder.endRecording();
      _cachedScene = scene;
    }
    return _terrain!;
  }

  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _terrain?.dispose();
    for (final shader in _shaders.values) {
      shader.dispose();
    }
    for (final image in images.values) {
      image.dispose();
    }
  }
}

class StudyLocationPainter extends CustomPainter {
  const StudyLocationPainter({
    required this.scene,
    required this.art,
    this.selectedId,
    this.terrainOnly = false,
    this.environmentOnly = false,
    this.grayscale = false,
  });
  final StudyScene scene;
  final StudyArt art;
  final String? selectedId;
  final bool terrainOnly;
  final bool environmentOnly;
  final bool grayscale;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(
      size.width / scene.size.width,
      size.height / scene.size.height,
    );
    final bounds = Offset.zero & scene.size;
    canvas.clipRect(bounds);
    if (grayscale) {
      canvas.saveLayer(
        bounds,
        Paint()
          ..colorFilter = const ColorFilter.matrix([
            .2126,
            .7152,
            .0722,
            0,
            0,
            .2126,
            .7152,
            .0722,
            0,
            0,
            .2126,
            .7152,
            .0722,
            0,
            0,
            0,
            0,
            0,
            1,
            0,
          ]),
      );
    }
    canvas.drawPicture(art.terrain(scene));
    if (!terrainOnly) {
      for (final placement in scene.placements.where((p) => p.underlay)) {
        _object(canvas, placement);
      }
      for (final placement in scene.placements.where((p) => !p.underlay)) {
        if (environmentOnly && placement.interactive) continue;
        _object(canvas, placement);
      }
      if (!environmentOnly) {
        for (final placement in scene.interactables) {
          _cue(canvas, placement);
        }
      }
    }
    if (grayscale) canvas.restore();
    canvas.restore();
  }

  void _object(Canvas canvas, StudyPlacement object) {
    final image = art.images[object.asset]!;
    final source = Rect.fromLTWH(
      0,
      0,
      image.width.toDouble(),
      image.height.toDouble(),
    );
    final fit = math.min(
      object.width / image.width,
      object.height / image.height,
    );
    final width = image.width * fit;
    final height = image.height * fit;
    final target = Rect.fromLTWH(
      object.foot.dx - width / 2,
      object.foot.dy - height,
      width,
      height,
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: object.foot + const Offset(4, -4),
        width: width * .7,
        height: math.min(30, height * .17),
      ),
      Paint()
        ..color = const Color(0xff213428).withValues(alpha: .19)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 9),
    );
    if (object.interactive && object.controlBounds == null) {
      canvas.drawOval(
        Rect.fromCenter(center: object.foot, width: 112, height: 34),
        Paint()..color = const Color(0xfffff6d8).withValues(alpha: .7),
      );
      canvas.drawOval(
        Rect.fromCenter(center: object.foot, width: 112, height: 34),
        Paint()
          ..color = object.accent
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4,
      );
    }
    canvas.drawImageRect(
      image,
      source,
      target,
      Paint()..filterQuality = FilterQuality.medium,
    );
  }

  void _cue(Canvas canvas, StudyPlacement object) {
    final center = object.cueCenter;
    final selected = selectedId == object.id;
    if (selected) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          (object.controlBounds ?? object.bounds).inflate(10),
          const Radius.circular(30),
        ),
        Paint()
          ..color = const Color(0xfffff8d7)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 10,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          (object.controlBounds ?? object.bounds).inflate(10),
          const Radius.circular(30),
        ),
        Paint()
          ..color = object.accent
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4,
      );
    }
    final marker = Path()
      ..moveTo(center.dx, center.dy - 13)
      ..lineTo(center.dx + 13, center.dy)
      ..lineTo(center.dx, center.dy + 13)
      ..lineTo(center.dx - 13, center.dy)
      ..close();
    canvas.drawPath(marker, Paint()..color = const Color(0xfffff9e8));
    canvas.drawPath(
      marker,
      Paint()
        ..color = const Color(0xff233f35)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4,
    );
    canvas.drawCircle(center, selected ? 5 : 3, Paint()..color = object.accent);
  }

  @override
  bool shouldRepaint(covariant StudyLocationPainter oldDelegate) =>
      scene != oldDelegate.scene ||
      art != oldDelegate.art ||
      selectedId != oldDelegate.selectedId ||
      terrainOnly != oldDelegate.terrainOnly ||
      environmentOnly != oldDelegate.environmentOnly ||
      grayscale != oldDelegate.grayscale;
}

void _paintTerrain(Canvas canvas, StudyScene scene, StudyArt art) {
  if (scene.architecture != null) {
    _paintInterior(canvas, scene, art);
    return;
  }
  final bounds = Offset.zero & scene.size;
  canvas.drawRect(bounds, Paint()..shader = art.shader(scene.base));
  for (final region in scene.regions) {
    if (region.asset == 'water') {
      canvas.drawPath(
        region.path,
        Paint()
          ..shader = art.shader('earth')
          ..style = PaintingStyle.stroke
          ..strokeWidth = 40
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12),
      );
    }
    canvas.drawPath(
      region.path,
      Paint()
        ..shader = art.shader(region.asset)
        ..color = Colors.white.withValues(alpha: region.opacity)
        ..maskFilter = MaskFilter.blur(
          BlurStyle.normal,
          region.asset == 'water' ? 3 : 24,
        ),
    );
    if (region.asset == 'water') {
      canvas.drawPath(
        region.path,
        Paint()
          ..shader = art.shader('moss')
          ..color = Colors.white.withValues(alpha: .32)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 22
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7),
      );
      for (final fragment in region.bankFragments) {
        canvas.drawPath(
          fragment,
          Paint()
            ..shader = art.shader('earth')
            ..color = Colors.white.withValues(alpha: .45)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 11
            ..strokeCap = StrokeCap.round
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
        );
      }
    }
  }
  // Unioned irregular surfaces share one material origin and one feathered
  // edge, so branches do not introduce bright seams or overlapping road caps.
  canvas.drawPath(
    scene.routeSurface,
    Paint()
      ..shader = art.shader('earth')
      ..style = PaintingStyle.stroke
      ..strokeWidth = 34
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 14),
  );
  canvas.drawPath(
    scene.routeSurface,
    Paint()
      ..shader = art.shader('limestone_dust')
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 9),
  );
  // Broad daylight lift keeps materials readable at a phone's small scale.
  canvas.drawRect(
    bounds,
    Paint()..color = const Color(0xfffff2c7).withValues(alpha: .08),
  );
}

void _paintInterior(Canvas canvas, StudyScene scene, StudyArt art) {
  final architecture = scene.architecture!;
  final bounds = Offset.zero & scene.size;
  canvas.drawRect(
    bounds,
    Paint()
      ..shader = art.shader('wall_stone')
      ..colorFilter = const ColorFilter.mode(
        Color(0xff78877a),
        BlendMode.modulate,
      ),
  );
  canvas.drawRect(
    bounds,
    Paint()..color = const Color(0xff31473e).withValues(alpha: .16),
  );
  canvas.drawPath(
    architecture.floor.shift(const Offset(0, 11)),
    Paint()
      ..color = const Color(0xff263d32).withValues(alpha: .25)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12),
  );
  canvas.drawPath(
    architecture.floor,
    Paint()
      ..color = const Color(0xff293e35).withValues(alpha: .32)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 80
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 18),
  );
  canvas.drawPath(
    architecture.floor,
    Paint()
      ..shader = art.shader('vault_floor')
      ..colorFilter = ColorFilter.mode(switch (scene.biome) {
        StudyBiome.floodedArchiveVault => const Color(0xffdae5da),
        StudyBiome.breachedServiceHall => const Color(0xffead6b6),
        _ => const Color(0xfffffff3),
      }, BlendMode.modulate),
  );
  canvas.save();
  canvas.clipPath(architecture.floor);
  for (final region in scene.regions) {
    if (region.asset == 'water') {
      canvas.drawPath(
        region.path,
        Paint()
          ..shader = art.shader('earth')
          ..style = PaintingStyle.stroke
          ..strokeWidth = 24
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
      );
    }
    canvas.drawPath(
      region.path,
      Paint()
        ..shader = art.shader(region.asset)
        ..color = Colors.white.withValues(alpha: region.opacity)
        ..maskFilter = MaskFilter.blur(
          BlurStyle.normal,
          region.asset == 'water' ? 3 : 22,
        ),
    );
  }
  for (final wet in architecture.wetMargins) {
    canvas.drawPath(
      wet.path,
      Paint()
        ..shader = art.shader('earth')
        ..style = PaintingStyle.stroke
        ..strokeWidth = 50
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 17),
    );
  }
  canvas.drawPath(
    architecture.wetFloor,
    Paint()
      ..shader = art.shader('water')
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
  );
  for (final fitting in architecture.fittings) {
    final fill = switch (fitting.kind) {
      'timber' => const Color(0xff705b40),
      'grate' => const Color(0xff293b39),
      'pipe' => const Color(0xff98764b),
      _ => const Color(0xff647b52),
    };
    canvas.drawPath(
      fitting.surface.shift(const Offset(3, 5)),
      Paint()
        ..color = const Color(0xff263a30).withValues(alpha: .3)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
    );
    canvas.drawPath(fitting.surface, Paint()..color = fill);
    if (fitting.kind == 'planter') {
      canvas.drawPath(fitting.surface, Paint()..shader = art.shader('moss'));
    } else {
      canvas.save();
      canvas.clipPath(fitting.surface);
      canvas.drawPath(
        fitting.surface,
        Paint()
          ..shader = art.shader(
            fitting.kind == 'timber' ? 'earth' : 'wall_stone',
          )
          ..colorFilter = ColorFilter.mode(fill, BlendMode.modulate)
          ..color = Colors.white.withValues(alpha: .58),
      );
      if (fitting.kind == 'timber') {
        final region = fitting.surface.getBounds();
        for (double x = region.left + 4; x < region.right; x += 7) {
          final grain = Path()
            ..moveTo(x, region.top)
            ..cubicTo(
              x + 3,
              region.center.dy - 40,
              x - 2,
              region.center.dy + 55,
              x + 1,
              region.bottom,
            );
          canvas.drawPath(
            grain,
            Paint()
              ..color = const Color(0xffd3b886).withValues(alpha: .13)
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.5,
          );
        }
      }
      canvas.restore();
    }
    canvas.drawPath(
      fitting.surface,
      Paint()
        ..color = switch (fitting.kind) {
          'pipe' => const Color(0xffc0a077),
          'timber' => const Color(0xff4b4234),
          'grate' => const Color(0xff889185),
          _ => const Color(0xff746f56),
        }
        ..style = PaintingStyle.stroke
        ..strokeWidth = fitting.kind == 'planter' ? 9 : 4,
    );
    for (final detail in fitting.details) {
      canvas.drawPath(
        detail,
        Paint()
          ..color = fitting.kind == 'grate'
              ? const Color(0xff75877e)
              : fitting.kind == 'pipe'
              ? const Color(0xff4f4939)
              : const Color(0xff3c352b)
          ..style = PaintingStyle.stroke
          ..strokeWidth = fitting.kind == 'grate' ? 8 : 3,
      );
    }
  }
  for (final portal in architecture.portals) {
    canvas.drawPath(
      portal.threshold,
      Paint()..shader = art.shader('limestone'),
    );
    canvas.drawPath(
      portal.threshold,
      Paint()
        ..color = const Color(0xff9e8957)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4,
    );
  }
  canvas.drawRect(
    bounds,
    Paint()..color = const Color(0xfffff2c7).withValues(alpha: .075),
  );
  canvas.restore();
  // Shared mass supplies one contact shadow. Faces and caps meet at exact
  // miter vertices; no per-segment cap outline reveals artificial seams.
  canvas.drawPath(
    architecture.wallProjection.shift(const Offset(10, 18)),
    Paint()
      ..color = const Color(0xff273d31).withValues(alpha: .32)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7),
  );
  for (final wall in architecture.walls) {
    canvas.drawPath(
      wall.face,
      Paint()
        ..shader = art.shader('wall_stone')
        ..colorFilter = const ColorFilter.mode(
          Color(0xffa9b19e),
          BlendMode.modulate,
        ),
    );
  }
  for (final wall in architecture.walls) {
    canvas.drawPath(wall.cap, Paint()..shader = art.shader('wall_stone'));
  }
}
