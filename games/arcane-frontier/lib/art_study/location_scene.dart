import 'dart:math' as math;
import 'dart:ui';

part 'location_interiors.dart';

enum StudyBiome {
  glasshouse,
  reedArchive,
  kilnOrchard,
  buriedConservatory,
  floodedArchiveVault,
  breachedServiceHall,
}

/// A complete, reproducible composition, separate from gameplay navigation.
class StudyScene {
  StudyScene._({
    required this.biome,
    required this.seed,
    required this.base,
    required List<StudyRegion> regions,
    required List<StudyRoute> routes,
    required List<StudyPlacement> placements,
    this.architecture,
  }) : regions = List.unmodifiable(regions),
       routes = List.unmodifiable(routes),
       routeSurface = routes
           .map((route) => route.surface)
           .reduce((a, b) => Path.combine(PathOperation.union, a, b)),
       placements = List.unmodifiable(placements),
       interactables = List.unmodifiable(
         placements.where((placement) => placement.interactive),
       );

  static const worldSize = Size(900, 1200);
  final StudyBiome biome;
  final int seed;
  final String base;
  final List<StudyRegion> regions;
  final List<StudyRoute> routes;
  final Path routeSurface;
  final List<StudyPlacement> placements;
  final List<StudyPlacement> interactables;
  final StudyArchitecture? architecture;
  Size get size => worldSize;

