import 'dart:io' show stdout;
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:arcane_frontier/location_framework/conservatory_tiles.dart';
import 'package:arcane_frontier/location_framework/grid_location.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late ConservatoryTileKit kit;
  setUpAll(() async {
    kit = await ConservatoryTileKit.load();
  });
  tearDownAll(() {
    kit.atlas.dispose();
  });

  test('production atlas contains only bounded64px RGBA cells and genuinely transparent sprites', () async {
    final rgba = (await kit.atlas.toByteData(
      format: ui.ImageByteFormat.rawRgba,
    ))!;
    expect(rgba.lengthInBytes, kit.atlas.width * kit.atlas.height * 4);
    final records = kit.manifest['tiles']! as List;
    expect(records.length, kit.slots.length);
    expect(kit.slots.length, 328);
    for (final value in records) {
      final record = value as Map;
      final slot = kit.slots[record['id']]!;
      expect(slot.width, 64);
      expect(slot.height, 64);
      expect(slot.left, greaterThanOrEqualTo(0));
      expect(slot.top, greaterThanOrEqualTo(0));
      expect(slot.right, lessThanOrEqualTo(kit.atlas.width));
      expect(slot.bottom, lessThanOrEqualTo(kit.atlas.height));
      expect(record['footprint'], [1, 1]);
    }
    for (final id in [
      'plant/0',
      'plant/1',
      'plant/2',
      'workstation/0',
      'pipe/2/0',
      'root/8/0',
      'trellis/5/0',
    ]) {
      final rect = kit.slots[id]!;
      var clear = 0, opaque = 0;
      for (var y = rect.top.toInt(); y < rect.bottom; y++) {
        for (var x = rect.left.toInt(); x < rect.right; x++) {
          final alpha = _alpha(rgba, kit.atlas.width, x, y);
          if (alpha == 0) clear++;
          if (alpha > 200) opaque++;
        }
      }
      expect(
        clear,
        greaterThan(300),
        reason: '$id must have real alpha outside its object',
      );
      expect(
        opaque,
        greaterThan(20),
        reason: '$id must retain visible object pixels',
      );
    }
  });

  test('straight pipe bores have no repeated fitting and foliage preserves port collars', () async {
    final data = (await kit.atlas.toByteData(
      format: ui.ImageByteFormat.rawRgba,
    ))!;
    for (final profile in ['pipe']) {
      for (final mask in [5, 10]) {
        for (var variant = 0; variant < 2; variant++) {
          final rect = kit.slots['$profile/$mask/$variant']!;
          final x = rect.left.toInt(), y = rect.top.toInt();
          final reference = mask == 5 ? (x + 32, y + 18) : (x + 18, y + 32);
          for (var channel = 0; channel < 4; channel++) {
            expect(
              data.getUint8(
                ((y + 32) * kit.atlas.width + x + 32) * 4 + channel,
              ),
              data.getUint8(
                (reference.$2 * kit.atlas.width + reference.$1) * 4 + channel,
              ),
              reason:
                  '$profile/$mask/$variant repeats a center fitting on a straight run',
            );
          }
        }
      }
    }
    for (var variant = 0; variant < 3; variant++) {
      final rect = kit.slots['plant/$variant']!;
      for (final point in [(32, 7), (56, 32), (32, 56), (7, 32)]) {
        expect(
          _alpha(
            data,
            kit.atlas.width,
            rect.left.toInt() + point.$1,
            rect.top.toInt() + point.$2,
          ),
          0,
          reason: 'plant/$variant obscures a declared trellis collar',
        );
      }
    }
  });

  test('root interiors wander naturally while their endpoint collars retain the original profile', () async {
    final data = (await kit.atlas.toByteData(
      format: ui.ImageByteFormat.rawRgba,
    ))!;
    for (final mask in [5, 10]) {
      for (var variant = 0; variant < 2; variant++) {
        final rect = kit.slots['root/$mask/$variant']!;
        final left = rect.left.toInt(), top = rect.top.toInt();
        var offAxis = 0;
        for (var y = 12; y < 52; y++) {
          for (var x = 12; x < 52; x++) {
            final distance = mask == 5 ? (x - 32).abs() : (y - 32).abs();
            if (distance > 4 &&
                _alpha(data, kit.atlas.width, left + x, top + y) > 100) {
              offAxis++;
            }
          }
        }
        expect(
          offAxis,
          greaterThan(10),
          reason: 'root/$mask/$variant still reads as a ruler-straight pipe',
        );
        for (var along = 0; along < 8; along++) {
          final collar = mask == 5 ? (32, along) : (along, 32);
          final outside = mask == 5 ? (25, along) : (along, 25);
          expect(
            _alpha(data, kit.atlas.width, left + collar.$1, top + collar.$2),
            greaterThan(240),
          );
          expect(
            _alpha(data, kit.atlas.width, left + outside.$1, top + outside.$2),
            0,
          );
        }
      }
    }
  });

  test('all four doorway threshold orientations occupy their declared edge and leave the center clear', () async {
    final data = (await kit.atlas.toByteData(
      format: ui.ImageByteFormat.rawRgba,
    ))!;
    for (var direction = 0; direction < 4; direction++) {
      final rect = kit.slots['door/$direction']!;
      for (var across = 8; across < 56; across++) {
        final local = switch (direction) {
          0 => (across, 2),
          1 => (61, across),
          2 => (across, 61),
          _ => (2, across),
        };
        expect(
          _alpha(
            data,
            kit.atlas.width,
            rect.left.toInt() + local.$1,
            rect.top.toInt() + local.$2,
          ),
          greaterThanOrEqualTo(240),
          reason: 'door/$direction is detached from its declared edge',
        );
      }
      expect(
        _alpha(
          data,
          kit.atlas.width,
          rect.left.toInt() + 32,
          rect.top.toInt() + 32,
        ),
        0,
      );
    }
  });

  for (final pixels in [64.0, 15.65]) {
    test(
      'production material phases and all network seam pairs join at $pixels px',
      () async {
        final cases = <_Seam>[];
        for (var phase = 0; phase < 64; phase++) {
          final cell = Cell(phase % 8 + 8, phase ~/ 8 + 8);
          for (final direction in Direction.cardinals) {
            cases.add(
              _Seam(
                'floor/$phase',
                'floor/${ConservatoryTileKit.floorPhase(cell.toward(direction))}',
                direction,
                1,
                true,
                true,
              ),
            );
          }
        }
        for (final seam in TileConnections.allAllowedSeamPairs) {
          for (var phase = 0; phase < 4; phase++) {
            final cell = Cell(phase % 2 + 2, phase ~/ 2 + 2);
            final nextPhase = ConservatoryTileKit.wallPhase(
              cell.toward(seam.direction),
            );
            for (var a = 0; a < 2; a++) {
              for (var b = 0; b < 2; b++) {
                cases.add(
                  _Seam(
                    'wall/${seam.a}/$phase/$a',
                    'wall/${seam.b}/$nextPhase/$b',
                    seam.direction,
                    1,
                    true,
                    true,
                  ),
                );
              }
            }
          }
          for (final profile in [TileProfile.pipe, TileProfile.root]) {
            for (var a = 0; a < 2; a++) {
              for (var b = 0; b < 2; b++) {
                cases.add(
                  _Seam(
                    '${profile.name}/${seam.a}/$a',
                    '${profile.name}/${seam.b}/$b',
                    seam.direction,
                    TilePort.forProfile(profile).width,
                    seam.connected,
                    false,
                  ),
                );
              }
            }
          }
          for (var a = 0; a < 3; a++) {
            for (var b = 0; b < 3; b++) {
              cases.add(
                _Seam(
                  'trellis/${seam.a}/$a',
                  'trellis/${seam.b}/$b',
                  seam.direction,
                  .10,
                  seam.connected,
                  false,
                  glazing: true,
                ),
              );
            }
          }
        }
        expect(cases.length, 17152);
        for (var start = 0; start < cases.length; start += 1024) {
          await _assertSeamSections(
            kit,
            cases.sublist(start, math.min(start + 1024, cases.length)),
            pixels,
          );
        }
      },
      timeout: const Timeout(Duration(minutes: 2)),
    );

    test(
      'production floor and wall corner neighborhoods contain no pinholes at $pixels px',
      () async {
        final shapes = <Set<Cell>>[
          {
            const Cell(0, 0),
            const Cell(1, 0),
            const Cell(0, 1),
            const Cell(1, 1),
          },
          {const Cell(1, 0), const Cell(1, 1), const Cell(2, 1)},
          {
            const Cell(1, 0),
            const Cell(0, 1),
            const Cell(1, 1),
            const Cell(2, 1),
          },
          {
            const Cell(1, 0),
            const Cell(0, 1),
            const Cell(1, 1),
            const Cell(2, 1),
            const Cell(1, 2),
          },
        ];
        for (final wall in [false, true]) {
          for (final cells in shapes) {
            for (var phase = 0; phase < (wall ? 4 : 64); phase++) {
              final phaseOrigin = wall
                  ? Cell(phase % 2, phase ~/ 2)
                  : Cell(phase % 8, phase ~/ 8);
              final size = (pixels * 3 + 8).ceil();
              final recorder = ui.PictureRecorder();
              final canvas = ui.Canvas(recorder);
              final rectangles = <ui.Rect>[];
              for (final cell in cells) {
                final world = Cell(
                  cell.x + phaseOrigin.x,
                  cell.y + phaseOrigin.y,
                );
                final rect = ui.Rect.fromLTWH(
                  3.25 + cell.x * pixels,
                  3.625 + cell.y * pixels,
                  pixels,
                  pixels,
                );
                rectangles.add(rect);
                final id = wall
                    ? 'wall/${TileConnections.maskFor(cell, cells)}/${ConservatoryTileKit.wallPhase(world)}/${phase % 2}'
                    : 'floor/${ConservatoryTileKit.floorPhase(world)}';
                kit.paint(canvas, id, rect);
              }
              final picture = recorder.endRecording();
              final image = await picture.toImage(size, size);
              final data = (await image.toByteData(
                format: ui.ImageByteFormat.rawRgba,
              ))!;
              for (var y = 0; y < size; y++) {
                for (var x = 0; x < size; x++) {
                  final coverage = rectangles.fold<double>(
                    0,
                    (sum, rect) => sum + _pixelCoverage(rect, x, y),
                  );
                  if (coverage < .999) continue;
                  expect(
                    _alpha(data, size, x, y),
                    greaterThanOrEqualTo(250),
                    reason:
                        '${wall ? 'wall' : 'floor'} phase$phase corner gap at $pixels px ($x,$y)',
                  );
                }
              }
              image.dispose();
              picture.dispose();
            }
          }
        }
      },
      timeout: const Timeout(Duration(minutes: 2)),
    );
  }
}

