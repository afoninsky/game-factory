import 'dart:ui';

import 'package:arcane_frontier/game/lab_game.dart';
import 'package:arcane_frontier/game/laboratory.dart';
import 'package:arcane_frontier/session.dart';
import 'package:flame/components.dart' show Vector2;
import 'package:flutter_test/flutter_test.dart';

LabState cameraRoom() => LabState(
  fixture: 'briar',
  runId: 'camera-room',
  tiles: {
    for (var y = -15; y <= 15; y++)
      for (var x = -15; x <= 15; x++) Cell(x, y): Terrain.ground,
  },
  actors: {
    'hero': Actor(
      id: 'hero',
      cell: const Cell(0, 0),
      hp: 6,
      behavior: Behavior.hero,
    ),
  },
  entrance: const Cell(0, 0),
  sampleOrigin: const Cell(15, 15),
  prepared: const [
    Spell(Magic.heat, Form.touch),
    Spell(Magic.cold, Form.line),
    Spell(Magic.force, Form.line),
  ],
);

Offset worldAt(BoardLayout layout, Offset p) => Offset(
  (p.dx - layout.origin.dx) / layout.side + layout.minX,
  (p.dy - layout.origin.dy) / layout.side + layout.minY,
);

void main() {
  test(
    'pinch retains its world anchor, clamps zoom and uses matching hit tests',
    () async {
      final session = LabSession(
        MemorySaveStore()..value = cameraRoom().encode(),
      );
      await session.load();
      final game = LabGame(session, (_) {})..onGameResize(Vector2(390, 844));
      const focal = Offset(140, 330);
      final before = worldAt(game.layoutFor(390, 844), focal);
      game.zoomAt(1.6, focal);
      final after = worldAt(game.layoutFor(390, 844), focal);
      expect((after - before).distance, lessThan(0.000001));
      for (final zoom in [.1, .75, 1.0, 1.75, 3.0]) {
        game.zoomAt(zoom, focal);
        expect(game.zoom, zoom.clamp(.75, 1.75));
        final layout = game.layoutFor(390, 844);
        for (final cell in [
          const Cell(0, 0),
          const Cell(-4, 2),
          const Cell(5, -3),
        ]) {
          expect(layout.cellAt(layout.rect(cell).center), cell);
        }
      }
      expect(session.state!.step, 0);
      game.onDispose();
      session.dispose();
    },
  );

  test(
    'manual camera survives actions and spell choice; recenter keeps zoom',
    () async {
      final session = LabSession(
        MemorySaveStore()..value = cameraRoom().encode(),
      );
      await session.load();
      final game = LabGame(session, (_) {})..onGameResize(Vector2(390, 844));
      game.panBy(const Offset(180, -100));
      game.zoomAt(1.4, const Offset(195, 422));
      final before = game.layoutFor(390, 844).origin;
      game.targetSpell = const Spell(Magic.force, Form.line);
      expect(game.layoutFor(390, 844).origin, before);
      await session.commit(
        const Intent(ActionKind.move, direction: Direction.east),
        animation: Duration.zero,
      );
      game.update(.5);
      expect(game.manualCamera, isTrue);
      expect(game.layoutFor(390, 844).origin, before);
      game.recenter();
      expect(game.manualCamera, isFalse);
      expect(game.zoom, 1.4);
      expect(game.isHeroVisible, isTrue);
      game.onDispose();
      session.dispose();
    },
  );

  test('map edges clamp without overscroll debt at both zoom bounds', () async {
    final session = LabSession(
      MemorySaveStore()..value = cameraRoom().encode(),
    );
    await session.load();
    final game = LabGame(session, (_) {})..onGameResize(Vector2(390, 844));
    game.viewRegion = const Rect.fromLTWH(10, 90, 370, 580);
    for (final zoom in [.75, 1.75]) {
      game.zoomAt(zoom, const Offset(195, 380));
      game.panBy(const Offset(100000, 100000));
      final edge = game.layoutFor(390, 844);
      expect(edge.origin, const Offset(10, 90));
      game.panBy(const Offset(-12, -12));
      expect(
        (game.layoutFor(390, 844).origin - const Offset(-2, 78)).distance,
        lessThan(0.000001),
      );
    }
    game.onDispose();
    session.dispose();
  });
}
