part of 'location_scene.dart';

/// Geometry is the authority for floors, actual wall gaps, and cutaway height.
/// Sprites add material detail; none of them supplies an entire room image.
class StudyArchitecture {
  StudyArchitecture({
    required this.layout,
    required this.floor,
    required this.walkable,
    required this.dryCrossings,
    required this.wetFloor,
    required List<StudyWall> walls,
    required List<StudyOpening> openings,
    List<StudyWallJoint> joints = const [],
    List<StudyPortal> portals = const [],
    List<StudyFitting> fittings = const [],
    List<StudyRegion> wetMargins = const [],
  }) : walls = List.unmodifiable(walls),
       openings = List.unmodifiable(openings),
       joints = List.unmodifiable(joints),
       portals = List.unmodifiable(portals),
       fittings = List.unmodifiable(fittings),
       wetMargins = List.unmodifiable(wetMargins),
       wallMass = _joinPaths(walls.map((wall) => wall.footprint)),
       wallProjection = _joinPaths(walls.map((wall) => wall.projected));
  final String layout;
  final Path floor;
  final Path walkable;
  final Path dryCrossings;
  final Path wetFloor;
  final List<StudyWall> walls;
  final List<StudyOpening> openings;
  final List<StudyWallJoint> joints;
  final List<StudyPortal> portals;
  final List<StudyFitting> fittings;
  final List<StudyRegion> wetMargins;
  final Path wallMass;
  final Path wallProjection;
}

class StudyOpening {
  const StudyOpening(this.id, this.bounds, {this.breach = false, this.wallY});
  final String id;
  final Rect bounds;
  final bool breach;
  final double? wallY;
}

class StudyWall {
  StudyWall(
    this.start,
    this.end, {
    required this.height,
    this.thickness = 22,
    Offset? outerStart,
    Offset? outerEnd,
  }) {
    final delta = end - start;
    final normal = Offset(delta.dy, -delta.dx) / delta.distance;
    final outside = normal * thickness;
    final vertices = [
      start,
      end,
      outerEnd ?? end + outside,
      outerStart ?? start + outside,
    ];
    final rise = Offset(0, -height);
    const base = Offset.zero;
    footprint = _polygon(vertices);
    // Close every end and return face. Shared miter vertices connect adjacent
    // prisms; the end faces also close an intentional height step/cutaway.
    face = _joinPaths([
      for (var i = 0; i < vertices.length; i++)
        _polygon([
          vertices[i] + base,
          vertices[(i + 1) % vertices.length] + base,
          vertices[(i + 1) % vertices.length] + rise,
          vertices[i] + rise,
        ]),
    ]);
    cap = _polygon(vertices.map((point) => point + rise).toList());
    projected = Path.combine(PathOperation.union, face, cap);
  }
  StudyWall.arch(this.start, this.end) : height = 178, thickness = 12 {
    footprint = Path();
    List<Offset> arc(
      double inset,
      double leftHeight,
      double rightHeight,
      double rise,
    ) => [
      for (var i = 0; i <= 20; i++)
        Offset(
          start.dx + inset + (end.dx - start.dx - inset * 2) * i / 20,
          start.dy -
              (leftHeight +
                  (rightHeight - leftHeight) * i / 20 +
                  rise * math.sin(math.pi * i / 20)),
        ),
    ];
    final outside = arc(0, 106, 120, 52);
    final inside = arc(40, 91, 115, 26);
    face = _polygon([...outside, ...inside.reversed]);
    cap = _polygon([
      ...outside,
      ...outside.reversed.map((p) => p - const Offset(0, 12)),
    ]);
    projected = Path.combine(PathOperation.union, face, cap);
  }
  final Offset start;
  final Offset end;
  final double height;
  final double thickness;
  late final Path footprint;
  late final Path face;
  late final Path cap;
  late final Path projected;
  bool overlaps(Rect rectangle) =>
      _pathsOverlap(projected, Path()..addRect(rectangle));
}

class StudyWallJoint {
  const StudyWallJoint(
    this.inner,
    this.outer,
    this.firstHeight,
    this.secondHeight,
  );
  final Offset inner;
  final Offset outer;
  final double firstHeight;
  final double secondHeight;
  Offset get seamCenter => (inner + outer) / 2;
  Offset get transitionCenter =>
      seamCenter - Offset(0, (firstHeight + secondHeight) / 2);
}

