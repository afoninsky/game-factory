import 'package:flutter_test/flutter_test.dart';
import 'package:one_flip_ahead/game/one_flip_ahead_puzzles.dart';
import 'package:one_flip_ahead/ui/kitchen_food.dart';

void main() {
  test('menu selection is unique, seed-stable, and varies by seed', () {
    const pulseIds = <String>['a', 'b', 'c', 'd'];

    final first = KitchenMenu.forSeed(101, pulseIds).dishes.toList();
    final repeated = KitchenMenu.forSeed(101, pulseIds).dishes.toList();
    final anotherKitchen = KitchenMenu.forSeed(102, pulseIds).dishes.toList();

    expect(first, repeated);
    expect(first.toSet(), hasLength(pulseIds.length));
    expect(anotherKitchen.toSet(), hasLength(pulseIds.length));
    expect(anotherKitchen, isNot(equals(first)));
  });

  test('menu selects exactly N distinct meals from the full roster', () {
    for (final count in <int>[2, 3, 4]) {
      final pulseIds = List<String>.generate(count, (index) => 'meal-$index');
      final dishes = KitchenMenu.forSeed(500 + count, pulseIds).dishes.toList();

      expect(dishes, hasLength(count));
      expect(dishes.toSet(), hasLength(count));
      expect(dishes.every(KitchenDish.values.contains), isTrue);
    }
  });

  test('menu rejects a request larger than the food roster', () {
    final tooMany = List<String>.generate(
      KitchenDish.values.length + 1,
      (index) => 'meal-$index',
    );

    expect(() => KitchenMenu.forSeed(1, tooMany), throwsArgumentError);
  });

  test('run menu exhausts its bag before reuse and is seed-stable', () {
    List<List<KitchenDish>> collect(int seed) {
      final sequence = KitchenMenuSequence(seed: seed);
      return <List<KitchenDish>>[
        for (var kitchen = 0; kitchen < 6; kitchen += 1)
          sequence
              .forKitchen(
                const OneFlipAheadPuzzleFactory().generate(
                  PulseDifficulty.easy,
                  200 + kitchen,
                ),
                kitchenSerial: kitchen,
                runSeed: seed,
              )
              .dishes
              .toList(),
      ];
    }

    final first = collect(891);
    final replay = collect(891);

    expect(first, replay);
    expect(
      first.expand((dishes) => dishes).toSet(),
      KitchenDish.values.toSet(),
    );
    for (final kitchen in first) {
      expect(kitchen.toSet(), hasLength(kitchen.length));
    }
  });

  test('bag boundary avoids repeating a dish at the same destination', () {
    const factory = OneFlipAheadPuzzleFactory();
    final sequence = KitchenMenuSequence(seed: 217);
    Map<KitchenDish, String>? previousTargets;

    for (var kitchen = 0; kitchen < 8; kitchen += 1) {
      final level = factory.generate(PulseDifficulty.easy, 200 + kitchen);
      final menu = sequence.forKitchen(
        level,
        kitchenSerial: kitchen,
        runSeed: 217,
      );
      final targets = <KitchenDish, String>{
        for (final pulse in level.puzzle.pulses)
          menu.dishFor(pulse.id): pulse.targetExitId,
      };
      if (previousTargets case final previous?) {
        for (final dish in targets.keys.toSet().intersection(
          previous.keys.toSet(),
        )) {
          expect(targets[dish], isNot(previous[dish]), reason: dish.name);
        }
      }
      previousTargets = targets;
    }
  });
}