  factory StudyScene.generate(StudyBiome biome, int seed) {
    final random = math.Random(seed);
    double jitter(double range) => (random.nextDouble() - .5) * range * 2;
    Offset shift(Offset point, [double range = 22]) =>
        point + Offset(jitter(range), jitter(range));
    final regions = <StudyRegion>[];
    final routes = <StudyRoute>[];
    final placements = <StudyPlacement>[];
    void region(String asset, List<Offset> points, {double opacity = 1}) {
      regions.add(
        StudyRegion(asset, points.map((p) => shift(p, 28)).toList(), opacity),
      );
    }

    // Templates own large-scale composition; the seed alters contours,
    // landmark positions and clusters without destroying their clearings.
    late List<Offset> anchors;
    late List<Offset> banks;
    late String base;
    switch (biome) {
      case StudyBiome.buriedConservatory:
      case StudyBiome.floodedArchiveVault:
      case StudyBiome.breachedServiceHall:
        return _generateInterior(biome, seed);
      case StudyBiome.glasshouse:
        base = 'moss';
        region('earth', const [
          Offset(-80, 80),
          Offset(250, -80),
          Offset(610, 170),
          Offset(1000, 60),
          Offset(1000, 830),
          Offset(550, 1100),
          Offset(10, 1300),
          Offset(-110, 660),
        ], opacity: .55);
        region('water', const [
          Offset(600, 330),
          Offset(775, 270),
          Offset(990, 400),
          Offset(1030, 655),
          Offset(820, 805),
          Offset(640, 665),
          Offset(735, 510),
          Offset(595, 455),
        ]);
        region('water', const [
          Offset(-90, 560),
          Offset(125, 505),
          Offset(258, 590),
          Offset(205, 740),
          Offset(70, 810),
          Offset(-90, 960),
        ]);
        anchors = const [
          Offset(325, 225),
          Offset(600, 215),
          Offset(475, 505),
          Offset(365, 790),
          Offset(690, 950),
          Offset(300, 1070),
        ];
        banks = const [
          Offset(70, 200),
          Offset(130, 390),
          Offset(795, 170),
          Offset(835, 580),
          Offset(90, 970),
          Offset(820, 1160),
          Offset(610, 1200),
          Offset(180, 1210),
          Offset(480, 80),
        ];
      case StudyBiome.reedArchive:
        base = 'moss';
        region('earth', const [
          Offset(-100, 50),
          Offset(980, -50),
          Offset(910, 1190),
          Offset(150, 1310),
          Offset(20, 700),
        ], opacity: .5);
        region('water', const [
          Offset(-80, 330),
          Offset(150, 285),
          Offset(390, 420),
          Offset(590, 325),
          Offset(900, 400),
          Offset(1000, 760),
          Offset(745, 915),
          Offset(490, 750),
          Offset(210, 730),
          Offset(-90, 875),
        ]);
        region('moss', const [
          Offset(360, 445),
          Offset(590, 405),
          Offset(735, 500),
          Offset(715, 670),
          Offset(530, 745),
          Offset(345, 660),
        ]);
        anchors = const [
          Offset(215, 220),
          Offset(640, 230),
          Offset(495, 535),
          Offset(165, 895),
          Offset(695, 960),
          Offset(440, 1110),
        ];
        banks = const [
          Offset(20, 210),
          Offset(350, 110),
          Offset(850, 255),
          Offset(80, 535),
          Offset(820, 640),
          Offset(620, 760),
          Offset(30, 1120),
          Offset(820, 1180),
          Offset(570, 1210),
        ];
      case StudyBiome.kilnOrchard:
        base = 'earth';
        region('ash', const [
          Offset(15, 270),
          Offset(195, -35),
          Offset(650, 30),
          Offset(955, 225),
          Offset(835, 580),
          Offset(490, 755),
          Offset(125, 655),
        ], opacity: .56);
        region('moss', const [
          Offset(-80, 650),
          Offset(130, 760),
          Offset(150, 1000),
          Offset(485, 1240),
          Offset(-90, 1290),
        ], opacity: .8);
        region('moss', const [
          Offset(760, 770),
          Offset(1020, 610),
          Offset(1060, 1330),
          Offset(645, 1280),
          Offset(790, 1080),
        ], opacity: .75);
        anchors = const [
          Offset(285, 265),
          Offset(650, 250),
          Offset(475, 545),
          Offset(240, 830),
          Offset(710, 810),
          Offset(480, 1090),
        ];
        banks = const [
          Offset(50, 185),
          Offset(100, 580),
          Offset(750, 100),
          Offset(860, 505),
          Offset(80, 1110),
          Offset(840, 1150),
          Offset(525, 95),
          Offset(230, 1200),
        ];
    }
    anchors = anchors.map((point) => shift(point, 20)).toList();
    final kinds = [
      'valve',
      'specimen',
      'lectern',
      'lantern',
      'sentinel',
      'instrument',
    ];
    const labels = [
      'Allocation valve',
      'Specimen',
      'Research lectern',
      'Work lantern',
      'Rune sentinel',
      'Conservatory instrument',
    ];
    const details = [
      'A weathered copper handwheel and a stone housing among the old channels.',
      'A glass specimen vessel with living growth inside its metal base.',
      'An open research volume on a worn stone lectern.',
      'Warm light inside a protective copper lantern frame.',
      'An ivory-armored sentinel with weathered joints and a patterned shield.',
      'A ringed conservatory instrument mounted on a carved pedestal.',
    ];
    final objectOrder = List.generate(kinds.length, (index) => index)
      ..shuffle(math.Random(seed ^ (biome.index + 1) * 7919));
    for (var slot = 0; slot < kinds.length; slot++) {
      final i = objectOrder[slot];
      placements.add(
        StudyPlacement(
          id: kinds[i],
          asset: kinds[i],
          label: labels[i],
          detail: details[i],
          foot: anchors[slot],
          width: 170,
          height: 188,
          interactive: true,
          accent: i == 4 ? const Color(0xffb06437) : const Color(0xff326856),
        ),
      );
    }

    // The connected main route crosses the wet template as a raised stone
    // causeway. Routes are painted above water, so no visual path ends in it.
    final start = Offset(455 + jitter(36), 1270);
    routes.add(
      StudyRoute([
        start,
        anchors[5] + const Offset(0, 15),
        anchors[3] + const Offset(65, 35),
        anchors[2] + const Offset(-40, 55),
        anchors[0] + const Offset(25, 55),
        Offset(380 + jitter(30), -80),
      ], biome == StudyBiome.reedArchive ? 155 : 182),
    );
    routes.add(
      StudyRoute([
        seed % 3 == 0
            ? anchors[2] + const Offset(-40, 55)
            : anchors[0] + const Offset(25, 55),
        anchors[1] + const Offset(0, 55),
        Offset(970, 180 + jitter(30)),
      ], 156),
    );
    routes.add(
      StudyRoute([
        seed % 3 == 1
            ? anchors[3] + const Offset(65, 35)
            : anchors[5] + const Offset(0, 15),
        anchors[4] + const Offset(-5, 48),
        Offset(960, 1010 + jitter(40)),
      ], 166),
    );

    final interactive = placements.toList();
    var serial = 0;
    void decorate(String asset, Offset foot, double width, double height) {
      final placement = StudyPlacement(
        id: 'scenery-${serial++}',
        asset: asset,
        label: '',
        detail: '',
        foot: foot,
        width: width,
        height: height,
      );
      // Foreground and backdrop alike reserve the whole touch/visual envelope.
      if (interactive.any(
        (object) => object.bounds.inflate(24).overlaps(placement.bounds),
      )) {
        return;
      }
      if (routes.any((route) => route.near(foot, margin: 12))) return;
      placements.add(placement);
    }

    for (final bank in banks) {
      final center = shift(bank, 35);
      final kiln = biome == StudyBiome.kilnOrchard;
      final landmark = kiln ? 'stump' : 'fallen_column';
      if (placements.any((placement) => placement.asset == landmark)) {
        decorate(serial.isEven ? 'boulders' : 'ivy', center, 190, 155);
      } else {
        decorate(landmark, center, 255, kiln ? 240 : 180);
      }
      for (var i = 0; i < 5; i++) {
        final foot = center + Offset(jitter(115), jitter(105));
        final asset = biome == StudyBiome.reedArchive
            ? (i.isEven ? 'reeds' : 'fern')
            : (i == 0 ? 'boulders' : (kiln && i.isEven ? 'ivy' : 'fern'));
        final width = 145 + random.nextDouble() * 90;
        decorate(asset, foot, width, width * (asset == 'reeds' ? 1.2 : .95));
      }
    }
    // A bounded sparse pass breaks up the spaces between authored clusters.
    for (var i = 0; i < 38; i++) {
      final foot = Offset(
        random.nextDouble() * 900,
        random.nextDouble() * 1200,
      );
      if (regions.any((r) => r.asset == 'water' && r.path.contains(foot))) {
        continue;
      }
      final asset = i % 4 == 0 ? 'boulders' : 'ivy';
      final width = 65 + random.nextDouble() * 70;
      decorate(asset, foot, width, width * .8);
    }
    placements.sort((a, b) => a.foot.dy.compareTo(b.foot.dy));
    // Reflect geometry, never the lit sprite artwork. Combined with alternate
    // junctions and object assignments, this changes composition at phone size.
    Offset reflected(Offset point) =>
        Offset(worldSize.width - point.dx, point.dy);
    final mirror = seed.isEven;
    return StudyScene._(
      biome: biome,
      seed: seed,
      base: base,
      regions: mirror
          ? regions
                .map(
                  (r) => StudyRegion(
                    r.asset,
                    r.points.map(reflected).toList(),
                    r.opacity,
                  ),
                )
                .toList()
          : regions,
      routes: mirror
          ? routes
                .map(
                  (r) => StudyRoute(r.points.map(reflected).toList(), r.width),
                )
                .toList()
          : routes,
      placements: mirror
          ? placements
                .map(
                  (p) => StudyPlacement(
                    id: p.id,
                    asset: p.asset,
                    label: p.label,
                    detail: p.detail,
                    foot: reflected(p.foot),
                    width: p.width,
                    height: p.height,
                    interactive: p.interactive,
                    accent: p.accent,
                  ),
                )
                .toList()
          : placements,
    );
  }
}

