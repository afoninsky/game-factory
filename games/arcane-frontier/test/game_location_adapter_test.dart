import 'package:arcane_frontier/game/laboratory.dart';
import 'package:arcane_frontier/location_framework/conservatory_layers.dart';
import 'package:arcane_frontier/location_framework/game_location_adapter.dart';
import 'package:arcane_frontier/location_framework/grid_location.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'every authored family crosses the game boundary without mask drift',
    () {
      for (final family in LocationFamily.values) {
        final layers = ConservatoryLayers.generate(family: family, seed: 41);
        final authored = layers.location;
        final game = ConservatoryGameLocationAdapter.fromLayers(layers);
        final context = family.name;

        expect(game.id, 'buried-conservatory-${family.name}-41');
        expect(game.family, family.name);
        expect(game.diagnostics, isEmpty, reason: context);
        expect(game.walk, unorderedEquals(authored.walk), reason: context);
        expect(
          game.collision,
          unorderedEquals(authored.collision),
          reason: context,
        );
        expect(game.floodFill(), unorderedEquals(game.walk), reason: context);
        expect(
          game.tiles.entries
              .where((entry) => entry.value == Terrain.wall)
              .map((entry) => entry.key),
          unorderedEquals(authored.wall),
        );
        expect(
          game.features.keys,
          unorderedEquals(authored.floor.difference(authored.walk)),
        );
        expect(
          game.tiles.keys.where(game.isWalkable),
          unorderedEquals(authored.walk),
        );
        expect(game.interactions, hasLength(authored.fixtures.length));
        for (final interaction in game.interactions) {
          expect(game.walk, contains(interaction.approach));
          expect(game.collision, contains(interaction.cell));
          expect(game.features[interaction.cell]?.device, isTrue);
          expect(game.tiles[interaction.mount], Terrain.wall);
        }
      }
    },
  );

  test('adapter generation is explicit and does not create gameplay state', () {
    final game = ConservatoryGameLocationAdapter.generate(
      family: LocationFamily.loop,
      seed: 73,
    );
    expect(game.id, 'buried-conservatory-loop-73');
    expect(game.entry, isNot(game.exit));
    expect(
      game.interactions.every((point) => point.systemId == 'pipe-main'),
      isTrue,
    );
  });
}
