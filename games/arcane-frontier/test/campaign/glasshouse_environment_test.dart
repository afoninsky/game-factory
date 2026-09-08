import 'package:arcane_frontier/location_presentation/core/geometry.dart';
import 'package:arcane_frontier/location_framework/conservatory_layers.dart';
import 'package:arcane_frontier/location_framework/grid_location.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'production Glasshouse surface masks exactly partition the authored cells',
    () {
      final location = ConservatoryLayers.generate(
        family: LocationFamily.loop,
        seed: 41,
      ).location;
      final floors = CellRegion(location.floor),
          walls = CellRegion(location.wall);
      for (var y = 0; y < location.rows; y++) {
        for (var x = 0; x < location.columns; x++) {
          final point = Offset(x * 32 + 16, y * 32 + 16);
          expect(
            floors.path.contains(point),
            location.floor.contains(Cell(x, y)),
            reason: 'floor $x,$y',
          );
          expect(
            walls.path.contains(point),
            location.wall.contains(Cell(x, y)),
            reason: 'wall $x,$y',
          );
        }
      }
    },
  );
  test('connected surfaces retain holes and concave corners without cell seams', () {
    final cells = {
      for (var y = 0; y < 4; y++)
        for (var x = 0; x < 4; x++)
          if ((x != 1 || y != 1) && (x != 3 || y != 3)) Cell(x, y),
    };
    final region = CellRegion(cells);
    for (var y = 0; y < 4; y++) {
      for (var x = 0; x < 4; x++) {
        expect(
          region.path.contains(Offset(x * 32 + 16, y * 32 + 16)),
          cells.contains(Cell(x, y)),
        );
      }
    }
    // The island's perimeter plus the enclosed hole. Internal cell edges would
    // add extra contours or increase this length.
    final contours = region.path.computeMetrics().toList();
    expect(contours, hasLength(2));
    expect(contours.fold<double>(0, (n, p) => n + p.length), closeTo(640, .01));
    expect(region.path.contains(const Offset(32, 16)), isTrue);
  });

  test('a doorway interrupts a wall face; neighboring wall cells do not', () {
    final region = CellRegion({
      const Cell(0, 0),
      const Cell(1, 0),
      const Cell(3, 0),
      const Cell(4, 0),
      const Cell(4, 1),
    });
    expect(
      region.southRuns,
      unorderedEquals([
        (const Offset(0, 32), const Offset(64, 32)),
        (const Offset(96, 32), const Offset(128, 32)),
        (const Offset(128, 64), const Offset(160, 64)),
      ]),
    );
  });
}
