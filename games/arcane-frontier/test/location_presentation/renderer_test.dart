import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:arcane_frontier/campaign/campaign_content.dart';
import 'package:arcane_frontier/location_framework/conservatory_layers.dart';
import 'package:arcane_frontier/location_framework/grid_location.dart';
import 'package:arcane_frontier/location_presentation/adapters/grid_scene_geometry.dart';
import 'package:arcane_frontier/location_presentation/biomes/glasshouse.dart';
import 'package:arcane_frontier/location_presentation/biomes/glasshouse_plan.dart';
import 'package:arcane_frontier/location_presentation/production.dart';
import 'package:flutter_test/flutter_test.dart';

import 'test_biome.dart';

Future<Uint8List> pixels(
  LocationRenderer renderer, {
  Iterable<SceneContent> content = const [],
  int size = 256,
}) async {
  final recorder = ui.PictureRecorder();
  final canvas = ui.Canvas(recorder);
  renderer.paint(canvas, SceneStage.complete);
  renderer.paintContent(canvas, content);
  final picture = recorder.endRecording();
  final image = await picture.toImage(size, size);
  final bytes = (await image.toByteData(format: ui.ImageByteFormat.rawRgba))!
      .buffer
      .asUint8List();
  image.dispose();
  picture.dispose();
  return bytes;
}

Future<Map<String, ui.Image>> loadAssets() async {
  final result = <String, ui.Image>{};
  for (final e in glasshouseBiome.assets.entries) {
    final codec = await ui.instantiateImageCodec(
      File(e.value.path).readAsBytesSync(),
    );
    result[e.key] = (await codec.getNextFrame()).image;
    codec.dispose();
  }
  return result;
}

SceneGeometry smallGeometry({
  Iterable<Cell> solids = const [Cell(3, 3)],
  Set<Cell> routes = const {},
  Set<Cell> clearance = const {},
  Map<String, Set<Cell>> objects = const {},
}) {
  final all = {
    for (var y = 0; y < 8; y++)
      for (var x = 0; x < 8; x++) Cell(x, y),
  };
  return SceneGeometry(
    columns: 8,
    rows: 8,
    ground: all.difference(solids.toSet()),
    structure: solids,
    walk: all.difference(solids.toSet()),
    collision: solids,
    routes: routes,
    interactionClearance: clearance,
    doors: const [],
    objectFootprints: objects,
  );
}

LocationVisualPlan emptyPlan({
  Iterable<DecorationPlacement> decorations = const [],
  Iterable<PathBatch> paths = const [],
  Iterable<ObjectPlacement> objects = const [],
}) => LocationVisualPlan(
  biomeId: testBiome().id,
  surfaces: const [],
  paths: paths,
  decorations: decorations,
  objects: objects,
);

class ColorDrawing extends SceneDrawing {
  const ColorDrawing(this.color, this.rect);
  final ui.Color color;
  final ui.Rect rect;
  @override
  void paint(ui.Canvas c, Map<String, ui.Image> images) =>
      c.drawRect(rect, ui.Paint()..color = color);
}

