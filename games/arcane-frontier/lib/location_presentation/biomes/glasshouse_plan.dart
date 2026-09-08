import 'dart:math' as math;
import 'dart:ui' as ui;

import '../../location_framework/conservatory_layers.dart';
import '../../location_framework/grid_location.dart';
import '../core/biome.dart';
import '../core/geometry.dart';
import '../core/plan.dart';
import 'glasshouse.dart';

/// Deterministic biome recipe. No painting or navigation mutation occurs here.
LocationVisualPlan planGlasshouse(
  SceneGeometry geometry,
  ConservatoryLayers layers,
) {
  final random = math.Random(layers.location.seed ^ 0x4731);
  final wear = <SceneDrawing>[];
  for (var i = 0; i < 110; i++) {
    final p = ui.Offset(
      random.nextDouble() * geometry.bounds.right,
      random.nextDouble() * geometry.bounds.bottom,
    );
    final radius = 38 + random.nextDouble() * 113;
    wear.add(
      RadialDrawing(
        center: p,
        radius: radius,
        color: i % 3 == 0
            ? const ui.Color(0x34546843)
            : const ui.Color(0x28745136),
      ),
    );
  }
  for (var i = 0; i < 12; i++) {
    wear.add(
      RadialDrawing(
        center: ui.Offset(97 + i * 113.0, 73 + (i * 197 % 811).toDouble()),
        radius: 77,
        color: const ui.Color(0x54fff1c3),
        rotation: -.48,
        verticalScale: 3.4,
      ),
    );
  }
  for (var i = 0; i < 33; i++) {
    var p = ui.Offset(
      random.nextDouble() * geometry.bounds.right,
      random.nextDouble() * geometry.bounds.bottom,
    );
    final path = ui.Path()..moveTo(p.dx, p.dy);
    for (var j = 0; j < 5; j++) {
      final next =
          p +
          ui.Offset(
            13 + random.nextDouble() * 21,
            -17 + random.nextDouble() * 37,
          );
      path.quadraticBezierTo(p.dx + 12, p.dy - 8, next.dx, next.dy);
      p = next;
    }
    wear.add(PathDrawing(path, color: const ui.Color(0x4853483a), width: .6));
  }
  final paths = <PathBatch>[];
  for (final system in [layers.irrigation, layers.roots]) {
    final byCell = {for (final tile in system) tile.cell: tile};
    final segments = <SupportedPath>[];
    for (final tile in system) {
      for (final d in [Direction.east, Direction.south]) {
        if (tile.mask & directionBit(d) == 0 ||
            !byCell.containsKey(tile.cell.toward(d))) {
          continue;
        }
        final a = SceneGeometry.center(tile.cell),
            b = SceneGeometry.center(tile.cell.toward(d));
        segments.add(
          SupportedPath(
            ui.Path()
              ..moveTo(a.dx, a.dy - 8)
              ..quadraticBezierTo(
                (a.dx + b.dx) / 2 + 3,
                (a.dy + b.dy) / 2 - 12,
                b.dx,
                b.dy - 8,
              ),
            [tile.cell, tile.cell.toward(d)],
          ),
        );
      }
    }
    final roots = identical(system, layers.roots);
    paths.add(
      PathBatch(
        segments: segments,
        strokes: [
          StrokeStyle(
            roots ? const ui.Color(0xff393f25) : const ui.Color(0xff554d34),
            roots ? 5 : 4,
            cap: ui.StrokeCap.round,
          ),
          StrokeStyle(
            roots ? const ui.Color(0xff797849) : const ui.Color(0xffae955e),
            1.1,
            offset: const ui.Offset(-.7, -1),
          ),
        ],
      ),
    );
  }
  final groups = <String, List<Cell>>{};
  for (final plant in layers.planting) {
    groups
        .putIfAbsent(plant.runId ?? plant.obstacleId ?? plant.id, () => [])
        .add(plant.cell);
  }
  final plantingByCell = {for (final p in layers.planting) p.cell: p};
  final decorations = <DecorationPlacement>[];
  for (final entry in groups.entries) {
    final cells = entry.value
      ..sort((a, b) => a.y == b.y ? a.x.compareTo(b.x) : a.y.compareTo(b.y));
    final rng = math.Random(
      entry.key.codeUnits.fold(layers.location.seed, (a, b) => a * 31 + b) &
          0x7fffffff,
    );
    var distance = 0.0;
    for (var i = 0; i < cells.length; i++) {
      distance += i == 0
          ? 70
          : (SceneGeometry.center(cells[i]) -
                    SceneGeometry.center(cells[i - 1]))
                .distance;
      if (distance < 53) {
        continue;
      }
      distance = 0;
      final p =
          SceneGeometry.center(cells[i]) +
          ui.Offset(rng.nextDouble() * 13 - 6, rng.nextDouble() * 9 - 5);
      final plant = plantingByCell[cells[i]]!;
      final trellis = plant.kind == ConservatoryPlantKind.wallTrellis;
      final height = (trellis ? 34 : 30) + rng.nextDouble() * 17;
      final angle = rng.nextDouble() * .65 - .32;
      decorations.add(
        DecorationPlacement(
          id: plant.id,
          footprint: [plant.cell],
          supports: [plant.cell, plant.supportCell],
          drawing: SpriteDrawing(
            asset: trellis ? 'seamless_study/ivy' : 'seamless_study/fern',
            anchor: p,
            height: height,
            rotation: angle,
            mirror: i.isOdd,
            lift: 3,
            bottomOverlap: 8,
            shadowColor: const ui.Color(0x5817251c),
            shadowWidthFactor: .6,
            shadowHeight: 9,
            shadowOffset: const ui.Offset(0, 4),
            shadowBlur: 4,
          ),
        ),
      );
    }
  }
  final moss = ui.Path();
  for (final metric in CellRegion(geometry.structure).path.computeMetrics()) {
    for (var t = 17.0; t < metric.length; t += 91) {
      moss.addOval(
        ui.Rect.fromCenter(
          center: metric.getTangentForOffset(t)!.position,
          width: 71,
          height: 43,
        ),
      );
    }
  }
  return LocationVisualPlan(
    biomeId: glasshouseBiome.id,
    surfaces: [
      SurfaceDrawing(
        SurfaceRole.ground,
        SceneStage.base,
        CompoundDrawing(wear),
      ),
      SurfaceDrawing(
        SurfaceRole.structure,
        SceneStage.complete,
        PathDrawing(moss, color: const ui.Color(0x53586930), blur: 11),
      ),
    ],
    paths: paths,
    decorations: decorations,
    objects: [
      for (final entry in geometry.objectFootprints.entries)
        ObjectPlacement(
          id: entry.key,
          footprint: entry.value,
          anchor: SceneGeometry.center(entry.value.first),
        ),
    ],
  )..validate(geometry, glasshouseBiome);
}