class StudyPortal {
  StudyPortal(StudyOpening opening)
    : id = opening.id,
      clearance = Rect.fromLTRB(
        opening.bounds.left,
        opening.wallY! - 28,
        opening.bounds.right,
        opening.wallY! + 28,
      ) {
    final left = clearance.left;
    final right = clearance.right;
    final y = clearance.center.dy;
    final width = clearance.width / (.733864 - .203600);
    final height = width * 514 / 768;
    artSize = Size(width, height);
    artFoot = Offset(
      clearance.center.dx + width * (.5 - (.203600 + .733864) / 2),
      y + height * (1 - (.859532 + .794417) / 2),
    );
    final leftSill = Offset(
      clearance.left,
      y + height * (.859532 - .794417) / 2,
    );
    final rightSill = Offset(
      clearance.right,
      y - height * (.859532 - .794417) / 2,
    );
    threshold = _polygon([
      leftSill - const Offset(0, 9),
      rightSill - const Offset(0, 9),
      rightSill + const Offset(0, 18),
      leftSill + const Offset(0, 18),
    ]);
    jambs = [
      StudyWall(
        Offset(left - 40, y),
        Offset(left, y),
        height: 96,
        thickness: 34,
      ),
      StudyWall(
        Offset(right, y),
        Offset(right + 40, y),
        height: 114,
        thickness: 34,
      ),
    ];
    lintel = StudyWall.arch(Offset(left - 40, y), Offset(right + 40, y));
  }
  final String id;
  final Rect clearance;
  late final Size artSize;
  late final Offset artFoot;
  late final Path threshold;
  late final List<StudyWall> jambs;
  late final StudyWall lintel;
}

Offset _miter(Offset before, Offset point, Offset after, double thickness) {
  final incoming = (point - before) / (point - before).distance;
  final outgoing = (after - point) / (after - point).distance;
  final a = Offset(incoming.dy, -incoming.dx);
  final b = Offset(outgoing.dy, -outgoing.dx);
  final denominator = 1 + a.dx * b.dx + a.dy * b.dy;
  if (denominator.abs() < .01) {
    throw StateError('A wall ring cannot fold back on itself');
  }
  return point + (a + b) * (thickness / denominator);
}

void _buildWallRing(
  List<Offset> boundary,
  List<double> heights,
  double thickness,
  List<StudyOpening> openings,
  List<StudyWall> walls,
  List<StudyWallJoint> joints,
) {
  final outer = [
    for (var i = 0; i < boundary.length; i++)
      _miter(
        boundary[(i - 1 + boundary.length) % boundary.length],
        boundary[i],
        boundary[(i + 1) % boundary.length],
        thickness,
      ),
  ];
  for (var i = 0; i < boundary.length; i++) {
    final start = boundary[i];
    final end = boundary[(i + 1) % boundary.length];
    for (final (a, b) in _splitWall(start, end, openings)) {
      walls.add(
        StudyWall(
          a,
          b,
          height: heights[i],
          thickness: thickness,
          outerStart: (a - start).distance < .01 ? outer[i] : null,
          outerEnd: (b - end).distance < .01
              ? outer[(i + 1) % boundary.length]
              : null,
        ),
      );
    }
    if (!openings.any((opening) => opening.bounds.contains(start))) {
      joints.add(
        StudyWallJoint(
          start,
          outer[i],
          heights[(i - 1 + boundary.length) % boundary.length],
          heights[i],
        ),
      );
    }
  }
}

/// A continuous installed system: beds, decking, drains and their connections.
class StudyFitting {
  StudyFitting(
    this.kind,
    this.surface, {
    List<Path> details = const [],
    List<Offset> centerline = const [],
    this.width = 0,
  }) : details = List.unmodifiable(details),
       centerline = List.unmodifiable(centerline);
  final String kind;
  final Path surface;
  final List<Path> details;
  final List<Offset> centerline;
  final double width;
}

