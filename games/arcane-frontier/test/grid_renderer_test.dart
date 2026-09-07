import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:arcane_frontier/location_framework/grid_location.dart';
import 'package:arcane_frontier/location_framework/grid_renderer.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  for (final pixels in [14.0, 32.0, 44 / 3, 88 / 3]) {
    test('all typed variant seam pairs render joined at $pixels px per cell', () async {
      final pairs = TileConnections.allAllowedKitSeamPairs;
      expect(pairs.length, 8192);
      const columns = 32;
      final slot = (pixels * 4).ceil();
      // One atlas per profile bounds peak decoded memory and renderer overhead.
      for (final profile in TileProfile.values) {
        final cases = pairs.where((p) => p.profile == profile).toList();
        final height = ((cases.length + columns - 1) ~/ columns) * slot;
        final width = columns * slot;
        final recorder = ui.PictureRecorder();
        final canvas = ui.Canvas(recorder);
        final probes = <(int, int, double, String)>[];
        for (var i = 0; i < cases.length; i++) {
          final pair = cases[i];
          final a = ui.Offset(
            ((i % columns) * slot + pixels).toDouble(),
            ((i ~/ columns) * slot + pixels).toDouble(),
          );
          final d = pair.seam.direction;
          final b =
              a + ui.Offset(d.dx * pixels.toDouble(), d.dy * pixels.toDouble());
          for (final (origin, mask, variant) in [
            (a, pair.seam.a, pair.variantA),
            (b, pair.seam.b, pair.variantB),
          ]) {
            canvas.save();
            canvas.translate(origin.dx, origin.dy);
            canvas.scale(pixels / GridTilePainter.unit);
            GridTilePainter.paintTile(
              canvas,
              ui.Offset.zero,
              TileLayer.values.byName(profile.name),
              mask,
              variant: variant,
            );
            canvas.restore();
          }
          final mid = (a + b) / 2 + ui.Offset(pixels / 2, pixels / 2);
          final context =
              '${profile.name}/${pair.seam.a}:${pair.variantA}'
              '→${pair.seam.b}:${pair.variantB}/${d.name}';
          final solid =
              profile == TileProfile.floor || profile == TileProfile.wall;
          final horizontal = d.dx != 0;
          final along = horizontal ? mid.dx : mid.dy;
          final across = horizontal ? mid.dy : mid.dx;
          final section = TilePort.forProfile(profile).width * pixels;
          final halfSection = section / 2;
          // Probe every pixel intersecting the declared section, including the
          // fractional pixel at each edge. Three longitudinal columns include
          // the actual seam pixel even when the cell boundary is fractional.
          for (
            var transverse = (across - halfSection).floor();
            transverse < (across + halfSection).ceil();
            transverse++
          ) {
            final coverage = _overlap(
              transverse.toDouble(),
              transverse + 1.0,
              across - halfSection,
              across + halfSection,
            );
            if (solid && coverage < .999) continue;
            for (
              var longitudinal = along.floor() - 1;
              longitudinal <= along.floor() + 1;
              longitudinal++
            ) {
              probes.add((
                horizontal ? longitudinal : transverse,
                horizontal ? transverse : longitudinal,
                solid || pair.seam.connected ? coverage : 0,
                '$context section pixel $transverse',
              ));
            }
          }
        }
        final picture = recorder.endRecording();
        final image = await picture.toImage(width, height);
        final bytes = (await image.toByteData(
          format: ui.ImageByteFormat.rawRgba,
        ))!;
        for (final (x, y, coverage, context) in probes) {
          final alpha = bytes.getUint8((y * width + x) * 4 + 3);
          expect(
            alpha,
            coverage > 0
                ? greaterThanOrEqualTo(
                    math.max(1, (coverage * 255 - 45).floor()),
                  )
                : 0,
            reason:
                '$context: ${coverage > 0 ? 'construction section gap' : 'closed-port leak'} at $pixels px ($x,$y)',
          );
        }
        image.dispose();
        picture.dispose();
      }
    }, timeout: const Timeout(Duration(minutes: 2)));
  }

  for (final pixels in [14.0, 32.0, 44 / 3, 88 / 3]) {
    test('production corner, T, X and four-cell joins remain solid at $pixels px', () async {
      final neighborhoods = <String, Set<Cell>>{
        'four-cell corner': {
          const Cell(0, 0),
          const Cell(1, 0),
          const Cell(0, 1),
          const Cell(1, 1),
        },
        'inside and outside L corners': {
          const Cell(1, 0),
          const Cell(1, 1),
          const Cell(2, 1),
        },
        'T junction': {
          const Cell(1, 0),
          const Cell(0, 1),
          const Cell(1, 1),
          const Cell(2, 1),
        },
        'X junction': {
          const Cell(1, 0),
          const Cell(0, 1),
          const Cell(1, 1),
          const Cell(2, 1),
          const Cell(1, 2),
        },
      };
      for (final profile in TileProfile.values) {
        for (final neighborhood in neighborhoods.entries) {
          for (var variant = 0; variant < 2; variant++) {
            // A fractional translation catches joins that happen to pass only
            // when every tile edge sits on the integer pixel lattice.
            const offset = ui.Offset(3.25, 3.625);
            final side = (pixels * 3 + 8).ceil();
            final recorder = ui.PictureRecorder();
            final canvas = ui.Canvas(recorder);
            final inkRects = <ui.Rect>[];
            for (final cell in neighborhood.value) {
              final origin =
                  offset + ui.Offset(cell.x * pixels, cell.y * pixels);
              final mask = TileConnections.maskFor(cell, neighborhood.value);
              canvas.save();
              canvas.translate(origin.dx, origin.dy);
              canvas.scale(pixels / GridTilePainter.unit);
              GridTilePainter.paintTile(
                canvas,
                ui.Offset.zero,
                TileLayer.values.byName(profile.name),
                mask,
                variant: variant,
              );
              canvas.restore();
              if (profile == TileProfile.floor || profile == TileProfile.wall) {
                inkRects.add(origin & ui.Size.square(pixels));
              } else {
                final center = origin + ui.Offset(pixels / 2, pixels / 2);
                final half = TilePort.forProfile(profile).width * pixels / 2;
                for (final direction in Direction.cardinals) {
                  if (mask & directionBit(direction) == 0) continue;
                  final end =
                      center +
                      ui.Offset(
                        direction.dx * pixels / 2,
                        direction.dy * pixels / 2,
                      );
                  inkRects.add(
                    direction.dx == 0
                        ? ui.Rect.fromLTRB(
                            center.dx - half,
                            math.min(center.dy, end.dy),
                            center.dx + half,
                            math.max(center.dy, end.dy),
                          )
                        : ui.Rect.fromLTRB(
                            math.min(center.dx, end.dx),
                            center.dy - half,
                            math.max(center.dx, end.dx),
                            center.dy + half,
                          ),
                  );
                }
              }
            }
            final picture = recorder.endRecording();
            final image = await picture.toImage(side, side);
            final bytes = (await image.toByteData(
              format: ui.ImageByteFormat.rawRgba,
            ))!;
            var checked = 0;
            for (var y = 0; y < side; y++) {
              for (var x = 0; x < side; x++) {
                final solid =
                    profile == TileProfile.floor || profile == TileProfile.wall;
                double coverage;
                if (solid) {
                  // Sum disjoint cell coverage: four rectangles that meet at a
                  // corner together cover that pixel, even if each covers only
                  // a fraction. This catches the corner-hole failure directly.
                  coverage = inkRects.fold(
                    0,
                    (sum, rect) => sum + _pixelCoverage(rect, x, y),
                  );
                  if (coverage < .999) continue;
                } else {
                  // A maximum is a conservative lower bound for the union of
                  // overlapping branches, without double counting a T/X hub.
                  coverage = inkRects.fold(
                    0,
                    (best, rect) => math.max(best, _pixelCoverage(rect, x, y)),
                  );
                  if (coverage < .20) continue;
                }
                final alpha = bytes.getUint8((y * side + x) * 4 + 3);
                expect(
                  alpha,
                  greaterThanOrEqualTo(
                    solid ? 250 : math.max(1, (coverage * 255 - 45).floor()),
                  ),
                  reason:
                      '${profile.name} ${neighborhood.key} variant $variant at $pixels px: gap at $x,$y with expected coverage $coverage',
                );
                checked++;
              }
            }
            expect(checked, greaterThan(10));
            image.dispose();
            picture.dispose();
          }
        }
      }
    }, timeout: const Timeout(Duration(minutes: 2)));
  }

  test(
    'painted structure and masks agree at door banks and cell centers',
    () async {
      for (final family in LocationFamily.values) {
        for (final seed in [40, 41, 42, 43]) {
          final location = GridLocation.generate(family: family, seed: seed);
          const unit = 16.0;
          final recorder = ui.PictureRecorder();
          final canvas = ui.Canvas(recorder);
          GridLocationPainter(
            location: location,
            view: FrameworkView.structure,
          ).paint(
            canvas,
            ui.Size(location.columns * unit, location.rows * unit),
          );
          final picture = recorder.endRecording();
          final image = await picture.toImage(
            location.columns * 16,
            location.rows * 16,
          );
          final data = (await image.toByteData(
            format: ui.ImageByteFormat.rawRgba,
          ))!;
          for (final door in location.doors) {
            for (final cell in [...door.cellsA, ...door.cellsB]) {
              final x = cell.x * 16 + 8, y = cell.y * 16 + 8;
              final offset = (y * image.width + x) * 4;
              expect(
                data.getUint8(offset),
                greaterThan(185),
                reason: '$family/$seed door passage painted over at $cell',
              );
            }
          }
          image.dispose();
          picture.dispose();
        }
      }
    },
  );
}

double _overlap(double a0, double a1, double b0, double b1) =>
    math.max(0, math.min(a1, b1) - math.max(a0, b0));

double _pixelCoverage(ui.Rect rect, int x, int y) =>
    _overlap(x.toDouble(), x + 1.0, rect.left, rect.right) *
    _overlap(y.toDouble(), y + 1.0, rect.top, rect.bottom);
