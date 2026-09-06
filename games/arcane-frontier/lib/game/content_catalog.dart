import 'laboratory.dart';

class MonsterDefinition {
  const MonsterDefinition(
    this.kind,
    this.name,
    this.description,
    this.health,
    this.art,
  );
  final Behavior kind;
  final String name, description, art;
  final int health;
  Actor materialize(String id, Cell cell, String room) => Actor(
    id: id,
    cell: cell,
    hp: health,
    behavior: kind,
    home: cell,
    group: room,
    script: kind == Behavior.walker
        ? const [
            Intent(ActionKind.move, direction: Direction.east),
            Intent(ActionKind.move, direction: Direction.west),
          ]
        : const [],
  );
}

extension CreatureContent on Behavior {
  MonsterDefinition? get definition => switch (this) {
    Behavior.hero => null,
    Behavior.defender => const MonsterDefinition(
      Behavior.defender,
      'Root defender',
      'Holds its ground. Strikes an adjacent cardinal tile for 1 damage.',
      3,
      'guardian',
    ),
    Behavior.walker => const MonsterDefinition(
      Behavior.walker,
      'Wandering construct',
      'A predictable moving target. Compare a fixed-cell spell with its next step.',
      3,
      'guardian',
    ),
    Behavior.pursuer => const MonsterDefinition(
      Behavior.pursuer,
      'Briar hound',
      'Follows what it can see. Fixed-cell melee, 1 damage. Use terrain to change its approach.',
      3,
      'pursuer',
    ),
    Behavior.charger => const MonsterDefinition(
      Behavior.charger,
      'Flint boar',
      'Winds up, charges up to three tiles for 2 damage, then recovers. Its lane stays fixed.',
      4,
      'charger',
    ),
    Behavior.sentinel => const MonsterDefinition(
      Behavior.sentinel,
      'Glass sentinel',
      'Winds up a three-tile ray for 2 damage, then recovers. Its fire can hit other creatures.',
      6,
      'sentinel',
    ),
    Behavior.territorial => const MonsterDefinition(
      Behavior.territorial,
      'Antler warden',
      'Warns before defending its four-tile territory. Lure it away from what it guards.',
      4,
      'warden',
    ),
  };
}

extension FeatureContent on FeatureKind {
  String get label => switch (this) {
    FeatureKind.crate => 'Timber crate',
    FeatureKind.stone => 'Stone weight',
    FeatureKind.plate => 'Heavy pressure plate',
    FeatureKind.gate => 'Linked stone gate',
    FeatureKind.spellDevice => 'Spell lectern',
    FeatureKind.summonDevice => 'Materialization prism',
    FeatureKind.materialDevice => 'Matter cabinet',
    FeatureKind.studyDevice => 'Study archive',
  };
  String get description => switch (this) {
    FeatureKind.crate => 'Push with Force or Interact from beside it. Heat consumes it into fire; Cold extinguishes the fire.',
    FeatureKind.stone => 'Pushable, fireproof and heavy enough to hold a plate. It blocks movement and physical corners.',
    FeatureKind.plate => 'A crate or stone weight opens its linked gate. Your weight alone is not enough.',
    FeatureKind.gate => 'Opens while its plate is weighted. Holds open for an occupant; never crushes. Closed stone blocks spells.',
    FeatureKind.spellDevice => 'Choose any three available spells. Preparing restores a safe baseline and ends a live exercise.',
    FeatureKind.summonDevice => 'Choose from every available creature. Materialize one to three in a controlled exercise.',
    FeatureKind.materialDevice => 'Choose an available material or movable obstacle, then place it on a clear workshop tile.',
    FeatureKind.studyDevice => 'Revisit the eight original field studies. Their progress is kept separately.',
  };
}

class MaterialDefinition {
  const MaterialDefinition(
    this.id,
    this.name,
    this.description, {
    this.terrain,
    this.feature,
  });
  final String id, name, description;
  final Terrain? terrain;
  final FeatureKind? feature;
}

/// Production definitions are the roster. Training UI never maintains a copy.
class GameContent {
  static List<Spell> get spells => Spell.all;
  static List<MonsterDefinition> get monsters => [
    for (final kind in Behavior.values)
      if (kind.definition != null) kind.definition!,
  ];
  static List<MaterialDefinition> get materials => [
    for (final terrain in Terrain.values)
      MaterialDefinition(
        'terrain/${terrain.name}',
        title(terrain.name),
        switch (terrain) {
          Terrain.water =>
            'Hazardous water. Cold makes safe ice; Heat reverses it.',
          Terrain.ice =>
            'Safe for everyone. Heat melts it into hazardous water.',
          Terrain.fuel =>
            'Walkable fuel. Heat ignites it; fire can spread through it.',
          Terrain.roots =>
            'Blocking overgrowth. Heat burns a passage through it.',
          Terrain.fire => 'Finite fire: hurts occupants, destroys exposed specimens and spreads to fuel.',
          Terrain.wall => 'Solid stone blocks movement, sight and spell rays.',
          Terrain.spent => 'Safe spent ground. Heat cannot reignite it.',
          Terrain.ground => 'Ordinary safe ground.',
        },
        terrain: terrain,
      ),
    for (final kind in FeatureKind.values.where(
      (kind) => Feature(kind).movable,
    ))
      MaterialDefinition(
        'object/${kind.name}',
        kind.label,
        kind.description,
        feature: kind,
      ),
  ];
}