StudyScene _generateInterior(StudyBiome biome, int seed) {
  final random = math.Random(seed);
  final alternate = seed.isOdd;
  double jitter(double amount) => (random.nextDouble() * 2 - 1) * amount;
  late List<Offset> boundary;
  late String layout;
  late String prefix;
  late Offset stationFoot;
  late Offset auxiliaryFoot;
  late Offset passageFoot;
  late Offset door;
  late Offset collapse;
  final regions = <StudyRegion>[];
  final fittings = <StudyFitting>[];
  final wetRegions = <StudyRegion>[];
  final blocked = <Path>[];

  void deposit(String material, List<Offset> points, double opacity) {
    regions.add(StudyRegion(material, points, opacity));
  }

  void bed(Rect area) {
    final path = Path()
      ..addRRect(RRect.fromRectAndRadius(area, const Radius.circular(22)));
    blocked.add(path);
    fittings.add(StudyFitting('planter', path));
  }

  void installedLine(String kind, List<Offset> points, double width) {
    final details = <Path>[];
    // Each support belongs to the same continuous run, not an unrelated decal.
    for (var i = 0; i < points.length - 1; i++) {
      final delta = points[i + 1] - points[i];
      final normal = Offset(delta.dy, -delta.dx) / delta.distance;
      for (var distance = 18.0; distance < delta.distance; distance += 38) {
        final center = points[i] + delta * (distance / delta.distance);
        details.add(
          Path()
            ..moveTo(
              (center - normal * width / 2).dx,
              (center - normal * width / 2).dy,
            )
            ..lineTo(
              (center + normal * width / 2).dx,
              (center + normal * width / 2).dy,
            ),
        );
      }
    }
    fittings.add(
      StudyFitting(
        kind,
        _constantWidthStrip(points, width, rounded: kind == 'pipe'),
        details: details,
        centerline: points,
        width: width,
      ),
    );
  }

  void flood(List<Offset> points) {
    final region = StudyRegion('water', points, 1);
    wetRegions.add(region);
  }

  switch (biome) {
    case StudyBiome.buriedConservatory:
      prefix = 'conservatory';
      if (alternate) {
        layout = 'root-filled western nave with a raised glass apse';
        boundary = const [
          Offset(75, 250),
          Offset(560, 250),
          Offset(560, 210),
          Offset(855, 210),
          Offset(885, 240),
          Offset(885, 1185),
          Offset(610, 1185),
          Offset(610, 1250),
          Offset(260, 1250),
          Offset(260, 1145),
          Offset(55, 1145),
          Offset(55, 780),
          Offset(75, 780),
        ];
        stationFoot = const Offset(285, 595);
        auxiliaryFoot = const Offset(650, 855);
        passageFoot = const Offset(350, 1110);
        door = const Offset(700, 210);
        collapse = const Offset(160, 250);
        bed(const Rect.fromLTRB(90, 700, 165, 1060));
        bed(const Rect.fromLTRB(765, 475, 865, 1090));
        deposit('moss', const [
          Offset(40, 240),
          Offset(505, 240),
          Offset(500, 420),
          Offset(390, 710),
          Offset(180, 750),
          Offset(60, 660),
        ], .82);
        deposit('moss', const [
          Offset(745, 400),
          Offset(930, 350),
          Offset(910, 1220),
          Offset(755, 1140),
          Offset(725, 780),
        ], .92);
        installedLine('pipe', const [
          Offset(170, 1030),
          Offset(170, 690),
          Offset(285, 690),
          Offset(285, 595),
        ], 17);
        installedLine('pipe', const [
          Offset(760, 1050),
          Offset(760, 900),
          Offset(650, 900),
          Offset(650, 855),
        ], 17);
      } else {
        layout = 'buried propagation wing beside a broken western transept';
        boundary = const [
          Offset(65, 220),
          Offset(390, 220),
          Offset(390, 275),
          Offset(845, 275),
          Offset(880, 305),
          Offset(880, 900),
          Offset(790, 900),
          Offset(790, 1250),
          Offset(275, 1250),
          Offset(275, 1170),
          Offset(50, 1170),
          Offset(50, 250),
        ];
        stationFoot = const Offset(575, 620);
        auxiliaryFoot = const Offset(285, 855);
        passageFoot = const Offset(565, 1110);
        door = const Offset(240, 220);
        collapse = const Offset(710, 275);
        bed(const Rect.fromLTRB(70, 465, 160, 1050));
        bed(const Rect.fromLTRB(790, 435, 865, 825));
        deposit('moss', const [
          Offset(50, 350),
          Offset(220, 390),
          Offset(190, 700),
          Offset(120, 1150),
          Offset(30, 1200),
        ], .92);
        deposit('moss', const [
          Offset(460, 275),
          Offset(895, 260),
          Offset(925, 840),
          Offset(730, 780),
          Offset(630, 660),
          Offset(465, 460),
        ], .78);
        installedLine('pipe', const [
          Offset(775, 790),
          Offset(775, 680),
          Offset(610, 680),
          Offset(610, 620),
        ], 17);
        installedLine('pipe', const [
          Offset(175, 1020),
          Offset(175, 900),
          Offset(285, 900),
          Offset(285, 855),
        ], 17);
      }
    case StudyBiome.floodedArchiveVault:
      prefix = 'archive';
      if (alternate) {
        layout = 'broken west stacks with a dry eastern reading gallery';
        boundary = const [
          Offset(70, 230),
          Offset(840, 230),
          Offset(880, 270),
          Offset(880, 1040),
          Offset(775, 1040),
          Offset(775, 1250),
          Offset(250, 1250),
          Offset(250, 1180),
          Offset(55, 1180),
          Offset(55, 480),
          Offset(70, 480),
        ];
        stationFoot = const Offset(610, 610);
        auxiliaryFoot = const Offset(245, 870);
        passageFoot = const Offset(655, 1110);
        door = const Offset(575, 230);
        collapse = const Offset(190, 230);
        flood(const [
          Offset(35, 320),
          Offset(250, 360),
          Offset(375, 450),
          Offset(350, 585),
          Offset(290, 640),
          Offset(135, 620),
          Offset(40, 700),
        ]);
        flood(const [
          Offset(500, 775),
          Offset(680, 740),
          Offset(915, 745),
          Offset(900, 990),
          Offset(690, 985),
          Offset(565, 945),
          Offset(480, 900),
        ]);
        installedLine('timber', const [
          Offset(165, 1080),
          Offset(165, 720),
          Offset(380, 675),
          Offset(710, 675),
        ], 110);
      } else {
        layout = 'flooded east vault and surviving western catalogue landing';
        boundary = const [
          Offset(55, 250),
          Offset(455, 250),
          Offset(455, 210),
          Offset(850, 210),
          Offset(885, 245),
          Offset(885, 1150),
          Offset(650, 1150),
          Offset(650, 1250),
          Offset(235, 1250),
          Offset(235, 1170),
          Offset(55, 1170),
        ];
        stationFoot = const Offset(315, 625);
        auxiliaryFoot = const Offset(695, 880);
        passageFoot = const Offset(250, 1100);
        door = const Offset(245, 250);
        collapse = const Offset(755, 210);
        flood(const [
          Offset(520, 330),
          Offset(720, 290),
          Offset(925, 340),
          Offset(920, 695),
          Offset(765, 665),
          Offset(640, 635),
          Offset(530, 540),
        ]);
        flood(const [
          Offset(35, 790),
          Offset(255, 755),
          Offset(425, 810),
          Offset(465, 905),
          Offset(365, 960),
          Offset(175, 985),
          Offset(35, 940),
        ]);
        installedLine('timber', const [
          Offset(740, 1100),
          Offset(740, 740),
          Offset(535, 685),
          Offset(220, 685),
        ], 110);
      }
      deposit('earth', const [
        Offset(25, 270),
        Offset(280, 295),
        Offset(450, 500),
        Offset(290, 660),
        Offset(170, 1020),
        Offset(25, 1170),
      ], .55);
      deposit('moss', const [
        Offset(765, 290),
        Offset(915, 265),
        Offset(935, 1170),
        Offset(760, 1150),
        Offset(700, 810),
      ], .55);
    case StudyBiome.breachedServiceHall:
      prefix = 'service';
      if (alternate) {
        layout = 'long boiler gallery with a recessed eastern valve bay';
        boundary = const [
          Offset(55, 240),
          Offset(555, 240),
          Offset(555, 300),
          Offset(855, 300),
          Offset(885, 330),
          Offset(885, 1180),
          Offset(650, 1180),
          Offset(650, 1250),
          Offset(250, 1250),
          Offset(250, 1160),
          Offset(55, 1160),
        ];
        stationFoot = const Offset(305, 610);
        auxiliaryFoot = const Offset(695, 870);
        passageFoot = const Offset(345, 1100);
        door = const Offset(700, 300);
        collapse = const Offset(155, 240);
        installedLine('grate', const [
          Offset(190, 470),
          Offset(190, 730),
          Offset(735, 730),
          Offset(735, 1060),
        ], 65);
        installedLine('pipe', const [
          Offset(110, 360),
          Offset(110, 655),
          Offset(305, 655),
          Offset(305, 610),
        ], 27);
        installedLine('pipe', const [
          Offset(840, 455),
          Offset(840, 910),
          Offset(695, 910),
          Offset(695, 870),
        ], 27);
      } else {
        layout = 'east engine recess and broad western maintenance aisle';
        boundary = const [
          Offset(55, 300),
          Offset(430, 300),
          Offset(430, 225),
          Offset(845, 225),
          Offset(885, 265),
          Offset(885, 1165),
          Offset(660, 1165),
          Offset(660, 1250),
          Offset(280, 1250),
          Offset(280, 1120),
          Offset(55, 1120),
        ];
        stationFoot = const Offset(640, 620);
        auxiliaryFoot = const Offset(260, 875);
        passageFoot = const Offset(575, 1100);
        door = const Offset(245, 300);
        collapse = const Offset(755, 225);
        installedLine('grate', const [
          Offset(760, 430),
          Offset(760, 740),
          Offset(170, 740),
          Offset(170, 1030),
        ], 65);
        installedLine('pipe', const [
          Offset(830, 360),
          Offset(830, 660),
          Offset(640, 660),
          Offset(640, 620),
        ], 27);
        installedLine('pipe', const [
          Offset(105, 450),
          Offset(105, 920),
          Offset(260, 920),
          Offset(260, 875),
        ], 27);
      }
      deposit('ash', const [
        Offset(30, 275),
        Offset(925, 275),
        Offset(890, 800),
        Offset(650, 770),
        Offset(430, 650),
        Offset(70, 750),
      ], .64);
      deposit('earth', const [
        Offset(100, 760),
        Offset(350, 720),
        Offset(780, 970),
        Offset(865, 1210),
        Offset(155, 1220),
      ], .36);
    default:
      throw ArgumentError.value(
        biome,
        'biome',
        'An interior biome is required',
      );
  }

  // Openings cut the same mass used for the floor and collision model. A portal
  // has structural posts/header; a collapse deliberately exposes broken ends.
  final entryX = alternate ? 450.0 : 465.0;
  final openings = [
    StudyOpening(
      'framed-passage',
      Rect.fromLTRB(door.dx - 95, door.dy - 55, door.dx + 95, door.dy + 55),
      wallY: door.dy,
    ),
    StudyOpening(
      'entry-cutaway',
      Rect.fromLTRB(entryX - 110, 1210, entryX + 110, 1270),
      breach: true,
    ),
    StudyOpening(
      'collapsed-wall',
      Rect.fromCenter(center: collapse, width: 120, height: 70),
      breach: true,
    ),
  ];
  final floor = _joinPaths([
    _polygon(boundary),
    Path()..addRect(
      Rect.fromLTRB(door.dx - 103, door.dy - 110, door.dx + 103, door.dy + 15),
    ),
  ]);
  final walls = <StudyWall>[];
  final joints = <StudyWallJoint>[];
  final heights = [
    for (var i = 0; i < boundary.length; i++)
      math.min(boundary[i].dy, boundary[(i + 1) % boundary.length].dy) >=
                  1100 ||
              (boundary[(i + 1) % boundary.length] - boundary[i]).dx < 0
          ? 12.0
          : (boundary[i].dy + boundary[(i + 1) % boundary.length].dy) / 2 < 400
          ? 180.0
          : 145.0,
  ];
  _buildWallRing(boundary, heights, 34, openings, walls, joints);
  final portals = [
    for (final opening in openings.where((o) => !o.breach))
      StudyPortal(opening),
  ];
  for (final portal in portals) {
    walls.addAll(portal.jambs);
    walls.add(portal.lintel);
  }
  walls.sort(
    (a, b) =>
        ((a.start.dy + a.end.dy) / 2).compareTo((b.start.dy + b.end.dy) / 2),
  );
  final wetFloor = Path.combine(
    PathOperation.intersect,
    floor,
    _joinPaths(wetRegions.map((r) => r.path)),
  );
  final walkable = Path.combine(
    PathOperation.difference,
    floor,
    _joinPaths([wetFloor, ...blocked, ...walls.map((wall) => wall.footprint)]),
  );

  // The complete assembly fills its bay. Only the visible front control is an
  // inspection target, leaving pipes, cabinets and upper framing decorative.
  passageFoot -= const Offset(0, 40);
  if (biome == StudyBiome.floodedArchiveVault) {
    installedLine('timber', [
      Offset(alternate ? 165 : 740, auxiliaryFoot.dy),
      auxiliaryFoot,
    ], 105);
  }
  if (biome == StudyBiome.buriedConservatory) {
    stationFoot += const Offset(0, 60);
  } else if (biome == StudyBiome.breachedServiceHall) {
    stationFoot += const Offset(0, 10);
  }
  stationFoot += Offset(jitter(5), jitter(5));
  auxiliaryFoot += Offset(jitter(5), jitter(5));
  passageFoot += Offset(jitter(5), jitter(5));
  // Pixel-derived front controls from the retained alpha export manifest.
  final imageSize = switch (biome) {
    StudyBiome.buriedConservatory => const Size(768, 611),
    StudyBiome.floodedArchiveVault => const Size(768, 500),
    _ => const Size(768, 368),
  };
  final focus = switch (biome) {
    StudyBiome.buriedConservatory => const Offset(.419927, .665525),
    StudyBiome.floodedArchiveVault => const Offset(.616010, .380553),
    _ => const Offset(.426150, .625214),
  };
  final imageScale = math.min(460 / imageSize.width, 380 / imageSize.height);
  final control = Offset(
    stationFoot.dx + (focus.dx - .5) * imageSize.width * imageScale,
    stationFoot.dy - (1 - focus.dy) * imageSize.height * imageScale,
  );
  if (biome == StudyBiome.floodedArchiveVault) {
    installedLine('timber', [
      Offset(stationFoot.dx, alternate ? 675 : 685),
      stationFoot,
    ], 105);
  }
  Offset onImage(Offset point) => Offset(
    stationFoot.dx + (point.dx - .5) * imageSize.width * imageScale,
    stationFoot.dy - (1 - point.dy) * imageSize.height * imageScale,
  );
  final station = StudyPlacement(
    id: '${prefix}_station',
    asset: '${prefix}_station',
    label: switch (biome) {
      StudyBiome.buriedConservatory => 'Propagation bench',
      StudyBiome.floodedArchiveVault => 'Archive reading station',
      _ => 'Boiler control station',
    },
    detail: switch (biome) {
      StudyBiome.buriedConservatory => 'Glass specimens, a handwheel and copper plumbing share a rooted propagation bench.',
      StudyBiome.floodedArchiveVault => 'A mounted reading lens and open books belong to the adjoining storage cabinet.',
      _ => 'The handwheels, gauges and connected boiler pipes form one control assembly.',
    },
    foot: stationFoot,
    width: 460,
    height: 380,
    interactive: true,
    supportPoints: [
      onImage(const Offset(.09, .81)),
      onImage(const Offset(.5, .91)),
      onImage(const Offset(.91, .9)),
    ],
    controlBounds: Rect.fromCenter(center: control, width: 144, height: 144),
    approach: stationFoot + const Offset(0, 70),
  );
  final auxiliaryAsset = switch (biome) {
    StudyBiome.buriedConservatory => 'instrument',
    StudyBiome.floodedArchiveVault => 'lectern',
    _ => 'valve',
  };
  final passageAsset = biome == StudyBiome.breachedServiceHall
      ? 'sentinel'
      : 'lantern';
  final placements = <StudyPlacement>[
    station,
    StudyPlacement(
      id: auxiliaryAsset,
      asset: auxiliaryAsset,
      label: switch (auxiliaryAsset) {
        'instrument' => 'Conservatory instrument',
        'lectern' => 'Research lectern',
        _ => 'Allocation valve',
      },
      detail: switch (auxiliaryAsset) {
        'instrument' =>
          'A floor-mounted instrument beside the connected propagation beds.',
        'lectern' =>
          'A research volume on the dry landing alongside the archive stacks.',
        _ => 'A floor-mounted handwheel connected to the service pipe run.',
      },
      foot: auxiliaryFoot,
      controlBounds: Rect.fromCenter(
        center:
            auxiliaryFoot - Offset(0, auxiliaryAsset == 'lectern' ? 130 : 105),
        width: 144,
        height: 144,
      ),
      width: 160,
      height: 185,
      interactive: true,
    ),
    StudyPlacement(
      id: passageAsset,
      asset: passageAsset,
      label: passageAsset == 'sentinel' ? 'Rune sentinel' : 'Work lantern',
      detail: passageAsset == 'sentinel'
          ? 'A sentinel stands beside the maintenance passage.'
          : 'A copper work lantern marks the dry approach to the work area.',
      foot: passageFoot,
      controlBounds: Rect.fromCenter(
        center: passageFoot - const Offset(0, 80),
        width: 144,
        height: 144,
      ),
      width: 150,
      height: 175,
      interactive: true,
    ),
  ];
  final targets = placements.toList();
  var serial = 0;
  void decorate(
    String asset,
    Offset foot,
    double width,
    double height, {
    bool underlay = false,
  }) {
    final prop = StudyPlacement(
      id: 'architecture-${serial++}',
      asset: asset,
      underlay: underlay,
      label: '',
      detail: '',
      foot: foot,
      width: width,
      height: height,
    );
    if (!underlay &&
        targets.any(
          (target) =>
              target.interactionBounds.inflate(24).overlaps(prop.bounds),
        )) {
      return;
    }
    placements.add(prop);
  }

  // Broad rear and side assemblies form continuous biome bands. Their feet sit
  // against actual wall/floor junctions; repeated small fragments soften damage.
  decorate(
    '${prefix}_edge',
    Offset(door.dx > 450 ? 285 : 650, 425),
    520,
    275,
    underlay: true,
  );
  decorate('${prefix}_edge', const Offset(40, 1100), 520, 275, underlay: true);
  decorate('${prefix}_edge', const Offset(865, 1125), 520, 275, underlay: true);
  decorate('${prefix}_edge', const Offset(20, 800), 520, 275, underlay: true);
  decorate('${prefix}_edge', const Offset(875, 810), 520, 275, underlay: true);
  final portal = portals.single;
  decorate(
    'threshold_arch',
    portal.artFoot,
    portal.artSize.width,
    portal.artSize.height,
    underlay: true,
  );
  for (var i = 0; i < 7; i++) {
    final position = collapse + Offset(jitter(85), 65 + jitter(45));
    final size = 75 + random.nextDouble() * 80;
    decorate(
      i < 4
          ? 'boulders'
          : biome == StudyBiome.buriedConservatory
          ? 'ivy'
          : 'fallen_column',
      position,
      size,
      size * .78,
      underlay: true,
    );
  }
  if (biome == StudyBiome.buriedConservatory) {
    for (var i = 0; i < 6; i++) {
      decorate(
        i.isEven ? 'fern' : 'ivy',
        Offset(alternate ? 815 : 110, 570 + i * 85.0),
        190,
        158,
        underlay: true,
      );
    }
    decorate('broken_arch', Offset(alternate ? 230 : 675, 430), 350, 290);
  } else if (biome == StudyBiome.floodedArchiveVault) {
    decorate('archive_shelves', auxiliaryFoot - const Offset(0, 225), 280, 220);
    decorate('archive_shelves', Offset(alternate ? 810 : 90, 1070), 230, 230);
    decorate('reeds', Offset(alternate ? 370 : 510, 545), 170, 170);
  } else {
    decorate(
      'copper_pipe_cluster',
      Offset(alternate ? 125 : 810, 520),
      260,
      260,
    );
    decorate(
      'copper_pipe_cluster',
      Offset(alternate ? 815 : 100, 1100),
      230,
      230,
    );
  }
  final approach = station.accessPoint;
  final middle = Offset(450, alternate ? 1005 : 1010);
  final elbow = Offset(
    450,
    biome == StudyBiome.floodedArchiveVault ? 710 : 755,
  );
  final routes = [
    StudyRoute(
      [
        Offset(entryX, 1245),
        passageFoot,
        middle,
        auxiliaryFoot,
        elbow,
        approach,
      ],
      140,
      roundEnds: true,
      linear: true,
    ),
  ];
  placements.sort((a, b) => a.foot.dy.compareTo(b.foot.dy));
  return StudyScene._(
    biome: biome,
    seed: seed,
    base: 'wall_stone',
    regions: regions,
    routes: routes,
    placements: placements,
    architecture: StudyArchitecture(
      layout: layout,
      floor: floor,
      walkable: walkable,
      dryCrossings: Path(),
      wetFloor: wetFloor,
      walls: walls,
      openings: openings,
      joints: joints,
      portals: portals,
      fittings: fittings,
      wetMargins: wetRegions,
    ),
  );
}