class _Seam {
  const _Seam(
    this.a,
    this.b,
    this.direction,
    this.width,
    this.connected,
    this.solid, {
    this.glazing = false,
  });
  final String a;
  final String b;
  final Direction direction;
  final double width;
  final bool connected;
  final bool solid;
  final bool glazing;
}

bool _reportedGlazingFringe = false;

Future<void> _assertSeamSections(
  ConservatoryTileKit kit,
  List<_Seam> seams,
  double pixels,
) async {
  // Pack thin seam strips, rather than entire pairs of64px cells. The actual
  // production atlas blit is exercised while peak image memory stays bounded.
  const columns = 32, slotWidth = 7;
  final slotHeight = pixels.ceil() + 5;
  final width = columns * slotWidth;
  final height = ((seams.length + columns - 1) ~/ columns) * slotHeight;
  final recorder = ui.PictureRecorder();
  final canvas = ui.Canvas(recorder);
  final probes = <(int, int, double, int, _Seam)>[];
  final sections = <(List<(int, int, double)>, int, _Seam)>[];
  for (var i = 0; i < seams.length; i++) {
    final seam = seams[i];
    final left = (i % columns) * slotWidth.toDouble(),
        top = (i ~/ columns) * slotHeight.toDouble();
    final center = ui.Offset(left + 3.25, top + 2.125 + pixels / 2);
    canvas.save();
    canvas.clipRect(
      ui.Rect.fromLTWH(left, top, slotWidth.toDouble(), slotHeight.toDouble()),
    );
    canvas.translate(center.dx, center.dy);
    canvas.rotate(-math.atan2(seam.direction.dy, seam.direction.dx));
    final delta = ui.Offset(
      seam.direction.dx * pixels / 2,
      seam.direction.dy * pixels / 2,
    );
    kit.paint(
      canvas,
      seam.a,
      ui.Rect.fromCenter(center: -delta, width: pixels, height: pixels),
    );
    kit.paint(
      canvas,
      seam.b,
      ui.Rect.fromCenter(center: delta, width: pixels, height: pixels),
    );
    canvas.restore();
    final profiles = [
      (seam.width, .5, 255),
      if (seam.glazing) ...[
        (.05, .1875, 255),
        (.05, .8125, 255),
        (.625, .5, 160),
      ],
    ];
    for (final (sectionWidth, offset, opacity) in profiles) {
      final normalizedOffset =
          seam.direction == Direction.west || seam.direction == Direction.south
          ? 1 - offset
          : offset;
      final sectionCenter = center.dy + (normalizedOffset - .5) * pixels;
      final half = sectionWidth * pixels / 2;
      final columnProbes = <int, List<(int, int, double)>>{};
      for (
        var y = (sectionCenter - half).floor();
        y < (sectionCenter + half).ceil();
        y++
      ) {
        final coverage = _overlap(
          y.toDouble(),
          y + 1.0,
          sectionCenter - half,
          sectionCenter + half,
        );
        if (seam.solid && coverage < .999) continue;
        for (var x = center.dx.floor() - 1; x <= center.dx.floor() + 1; x++) {
          probes.add((x, y, seam.connected ? coverage : 0, opacity, seam));
          columnProbes.putIfAbsent(x, () => []).add((x, y, coverage));
        }
      }
      for (final column in columnProbes.values) {
        sections.add((column, opacity, seam));
      }
    }
  }
  final picture = recorder.endRecording();
  final image = await picture.toImage(width, height);
  final data = (await image.toByteData(format: ui.ImageByteFormat.rawRgba))!;
  for (final (x, y, coverage, opacity, seam) in probes) {
    final threshold = seam.solid
        ? 250
        : math.max(0, (coverage * opacity - 60).floor());
    final alpha = _alpha(data, width, x, y);
    if (!_reportedGlazingFringe &&
        seam.glazing &&
        coverage > 0 &&
        threshold == 0 &&
        alpha == 0) {
      // Retain one measured example of bilinear subpixel quantization. The
      // integrated section assertion below still forbids a missing thin rail.
      stdout.writeln(
        'GLAZING_FRINGE_REPORT pixels=$pixels coverage=$coverage alpha=$alpha '
        'previous=${_alpha(data, width, x, y - 1)} next=${_alpha(data, width, x, y + 1)} '
        'pair=${seam.a}/${seam.b} direction=${seam.direction.name}',
      );
      _reportedGlazingFringe = true;
    }
    expect(
      alpha,
      coverage == 0 ? 0 : greaterThanOrEqualTo(threshold),
      reason:
          '${seam.a} → ${seam.b}/${seam.direction.name} at $pixels px: ${coverage == 0 ? 'closed leak' : 'section gap'} ($x,$y)',
    );
  }
  for (final (column, opacity, seam) in sections) {
    final expectedInk = column.fold<double>(
      0,
      (sum, pixel) => sum + pixel.$3 * opacity,
    );
    final measuredInk = column.fold<int>(
      0,
      (sum, pixel) => sum + _alpha(data, width, pixel.$1, pixel.$2),
    );
    expect(
      measuredInk,
      seam.connected ? greaterThanOrEqualTo(expectedInk * .65) : 0,
      reason:
          '${seam.a} → ${seam.b}/${seam.direction.name} lost an entire declared section at $pixels px',
    );
  }
  image.dispose();
  picture.dispose();
}

int _alpha(ByteData data, int width, int x, int y) =>
    data.getUint8((y * width + x) * 4 + 3);
double _overlap(double a0, double a1, double b0, double b1) =>
    math.max(0, math.min(a1, b1) - math.max(a0, b0));
double _pixelCoverage(ui.Rect rect, int x, int y) =>
    _overlap(x.toDouble(), x + 1.0, rect.left, rect.right) *
    _overlap(y.toDouble(), y + 1.0, rect.top, rect.bottom);
