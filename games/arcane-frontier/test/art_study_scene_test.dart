import 'package:arcane_frontier/art_study/location_scene.dart';
import 'package:flutter_test/flutter_test.dart';

List<Object> signature(StudyScene scene) => [
  scene.base,
  if (scene.architecture case final architecture?)
    [
      architecture.layout,
      architecture.floor.getBounds(),
      for (final wall in architecture.walls)
        [wall.start, wall.end, wall.height],
      for (final opening in architecture.openings) opening.bounds,
    ],
  for (final region in scene.regions) [region.asset, region.points],
  for (final route in scene.routes) [route.width, route.points],
  for (final object in scene.placements)
    [
      object.asset,
      object.foot,
      object.bounds,
      object.interactionBounds,
      object.underlay,
      object.supportPoints,
    ],
];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  for (final biome in StudyBiome.values) {
    test('${biome.name}: seeded geometry and placement are reproducible', () {
      expect(
        signature(StudyScene.generate(biome, 41)),
        signature(StudyScene.generate(biome, 41)),
      );
      expect(
        signature(StudyScene.generate(biome, 41)),
        isNot(signature(StudyScene.generate(biome, 42))),
      );
    });

    test('${biome.name}: clear targets and connected routes over 60 seeds', () {
      for (var seed = 0; seed < 60; seed++) {
        final scene = StudyScene.generate(biome, seed);
        final world = Offset.zero & scene.size;
        final indoor = scene.architecture != null;
        expect(scene.interactables.length, indoor ? 3 : 6);
        expect(scene.placements.length, lessThan(100));
        expect(
          scene.placements
              .where((p) => p.underlay)
              .every((p) => !p.interactive),
          isTrue,
        );
        for (final object in scene.interactables) {
          final context = '${biome.name}/${object.id}, seed $seed';
          expect(
            world.contains(object.bounds.topLeft),
            isTrue,
            reason: context,
          );
          expect(
            world.contains(object.bounds.bottomRight),
            isTrue,
            reason: context,
          );
          expect(
            world.contains(object.interactionBounds.topLeft),
            isTrue,
            reason: context,
          );
          expect(
            world.contains(object.interactionBounds.bottomRight),
            isTrue,
            reason: context,
          );
          expect(
            object.interactionBounds.width * 360 / scene.size.width,
            greaterThanOrEqualTo(48),
            reason: context,
          );
          expect(
            object.interactionBounds.height * 360 / scene.size.width,
            greaterThanOrEqualTo(48),
            reason: context,
          );
          expect(
            object.interactionBounds.contains(object.cueCenter),
            isTrue,
            reason: 'The visible cue must activate its object: $context',
          );
          expect(
            scene.routes.any((r) => r.near(object.accessPoint)),
            isTrue,
            reason: context,
          );
          expect(
            scene.routeSurface.contains(object.accessPoint),
            isTrue,
            reason: 'A control needs a connected approach: $context',
          );
          for (final other in scene.interactables) {
            if (identical(object, other)) continue;
            expect(
              object.interactionBounds
                  .inflate(indoor ? 12 : 0)
                  .overlaps(other.interactionBounds.inflate(indoor ? 12 : 0)),
              isFalse,
              reason: '$context crowds ${other.id}',
            );
            if (!indoor) {
              expect(
                object.bounds.inflate(16).overlaps(other.bounds.inflate(16)),
                isFalse,
              );
            }
          }
          for (final decoration in scene.placements.where(
            (p) => !p.interactive && !p.underlay,
          )) {
            final protected = indoor ? object.interactionBounds : object.bounds;
            expect(
              decoration.bounds.overlaps(protected.inflate(24)),
              isFalse,
              reason: '${decoration.asset} hides $context',
            );
          }
          if (scene.architecture case final architecture?) {
            for (final support in object.supportPoints) {
              expect(
                architecture.walkable.contains(support),
                isTrue,
                reason:
                    '${object.id} furniture base leaves the dry room at $support, seed $seed',
              );
            }
            expect(
              architecture.walkable.contains(object.accessPoint),
              isTrue,
              reason:
                  '$context needs dry accessible floor at ${object.accessPoint}',
            );
            for (final wall in architecture.walls) {
              expect(
                wall.overlaps(object.interactionBounds.inflate(12)),
                isFalse,
                reason:
                    '$context at ${object.interactionBounds} is hidden by '
                    '${wall.start} -> ${wall.end}, height ${wall.height}',
              );
            }
          }
        }
        final main = scene.routes.first;
        for (final branch in scene.routes.skip(1)) {
          expect(main.near(branch.points.first), isTrue);
        }
        for (final route in scene.routes) {
          expect(route.path.computeMetrics().length, 1);
          if (scene.architecture case final architecture?) {
            for (final sample in route.samples.where(world.contains)) {
              expect(
                architecture.walkable.contains(sample),
                isTrue,
                reason:
                    '${biome.name} route crosses wall/water at $sample, seed $seed',
              );
            }
          }
          for (var i = 1; i < route.samples.length; i++) {
            expect(
              (route.samples[i] - route.samples[i - 1]).distance,
              lessThan(route.width / 2),
            );
          }
        }
        final depths = scene.placements.map((p) => p.foot.dy).toList();
        expect(depths, orderedEquals(depths.toList()..sort()));
      }
    });
  }

  for (final biome in StudyBiome.values.where((b) => b.index >= 3)) {
    test('${biome.name}: wall joins and supported portals remain closed over 60 seeds', () {
      for (var seed = 0; seed < 60; seed++) {
        final architecture = StudyScene.generate(biome, seed).architecture!;
        expect(architecture.joints.length, greaterThanOrEqualTo(8));
        for (final joint in architecture.joints) {
          expect(
            architecture.wallMass.contains(joint.seamCenter),
            isTrue,
            reason:
                '${biome.name} has a ground gap at ${joint.inner}, seed $seed',
          );
          expect(
            architecture.wallProjection.contains(joint.transitionCenter),
            isTrue,
            reason:
                '${biome.name} has an open height transition at ${joint.inner}, seed $seed',
          );
        }
        expect(architecture.portals, isNotEmpty);
        for (final fitting in architecture.fittings.where(
          (f) => f.kind == 'pipe',
        )) {
          final a = fitting.centerline[0];
          final b = fitting.centerline[1];
          final center = (a + b) / 2;
          final delta = b - a;
          final normal = Offset(delta.dy, -delta.dx) / delta.distance;
          expect(
            fitting.surface.contains(center + normal * (fitting.width / 2 - 1)),
            isTrue,
          );
          expect(
            fitting.surface.contains(center - normal * (fitting.width / 2 - 1)),
            isTrue,
          );
          expect(
            fitting.surface.contains(center + normal * (fitting.width / 2 + 1)),
            isFalse,
            reason:
                'Installed pipes must retain their actual specified diameter',
          );
        }
        for (final fitting in architecture.fittings.where(
          (f) => f.kind == 'timber' || f.kind == 'grate',
        )) {
          final a = fitting.centerline[0];
          final delta = fitting.centerline[1] - a;
          expect(
            fitting.surface.contains(a - delta / delta.distance),
            isFalse,
            reason: 'Installed decking and grates have square ends',
          );
        }
        for (final portal in architecture.portals) {
          expect(
            portal.artFoot.dx - portal.artSize.width / 2,
            greaterThanOrEqualTo(0),
          );
          expect(
            portal.artFoot.dx + portal.artSize.width / 2,
            lessThanOrEqualTo(StudyScene.worldSize.width),
          );
          expect(
            portal.artFoot.dy - portal.artSize.height,
            greaterThanOrEqualTo(0),
          );
          for (final part in [...portal.jambs, portal.lintel]) {
            expect(
              part.projected.getBounds().top,
              greaterThanOrEqualTo(0),
              reason: 'Complete doorway mass, including cap depth, must fit the camera',
            );
          }
          expect(portal.jambs.length, 2);
          expect(
            portal.lintel.footprint.computeMetrics(),
            isEmpty,
            reason: 'The overhead header must leave the floor traversable',
          );
          expect(portal.threshold.contains(portal.clearance.center), isTrue);
          for (final x in [
            portal.clearance.left + 20,
            portal.clearance.center.dx,
            portal.clearance.right - 20,
          ]) {
            final center = Offset(x, portal.clearance.center.dy);
            expect(
              architecture.walkable.contains(center),
              isTrue,
              reason: '${portal.id} has no actual clear opening at $center',
            );
          }
          for (final jamb in portal.jambs) {
            expect(
              architecture.wallMass.contains(
                (jamb.start + jamb.end) / 2 + const Offset(0, -10),
              ),
              isTrue,
            );
            expect(jamb.height, greaterThan(80));
            expect(
              portal.lintel.overlaps(jamb.cap.getBounds()),
              isTrue,
              reason: 'An arch must bear on its posts',
            );
          }
        }
      }
    });

    test(
      '${biome.name}: two structural plans retain identity without their station',
      () {
        final a = StudyScene.generate(biome, 41);
        final b = StudyScene.generate(biome, 42);
        expect(a.architecture!.layout, isNot(b.architecture!.layout));
        expect(
          a.architecture!.openings.map((o) => o.bounds),
          isNot(b.architecture!.openings.map((o) => o.bounds)),
        );
        final prefix = switch (biome) {
          StudyBiome.buriedConservatory => 'conservatory',
          StudyBiome.floodedArchiveVault => 'archive',
          _ => 'service',
        };
        for (var seed = 0; seed < 60; seed++) {
          final scene = StudyScene.generate(biome, seed);
          final station = scene.interactables.singleWhere(
            (p) => p.asset == '${prefix}_station',
          );
          expect(station.controlBounds, isNotNull);
          expect(station.supportPoints.length, 3);
          final supportXs = station.supportPoints.map((p) => p.dx).toList()
            ..sort();
          expect(
            supportXs.last - supportXs.first,
            greaterThan(station.width * .75),
          );
          expect(
            station.bounds.width,
            greaterThan(station.interactionBounds.width * 2),
          );
          expect(
            scene.placements.where(
              (p) => !p.interactive && p.asset == '${prefix}_edge',
            ),
            isNotEmpty,
          );
          expect(
            scene.placements.any((p) => p.asset == 'threshold_arch'),
            isTrue,
          );
          expect(scene.architecture!.fittings.length, greaterThanOrEqualTo(1));
          expect(scene.regions, isNotEmpty);
          expect(scene.architecture!.walls.any((w) => w.height >= 150), isTrue);
          expect(scene.architecture!.walls.any((w) => w.height <= 14), isTrue);
        }
      },
    );
  }

  test('accepted outdoor compositions continue reusing the six-object kit', () {
    final scenes = StudyBiome.values
        .take(3)
        .map((b) => StudyScene.generate(b, 41))
        .toList();
    for (var i = 0; i < scenes.length; i++) {
      for (var j = i + 1; j < scenes.length; j++) {
        expect(signature(scenes[i]), isNot(signature(scenes[j])));
        expect(
          scenes[i].interactables.map((p) => p.asset).toSet(),
          scenes[j].interactables.map((p) => p.asset).toSet(),
        );
      }
    }
  });
}