Path _constantWidthStrip(
  List<Offset> points,
  double width, {
  bool rounded = true,
}) {
  final pieces = <Path>[];
  for (var i = 0; i < points.length - 1; i++) {
    final delta = points[i + 1] - points[i];
    final normal = Offset(delta.dy, -delta.dx) / delta.distance * (width / 2);
    pieces.add(
      _polygon([
        points[i] + normal,
        points[i + 1] + normal,
        points[i + 1] - normal,
        points[i] - normal,
      ]),
    );
  }
  if (rounded) {
    for (final point in points) {
      pieces.add(
        Path()..addOval(Rect.fromCircle(center: point, radius: width / 2)),
      );
    }
  } else {
    for (var i = 1; i < points.length - 1; i++) {
      final a =
          (points[i] - points[i - 1]) / (points[i] - points[i - 1]).distance;
      final b =
          (points[i + 1] - points[i]) / (points[i + 1] - points[i]).distance;
      final normalA = Offset(a.dy, -a.dx) * width / 2;
      final normalB = Offset(b.dy, -b.dx) * width / 2;
      pieces.add(
        _polygon([
          points[i] + normalA,
          points[i] + normalB,
          points[i] - normalA,
          points[i] - normalB,
        ]),
      );
    }
  }
  return _joinPaths(pieces);
}

