import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:cascade_dispatch/game/dispatch_scene_layout.dart';

void main() {
  test('holding stays close to the board across phone and tall viewports', () {
    for (final size in [
      const Size(320, 760),
      const Size(360, 746),
      const Size(390, 844),
      const Size(460, 1100),
    ]) {
      final l = DispatchSceneLayout(size);
      expect(l.bayY - l.yard.bottom, 62);
      expect((l.yard.width - 8) / 5, greaterThanOrEqualTo(48));
      expect((l.yard.height - 8) / 5, greaterThanOrEqualTo(48));
      expect(l.guidanceY, lessThan(size.height - 64));
    }
  });
  test(
    'direct routes bypass holding and return tracks never cross loading tracks',
    () {
      for (final largeText in [false, true]) {
        final l = DispatchSceneLayout(
          Size(360, largeText ? 1100 : 800),
          largeText: largeText,
        );
        for (var d = 0; d < 3; d++) {
          final direct = l.directLoading(d);
          expect(direct.every((p) => p.dy <= l.belt.top), isTrue);
          for (var slot = 0; slot < 3; slot++) {
            for (var destination = 0; destination < 3; destination++) {
              final held = l.holdingReturn(slot, destination);
              for (var i = 1; i < direct.length; i++) {
                for (var j = 1; j < held.length; j++) {
                  final deliveryEnvelope = Rect.fromPoints(
                    direct[i - 1],
                    direct[i],
                  ).inflate(7.5);
                  final holdingEnvelope = Rect.fromPoints(
                    held[j - 1],
                    held[j],
                  ).inflate(6);
                  expect(deliveryEnvelope.overlaps(holdingEnvelope), isFalse);
                }
              }
            }
          }
        }
        expect(l.belt.left - l.returnX, greaterThan(13.5));
      }
    },
  );
}
