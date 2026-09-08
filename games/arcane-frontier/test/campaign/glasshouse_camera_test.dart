import 'package:arcane_frontier/campaign/glasshouse_game.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('phone camera follows at gameplay scale and zoom anchors the inspected point', () {
    final camera = GlasshouseCamera()..player = const Offset(21.5, 5.5);
    expect(camera.size.width / camera.cellSize, inInclusiveRange(8, 12));
    expect(camera.screenAt(camera.player), camera.anchor);
    camera.pan(const Offset(88, 44));
    final manual = camera.center;
    camera.player = const Offset(22.5, 5.5);
    expect(camera.center, manual);
    const focal = Offset(120, 220);
    final world = camera.worldAt(focal);
    camera.zoomAt(1.5, focal);
    expect((camera.worldAt(focal) - world).distance, lessThan(.00001));
    camera.follow();
    expect(camera.zoom, 1.5);
    expect(camera.screenAt(camera.player), camera.anchor);
    final target = camera.cellAt(camera.screenAt(const Offset(8.5, 9.5)));
    expect((target.x, target.y), (8, 9));
  });
}
