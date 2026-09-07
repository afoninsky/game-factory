import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../game/one_flip_ahead_puzzles.dart';

enum KitchenDish {
  pizza,
  ramen,
  sushi,
  cake,
  burger,
  fish,
  tacos,
  roastChicken,
  croissant,
  waffles,
  kebabs,
  sundae,
}

final class KitchenMenu {
  KitchenMenu._(this._byPulseId);

  factory KitchenMenu.forLevel(OneFlipAheadLevel level) => KitchenMenu.forSeed(
    level.seed,
    level.puzzle.pulses.map((pulse) => pulse.id).toList(growable: false),
  );

  factory KitchenMenu.forSeed(int seed, List<String> pulseIds) {
    final pool = KitchenDish.values.toList(growable: true);
    if (pulseIds.length > pool.length) {
      throw ArgumentError.value(
        pulseIds.length,
        'pulseIds',
        'Cannot select more unique meals than the roster contains',
      );
    }
    var state = (seed ^ 0x6D2B79F5) & 0x7FFFFFFF;
    for (var index = pool.length - 1; index > 0; index -= 1) {
      state = (state * 1103515245 + 12345) & 0x7FFFFFFF;
      final swapIndex = state % (index + 1);
      final value = pool[index];
      pool[index] = pool[swapIndex];
      pool[swapIndex] = value;
    }
    return KitchenMenu._(<String, KitchenDish>{
      for (var index = 0; index < pulseIds.length; index += 1)
        pulseIds[index]: pool[index],
    });
  }

  final Map<String, KitchenDish> _byPulseId;

  KitchenDish dishFor(String pulseId) => _byPulseId[pulseId]!;

  Iterable<KitchenDish> get dishes => _byPulseId.values;

  Map<String, KitchenDish> get assignments =>
      Map<String, KitchenDish>.unmodifiable(_byPulseId);
}

/// Deterministic presentation variety for one shift.
final class KitchenMenuSequence {
  KitchenMenuSequence({required int seed})
    : _runSeed = seed,
      _state = _initialState(seed) {
    _refill(const <KitchenDish>{});
  }

  int _runSeed;
  int _state;
  int _lastKitchenSerial = -1;
  final List<KitchenDish> _remaining = <KitchenDish>[];
  final Map<int, KitchenMenu> _menus = <int, KitchenMenu>{};
  Map<KitchenDish, String> _previousTargets = <KitchenDish, String>{};

  KitchenMenu forKitchen(
    OneFlipAheadLevel level, {
    required int kitchenSerial,
    required int runSeed,
  }) {
    if (runSeed != _runSeed) reset(runSeed);
    if (_menus[kitchenSerial] case final cached?) return cached;
    if (kitchenSerial != _lastKitchenSerial + 1) {
      throw StateError('Kitchen menus must be requested in shift order');
    }

    final selected = <KitchenDish>{};
    final assignments = <String, KitchenDish>{};
    final currentTargets = <KitchenDish, String>{};
    for (final pulse in level.puzzle.pulses) {
      if (_remaining.isEmpty) _refill(selected);
      var index = _remaining.indexWhere(
        (dish) =>
            !selected.contains(dish) &&
            _previousTargets[dish] != pulse.targetExitId,
      );
      if (index < 0) {
        index = _remaining.indexWhere((dish) => !selected.contains(dish));
      }
      if (index < 0) {
        _refill(selected);
        index = _remaining.indexWhere(
          (dish) => _previousTargets[dish] != pulse.targetExitId,
        );
      }
      if (index < 0) index = 0;
      final dish = _remaining.removeAt(index);
      selected.add(dish);
      assignments[pulse.id] = dish;
      currentTargets[dish] = pulse.targetExitId;
    }

    final menu = KitchenMenu._(assignments);
    _menus[kitchenSerial] = menu;
    _lastKitchenSerial = kitchenSerial;
    _previousTargets = currentTargets;
    return menu;
  }

  void reset(int seed) {
    _runSeed = seed;
    _state = _initialState(seed);
    _lastKitchenSerial = -1;
    _remaining.clear();
    _menus.clear();
    _previousTargets = <KitchenDish, String>{};
    _refill(const <KitchenDish>{});
  }

  void _refill(Set<KitchenDish> excluded) {
    final refill = KitchenDish.values
        .where((dish) => !excluded.contains(dish))
        .toList(growable: true);
    for (var index = refill.length - 1; index > 0; index -= 1) {
      _state = (_state * 1103515245 + 12345) & 0x7FFFFFFF;
      final swapIndex = _state % (index + 1);
      final value = refill[index];
      refill[index] = refill[swapIndex];
      refill[swapIndex] = value;
    }
    _remaining.addAll(refill);
  }

  static int _initialState(int seed) => (seed ^ 0x6D2B79F5) & 0x7FFFFFFF;
}

extension KitchenDishPresentation on KitchenDish {
  String get label => switch (this) {
    KitchenDish.pizza => 'Pizza',
    KitchenDish.ramen => 'Ramen',
    KitchenDish.sushi => 'Sushi',
    KitchenDish.cake => 'Cake',
    KitchenDish.burger => 'Burger',
    KitchenDish.fish => 'Grilled fish',
    KitchenDish.tacos => 'Tacos',
    KitchenDish.roastChicken => 'Roast chicken',
    KitchenDish.croissant => 'Croissant',
    KitchenDish.waffles => 'Waffles',
    KitchenDish.kebabs => 'Kebabs',
    KitchenDish.sundae => 'Sundae',
  };

  String get assetPath => switch (index ~/ 4) {
    0 => 'assets/images/food-dishes-v1.png',
    1 => 'assets/images/food-dishes-v2.png',
    _ => 'assets/images/food-dishes-v3.png',
  };

  Alignment get sheetAlignment => switch (index % 4) {
    0 => Alignment.topLeft,
    1 => Alignment.topRight,
    2 => Alignment.bottomLeft,
    _ => Alignment.bottomRight,
  };

  ui.Rect sourceRect(ui.Image sheet) {
    final halfWidth = sheet.width / 2;
    final halfHeight = sheet.height / 2;
    return ui.Rect.fromLTWH(
      index.isOdd ? halfWidth : 0,
      index % 4 >= 2 ? halfHeight : 0,
      halfWidth,
      halfHeight,
    );
  }
}

final class KitchenFoodSprite extends StatelessWidget {
  const KitchenFoodSprite({required this.dish, required this.size, super.key});

  final KitchenDish dish;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      image: true,
      label: dish.label,
      child: SizedBox.square(
        dimension: size,
        child: ClipRect(
          child: OverflowBox(
            alignment: dish.sheetAlignment,
            minWidth: size * 2,
            maxWidth: size * 2,
            minHeight: size * 2,
            maxHeight: size * 2,
            child: Image.asset(
              dish.assetPath,
              width: size * 2,
              height: size * 2,
              fit: BoxFit.fill,
              filterQuality: FilterQuality.medium,
              excludeFromSemantics: true,
            ),
          ),
        ),
      ),
    );
  }
}