class FailingDrawing extends SceneDrawing {
  const FailingDrawing();
  @override
  void paint(ui.Canvas c, Map<String, ui.Image> images) {
    throw StateError('test recipe failure');
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('east/west doorway depth is invariant under bank ordering', () async {
    final a = [const Cell(3, 2), const Cell(3, 3), const Cell(3, 4)];
    final b = [for (final c in a) c.toward(Direction.east)];
    final all = smallGeometry(solids: []).cells;
    SceneGeometry geometry(bool reversed) => SceneGeometry(
      columns: 8,
      rows: 8,
      ground: all,
      structure: [],
      walk: all,
      collision: [],
      routes: [],
      interactionClearance: [],
      doors: [
        SceneDoorway(
          id: 'door',
          direction: Direction.east,
          bankA: reversed ? a.reversed : a,
          bankB: reversed ? b.reversed : b,
        ),
      ],
    );
    final normal = geometry(false), reversed = geometry(true);
    expect(normal.doors.single.depthRow, 4);
    expect(reversed.doors.single.depthRow, 4);
    final first = LocationRenderer(
      geometry: normal,
      biome: testBiome(),
      plan: emptyPlan(),
      images: {},
    );
    final second = LocationRenderer(
      geometry: reversed,
      biome: testBiome(),
      plan: emptyPlan(),
      images: {},
    );
    first.updateKnowledge(all, {});
    second.updateKnowledge(all, {});
    final content = [
      for (final c in a)
        SceneContent(
          supports: [c],
          draw: (canvas) => canvas.drawRect(
            ui.Rect.fromLTWH(115, c.y * 32 - 20, 25, 40),
            ui.Paint()..color = const ui.Color(0xff00ff00),
          ),
        ),
    ];
    expect(
      await pixels(first, content: content),
      orderedEquals(await pixels(second, content: content)),
    );
    first.dispose();
    second.dispose();
  });
  test('material shaders are owned, borrowed images survive and failed recipes dispose caches', () async {
    final images = await loadAssets();
    addTearDown(() {
      for (final image in images.values) {
        image.dispose();
      }
    });
    final g = smallGeometry();
    LocationVisualPlan plan(SceneDrawing drawing) => LocationVisualPlan(
      biomeId: glasshouseBiome.id,
      surfaces: [SurfaceDrawing(SurfaceRole.ground, SceneStage.base, drawing)],
      paths: [],
      decorations: [],
      objects: [],
    );
    final good = LocationRenderer(
      geometry: g,
      biome: glasshouseBiome,
      plan: plan(const ColorDrawing(ui.Color(0xffffffff), ui.Rect.zero)),
      images: images,
    );
    expect(good.cacheStats.liveShaders, 3);
    good.dispose();
    expect(good.cacheStats.liveShaders, 0);
    expect(good.cacheStats.livePictures, 0);
    expect(
      () => LocationRenderer(
        geometry: g,
        biome: glasshouseBiome,
        plan: plan(const FailingDrawing()),
        images: images,
      ),
      throwsStateError,
    );
    expect(await images.values.first.toByteData(), isNotNull);
    final bad = LocationRenderer(
      geometry: g,
      biome: testBiome(),
      plan: emptyPlan(
        decorations: [
          DecorationPlacement(
            id: 'bad',
            footprint: [const Cell(3, 3)],
            supports: [const Cell(3, 3)],
            drawing: const FailingDrawing(),
          ),
        ],
      ),
      images: {},
    );
    expect(() => bad.updateKnowledge(g.cells, {}), throwsStateError);
    expect(bad.cacheStats.disposed, isTrue);
    expect(bad.cacheStats.livePictures, 0);
    expect(bad.cacheStats.liveShaders, 0);
  });

  test(
    'explicit biome, supported projection and asset declarations fail closed',
    () {
      expect(() => productionBiomes.require(null), throwsArgumentError);
      expect(() => productionBiomes.require(''), throwsArgumentError);
      expect(
        () => productionBiomes.require(testBiome().id),
        throwsArgumentError,
      );
      expect(
        productionBiomes.ids,
        orderedEquals([
          'field-refuge',
          'buried-glasshouse',
          'breached-service-court',
        ]),
      );
      expect(
        () => testBiome(projection: SceneProjection.isometric),
        throwsUnsupportedError,
      );
      expect(
        () => BiomeRegistry([testBiome(), testBiome()]),
        throwsArgumentError,
      );
      expect(
        () => const WorldMaterial.image(
          asset: null,
          size: null,
          rotation: 0,
          offset: ui.Offset.zero,
        ).paint({}),
        throwsArgumentError,
      );
      expect(
        () => const StrokeStyle(ui.Color(0xff000000), double.nan).validate(),
        throwsArgumentError,
      );
      expect(
        () => LocationRenderer(
          geometry: smallGeometry(),
          biome: glasshouseBiome,
          plan: LocationVisualPlan(
            biomeId: glasshouseBiome.id,
            surfaces: [],
            paths: [],
            decorations: [],
            objects: [],
          ),
          images: {},
        ),
        throwsArgumentError,
      );
    },
  );
  test(
    'geometry and contours are defensively owned; invalid apertures fail',
    () {
      final source = {const Cell(0, 0), const Cell(1, 0)};
      final region = CellRegion(source);
      source.clear();
      region.path.reset();
      expect(region.cells, hasLength(2));
      expect(region.path.contains(const ui.Offset(16, 16)), isTrue);
      expect(() => region.cells.clear(), throwsUnsupportedError);
      final g = smallGeometry();
      expect(() => g.walk.clear(), throwsUnsupportedError);
      expect(
        () => SceneDoorway(
          id: 'bad',
          direction: Direction.south,
          bankA: [const Cell(0, 0), const Cell(2, 0)],
          bankB: [const Cell(0, 1), const Cell(2, 1)],
        ),
        throwsUnsupportedError,
      );
    },
  );
  test('both biomes render branching, loop and spine over multiple seeds without topology mutation', () async {
    final images = await loadAssets();
    addTearDown(() {
      for (final image in images.values) {
        image.dispose();
      }
    });
    final signatures = <String>{};
    for (final family in LocationFamily.values) {
      for (final seed in [17, 41, 82]) {
        final layers = ConservatoryLayers.generate(family: family, seed: seed);
        final before = jsonEncode(layers.location.toJson());
        final geometry = sceneGeometryFromGrid(layers.location);
        final plans = [
          planGlasshouse(geometry, layers),
          testPlan(geometry, seed),
        ];
        for (var i = 0; i < 2; i++) {
          final biome = i == 0 ? glasshouseBiome : testBiome();
          final renderer = LocationRenderer(
            geometry: geometry,
            biome: biome,
            plan: plans[i],
            images: i == 0 ? images : {},
          );
          final repeat = LocationRenderer(
            geometry: geometry,
            biome: biome,
            plan: i == 0
                ? planGlasshouse(geometry, layers)
                : testPlan(geometry, seed),
            images: i == 0 ? images : {},
          );
          renderer.updateKnowledge(geometry.cells, {});
          repeat.updateKnowledge(geometry.cells, {});
          final a = await pixels(renderer, size: 320),
              b = await pixels(repeat, size: 320);
          expect(
            a,
            orderedEquals(b),
            reason: '$family/$seed/${biome.id} deterministic raster',
          );
          signatures.add(base64Encode(a));
          expect(renderer.geometry.walk, unorderedEquals(layers.location.walk));
          expect(
            renderer.geometry.collision,
            unorderedEquals(layers.location.collision),
          );
          for (final d in plans[i].decorations) {
            expect(
              d.footprint.intersection(geometry.protectedFootprints),
              isEmpty,
            );
          }
          renderer.dispose();
          repeat.dispose();
          expect(renderer.cacheStats.livePictures, 0);
        }
        expect(jsonEncode(layers.location.toJson()), before);
      }
    }
    expect(signatures.length, greaterThanOrEqualTo(12));
  });
  test('test-only salt foundry location explicitly selects its biome and renders semantic content', () async {
    // This is deliberately a test-local registry: salt-foundry proves the
    // public compositor seam without becoming production game content.
    final biome = BiomeRegistry([testBiome()]).require('test-salt-foundry');
    expect(() => productionBiomes.require(biome.id), throwsArgumentError);

    // Loop/82 differs from the accepted Glasshouse branching/41 baseline.
    final layers = ConservatoryLayers.generate(
      family: LocationFamily.loop,
      seed: 82,
    );
    final console = layers.location.fixtures.first;
    final geometry = sceneGeometryFromGrid(
      layers.location,
      objectFootprints: {
        'salt-survey-console': {console.mount},
      },
    );
    final plan = testPlan(geometry, 82);
    final renderer = LocationRenderer(
      geometry: geometry,
      biome: biome,
      plan: plan,
      images: {},
    );
    addTearDown(renderer.dispose);

    renderer.updateKnowledge(geometry.cells, {});
    final raster = await pixels(
      renderer,
      content: [
        SceneContent(
          supports: [console.approach],
          draw: (canvas) => canvas.drawCircle(
            SceneGeometry.center(console.approach),
            6,
            ui.Paint()..color = const ui.Color(0xffffee8a),
          ),
        ),
      ],
    );
    expect(raster, isNotEmpty);
    expect(
      plan.objects['salt-survey-console']!.anchor,
      SceneGeometry.center(console.mount),
    );
    expect(geometry.walk, unorderedEquals(layers.location.walk));
    expect(geometry.collision, unorderedEquals(layers.location.collision));
  });
  test('production campaign objects retain anchors and interaction routes', () {
    final manifest = CampaignGenerator.generate(
      'owner-first-expedition-v1',
      history: HistoryFamily.inheritedDebt,
      transform: LayoutTransform.identity,
    );
    final location = CampaignPack(manifest)
        .locations[CampaignSiteId.glasshouse]!;
    final geometry = sceneGeometryFromGrid(
      location.layers.location,
      objectFootprints: {
        for (final p in location.points.values) p.id: {p.cell},
      },
    );
    final plan = planGlasshouse(geometry, location.layers);
    for (final p in location.points.values) {
      expect(plan.objects[p.id]!.anchor, SceneGeometry.center(p.cell));
    }
    expect(
      geometry.doors.every(
        (d) => geometry.protectedFootprints.containsAll(d.supports),
      ),
      isTrue,
    );
    for (final f in location.layers.location.fixtures) {
      expect(geometry.interactionClearance, contains(f.approach));
    }
  });
  test('placement rejects doors, routes, interactions, moved objects and duplicate anchors', () {
    const c = Cell(3, 3);
    DecorationPlacement decoration(Cell cell) => DecorationPlacement(
      id: 'd',
      footprint: [cell],
      supports: [cell],
      drawing: const ColorDrawing(ui.Color(0xffffffff), ui.Rect.zero),
    );
    for (final g in [
      smallGeometry(routes: {c}),
      smallGeometry(clearance: {c}),
      smallGeometry(
        objects: {
          'x': {c},
        },
      ),
    ]) {
      expect(
        () => emptyPlan(decorations: [decoration(c)]).validate(g, testBiome()),
        throwsArgumentError,
      );
    }
    expect(
      () =>
          emptyPlan(decorations: [decoration(const Cell(1, 1))])
              .validate(smallGeometry(), testBiome()),
      throwsArgumentError,
    );
    final g = smallGeometry(
      objects: {
        'x': {const Cell(1, 1)},
      },
    );
    expect(
      () => emptyPlan(
        objects: [
          ObjectPlacement(
            id: 'x',
            footprint: [const Cell(1, 1)],
            anchor: ui.Offset.zero,
          ),
        ],
      ).validate(g, testBiome()),
      throwsArgumentError,
    );
    final object = ObjectPlacement(
      id: 'x',
      footprint: [const Cell(1, 1)],
      anchor: const ui.Offset(48, 48),
    );
    expect(() => emptyPlan(objects: [object, object]), throwsArgumentError);
  });
  test('unknown structures, decorations, paths and actors cannot project into known pixels', () async {
    final known = {
      for (var y = 0; y < 8; y++)
        for (var x = 0; x < 3; x++) Cell(x, y),
    };
    final g = smallGeometry();
    final decorated = emptyPlan(
      decorations: [
        DecorationPlacement(
          id: 'hidden',
          footprint: [const Cell(3, 3)],
          supports: [const Cell(3, 3)],
          drawing: const ColorDrawing(
            ui.Color(0xffffffff),
            ui.Rect.fromLTWH(0, 0, 200, 200),
          ),
        ),
      ],
      paths: [
        PathBatch(
          segments: [
            SupportedPath(
              ui.Path()
                ..moveTo(16, 16)
                ..lineTo(100, 100),
              [const Cell(0, 0), const Cell(3, 3)],
            ),
          ],
          strokes: [const StrokeStyle(ui.Color(0xffffffff), 30)],
        ),
      ],
    );
    final a = LocationRenderer(
      geometry: g,
      biome: testBiome(),
      plan: decorated,
      images: {},
    );
    final b = LocationRenderer(
      geometry: smallGeometry(solids: {}),
      biome: testBiome(),
      plan: emptyPlan(),
      images: {},
    );
    a.updateKnowledge(known, {});
    b.updateKnowledge(known, {});
    var calls = 0;
    expect(
      await pixels(
        a,
        content: [
          SceneContent(
            supports: [const Cell(3, 3)],
            draw: (c) {
              calls++;
              c.drawPaint(ui.Paint()..color = const ui.Color(0xffffffff));
            },
          ),
        ],
      ),
      orderedEquals(await pixels(b)),
    );
    expect(calls, 0);
    // Empty knowledge paints only the topology-independent opaque backdrop.
    a.updateKnowledge({}, {});
    b.updateKnowledge({}, {});
    expect(await pixels(a), orderedEquals(await pixels(b)));
    a.dispose();
    b.dispose();
  });
  test(
    'foreground rows occlude northern actors and remain behind southern actors',
    () async {
      final g = smallGeometry();
      final r = LocationRenderer(
        geometry: g,
        biome: testBiome(),
        plan: emptyPlan(
          decorations: [
            DecorationPlacement(
              id: 'front',
              footprint: [const Cell(3, 3)],
              supports: [const Cell(3, 3)],
              drawing: const ColorDrawing(
                ui.Color(0xffff0000),
                ui.Rect.fromLTWH(96, 70, 32, 58),
              ),
            ),
          ],
        ),
        images: {},
      );
      r.updateKnowledge(g.cells, {});
      SceneContent actor(Cell footing) => SceneContent(
        supports: [footing],
        draw: (c) => c.drawRect(
          const ui.Rect.fromLTWH(100, 90, 20, 20),
          ui.Paint()..color = const ui.Color(0xff00ff00),
        ),
      );
      final north = await pixels(r, content: [actor(const Cell(3, 2))]);
      final south = await pixels(r, content: [actor(const Cell(3, 4))]);
      final index = (100 * 256 + 110) * 4;
      expect(north.sublist(index, index + 4), [255, 0, 0, 255]);
      expect(south.sublist(index, index + 4), [0, 255, 0, 255]);
      r.dispose();
    },
  );
  test(
    'knowledge caching, remembered actors, invalid updates and disposal',
    () async {
      final g = smallGeometry();
      final r = LocationRenderer(
        geometry: g,
        biome: testBiome(),
        plan: emptyPlan(),
        images: {},
      );
      r.updateKnowledge(g.cells, {});
      final stats = r.cacheStats;
      await pixels(r);
      r.updateKnowledge(Set.of(g.cells), {});
      expect(r.cacheStats.knowledgeBuilds, stats.knowledgeBuilds);
      expect(r.cacheStats.livePictures, stats.livePictures);
      r.updateKnowledge({const Cell(0, 0)}, g.cells);
      expect(r.cacheStats.knowledgeBuilds, stats.knowledgeBuilds);
      expect(r.cacheStats.visibilityUpdates, stats.visibilityUpdates + 1);
      var calls = 0;
      await pixels(
        r,
        content: [
          SceneContent(supports: [const Cell(1, 1)], draw: (_) => calls++),
        ],
      );
      expect(calls, 0);
      expect(
        () => r.updateKnowledge({const Cell(-1, 0)}, {}),
        throwsArgumentError,
      );
      expect(r.cacheStats.disposed, isFalse);
      r.updateKnowledge({const Cell(0, 0)}, {});
      expect(r.cacheStats.knowledgeBuilds, stats.knowledgeBuilds + 1);
      expect(r.cacheStats.baseBuilds, 1);
      r.dispose();
      r.dispose();
      expect(r.cacheStats.livePictures, 0);
      expect(() => r.updateKnowledge({}, {}), throwsStateError);
      final recorder = ui.PictureRecorder();
      expect(
        () => r.paint(ui.Canvas(recorder), SceneStage.base),
        throwsStateError,
      );
      recorder.endRecording().dispose();
    },
  );
}
