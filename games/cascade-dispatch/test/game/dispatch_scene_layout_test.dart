import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:cascade_dispatch/game/dispatch_scene_layout.dart';

void main() {
  test('one symmetric conveyor integrates holding and aircraft loading', () {
    for (final size in [
      const Size(360, 586),
      const Size(360, 746),
      const Size(390, 844),
      const Size(460, 1100),
    ]) {
      final l = DispatchSceneLayout(size);
      expect(l.belt.center.dx, size.width / 2);
      expect(l.pocket(0).dx + l.pocket(2).dx, size.width);
      expect(l.pocket(1), Offset(size.width / 2, l.belt.bottom));
      expect(l.gateBounds(0).contains(l.gate(0)), isTrue);
      expect(l.gateBounds(2).contains(l.gate(2)), isTrue);
      expect(l.heroPlaneBounds.bottom, lessThan(l.manifest.top));
      expect(l.manifest.bottom, lessThan(l.gateBounds(0).top));
      expect(l.gateBounds(2).bottom, lessThanOrEqualTo(l.yard.top + 5));
      expect((l.yard.width - 8) / 5, greaterThanOrEqualTo(48));
      expect((l.yard.height - 8) / 5, greaterThanOrEqualTo(48));
      expect(l.guidanceY, lessThan(size.height - 64));
      for (var destination = 0; destination < 3; destination++) {
        final direct = l.directLoading(destination);
        expect(direct.first, l.dispatchEntry);
        expect(direct.last, l.gate(destination));
        for (var slot = 0; slot < 3; slot++) {
          final held = l.holdingLoading(slot, destination);
          expect(held.first, l.pocket(slot));
          expect(held[1], l.belt.bottomRight);
          expect(held[2], l.belt.topRight);
          expect(held.last, l.gate(destination));
        }
      }
    }
  });
}