class StudyPlacement {
  const StudyPlacement({
    required this.id,
    required this.asset,
    required this.label,
    required this.detail,
    required this.foot,
    required this.width,
    required this.height,
    this.interactive = false,
    this.underlay = false,
    this.supportPoints = const [],
    this.controlBounds,
    this.approach,
    this.accent = const Color(0xff326856),
  });
  final String id;
  final String asset;
  final String label;
  final String detail;
  final Offset foot;
  final double width;
  final double height;
  final bool interactive;
  final bool underlay;
  final List<Offset> supportPoints;
  final Rect? controlBounds;
  final Offset? approach;
  final Color accent;
  Offset get accessPoint => approach ?? foot;
  Offset get cueCenter => controlBounds == null
      ? foot + const Offset(0, 27)
      : controlBounds!.center;
  Rect get bounds =>
      Rect.fromLTWH(foot.dx - width / 2, foot.dy - height, width, height);

  // Include the visible diamond below the sprite in its inspection target.
  Rect get interactionBounds =>
      controlBounds ??
      Rect.fromLTRB(bounds.left, bounds.top, bounds.right, bounds.bottom + 44);
}

class StudyRegion {
  StudyRegion(this.asset, List<Offset> points, this.opacity)
    : points = List.unmodifiable(points),
      path = _closedCurve(points) {
    if (asset == 'water') {
      final metric = path.computeMetrics().single;
      bankFragments = List.unmodifiable([
        for (var distance = 0.0; distance < metric.length; distance += 105)
          metric.extractPath(
            distance,
            math.min(
              metric.length,
              distance + 45 + 18 * math.sin(distance / 130),
            ),
          ),
      ]);
    } else {
      bankFragments = const [];
    }
  }
  final String asset;
  final List<Offset> points;
  final double opacity;
  final Path path;
  late final List<Path> bankFragments;
}