Path _polygon(List<Offset> points) => Path()..addPolygon(points, true);

Path _joinPaths(Iterable<Path> paths) => paths.fold(
  Path(),
  (combined, path) => Path.combine(PathOperation.union, combined, path),
);

bool _pathsOverlap(Path a, Path b) =>
    Path.combine(PathOperation.intersect, a, b).computeMetrics().isNotEmpty;

Iterable<(Offset, Offset)> _splitWall(
  Offset start,
  Offset end,
  List<StudyOpening> openings,
) sync* {
  final delta = end - start;
  final cuts = <double>[0, 1];
  for (final opening in openings) {
    final rect = opening.bounds;
    if (delta.dx.abs() > .001) {
      cuts.addAll([
        (rect.left - start.dx) / delta.dx,
        (rect.right - start.dx) / delta.dx,
      ]);
    }
    if (delta.dy.abs() > .001) {
      cuts.addAll([
        (rect.top - start.dy) / delta.dy,
        (rect.bottom - start.dy) / delta.dy,
      ]);
    }
  }
  final ordered = cuts.where((t) => t >= 0 && t <= 1).toSet().toList()..sort();
  Offset? runStart;
  for (var i = 0; i < ordered.length - 1; i++) {
    final a = start + delta * ordered[i];
    final b = start + delta * ordered[i + 1];
    final isOpening = openings.any((o) => o.bounds.contains((a + b) / 2));
    if (!isOpening) {
      runStart ??= a;
    } else if (runStart != null) {
      if ((a - runStart).distance > 1) {
        yield (runStart, a);
      }
      runStart = null;
    }
    if (i == ordered.length - 2 &&
        runStart != null &&
        (b - runStart).distance > 1) {
      yield (runStart, b);
    }
  }
}