class StudyRoute {
  StudyRoute(
    List<Offset> points,
    this.width, {
    bool roundEnds = false,
    bool linear = false,
  }) : points = List.unmodifiable(points),
       path = linear
           ? (Path()..addPolygon(points, false))
           : _openCurve(points) {
    // Sample once for deterministic scenery exclusion, never each frame.
    final metric = path.computeMetrics().single;
    samples = List.unmodifiable([
      for (var d = 0.0; d <= metric.length; d += 15)
        metric.getTangentForOffset(d)!.position,
      metric.getTangentForOffset(metric.length)!.position,
    ]);
    final left = <Offset>[];
    final right = <Offset>[];
    final phase = points.first.dx / 140 + points[1].dy / 170;
    for (var distance = 0.0; distance < metric.length + 28; distance += 28) {
      final tangent = metric.getTangentForOffset(
        math.min(distance, metric.length),
      )!;
      final normal = Offset(-tangent.vector.dy, tangent.vector.dx);
      // A connected safe core remains as wide as the original route. Different
      // shoulders widen it into worn, asymmetric clearings without a road edge.
      final shoulderLeft =
          20 +
          13 * math.sin(distance / 87 + phase) +
          7 * math.sin(distance / 29 + phase);
      final shoulderRight =
          20 +
          14 * math.sin(distance / 111 + phase + 1.7) +
          6 * math.sin(distance / 37);
      left.add(tangent.position + normal * (width / 2 + shoulderLeft));
      right.add(tangent.position - normal * (width / 2 + shoulderRight));
    }
    final ribbon = _closedCurve([...left, ...right.reversed]);
    // A finite indoor walkway needs land beyond the terminal center point.
    // Closing only between its two shoulders leaves that point on the edge.
    surface = roundEnds
        ? Path.combine(
            PathOperation.union,
            ribbon,
            _routeCaps(
              linear ? points : [points.first, points.last],
              width / 2,
            ),
          )
        : ribbon;
  }
  final List<Offset> points;
  final double width;
  final Path path;
  late final Path surface;
  late final List<Offset> samples;
  bool near(Offset point, {double margin = 0}) =>
      samples.any((sample) => (sample - point).distance < width / 2 + margin);
}

Path _routeCaps(List<Offset> points, double radius) {
  final caps = Path();
  for (final point in points) {
    caps.addOval(Rect.fromCircle(center: point, radius: radius));
  }
  return caps;
}

Path _closedCurve(List<Offset> points) {
  final path = Path();
  final first = (points.last + points.first) / 2;
  path.moveTo(first.dx, first.dy);
  for (var i = 0; i < points.length; i++) {
    final next = (points[i] + points[(i + 1) % points.length]) / 2;
    path.quadraticBezierTo(points[i].dx, points[i].dy, next.dx, next.dy);
  }
  return path..close();
}

Path _openCurve(List<Offset> points) {
  final path = Path()..moveTo(points.first.dx, points.first.dy);
  // Catmull-Rom interpolation passes through every anchor, keeping branch
  // connections exact while tangents remain smooth inside each route.
  for (var i = 0; i < points.length - 1; i++) {
    final p0 = points[math.max(0, i - 1)];
    final p1 = points[i];
    final p2 = points[i + 1];
    final p3 = points[math.min(points.length - 1, i + 2)];
    final c1 = p1 + (p2 - p0) / 6;
    final c2 = p2 - (p3 - p1) / 6;
    path.cubicTo(c1.dx, c1.dy, c2.dx, c2.dy, p2.dx, p2.dy);
  }
  return path;
}
