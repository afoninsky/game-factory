# Knellburrow model API

Import `package:vault_expedition/model/knellburrow_game.dart`.

The UI owns rendering and input mapping. `KnellburrowGame` owns all rules,
generation, RNG state, turn order, visibility, progression, statistics, and
persistence. It never reads a clock.

```dart
final game = KnellburrowGame.newRun(seed);

ActionResult move(int dx, int dy); // orthogonal; bumps attack enemies
ActionResult guard();
ActionResult pulse();
ActionResult heal();
ActionResult interact();            // seal, exit, or stairs
ActionResult descend();             // alias for interact at stairs
ActionResult chooseUpgrade(UpgradeType upgrade);

Map<String, Object?> toJson();
static KnellburrowGame fromJson(Map<String, Object?> json);
```

Every command returns `ActionResult(accepted, turnSpent, events)`. Invalid
commands are free. A successful play action spends exactly one turn and runs
the enemy phase; taking stairs opens upgrade choice without an enemy phase,
and choosing an offered upgrade enters the next depth without spending a turn.

Primary read-only state:

```dart
int seed, depth, turn, pressure, pressureThreshold;
RunStatus status; // playing, choosingUpgrade, won, lost
DefeatCause? defeatCause;
PlayerState player;
FloorState floor;
List<UpgradeOffer> upgradeOffers;
List<GameEvent> eventLog;
RunStats stats;

Iterable<Position> visibleCells;
Iterable<Position> rememberedCells;
Iterable<EnemyState> visibleEnemies;
Iterable<EnemyIntentView> visibleIntentions;
```

`FloorState` exposes `width`, `height`, `tiles`, `enemies`, `pickups`,
`sealPosition`, `stairsPosition`, and `exitPosition`. Query helpers are
`tileAt(Position)`, `isWalkable(Position)`, `isVisible(Position)`, and
`isRemembered(Position)`, and `isHazardActive(Position)` (hazards are static).
Positions, enemies, intents, pickups, upgrades,
events, player state, and stats are immutable view values.

Exact view fields and enums:

```dart
PlayerState {
  Position position;
  int hp, maxHp, damage, guardBlock;
  int charge, maxCharge, pulseCost, pulseDamage, pulseRadius;
  int salves, healAmount, xp, xpToNext, level;
  bool hasSeal, guarding;
}
EnemyState {
  int id; EnemyType type; Position position; int hp, maxHp;
  bool active, stunned; EnemyIntentView? intent;
}
EnemyIntentView {
  int enemyId; EnemyIntentKind kind; List<Position> cells; int damage;
}
PickupState { Position position; PickupType type; int amount; }
RunStats {
  int turns, floorsCleared, kills, damageDealt, damageTaken;
  int pulses, guards, salvesUsed, shards, upgrades;
}
GameEvent {
  EventKind kind; String message; int turn;
  Position? position; int? sourceId, amount;
}

TileType { wall, floor, hazard, seal, stairs, exit }
PickupType { salve, charge, shards }
EnemyType { shardling, husk, cantor, bellheart }
EnemyIntentKind { melee, line, radial }
RunStatus { playing, choosingUpgrade, won, lost }
DefeatCause { enemy, pressure, hazard }
UpgradeType { damage, hp, pulse, guard, healing, pressure }
```

`GameEvent.kind` is a stable semantic cue for audio/animation:
`move`, `attack`, `hit`, `guard`, `pulse`, `heal`, `pickup`, `seal`, `stairs`,
`intent`, `stun`, `kill`, `levelUp`, `pressure`, `upgrade`, `win`, and `loss`.
`GameEvent.message` is a short readable activity-log line; optional `position`,
`sourceId`, and `amount` support presentation without parsing the message.

`UpgradeOffer` supplies `type`, `title`, and `description`. Only a currently
offered `UpgradeType` is accepted by `chooseUpgrade`.

Save JSON is a complete deterministic snapshot, including the selected seed,
current PRNG state, floor, pending enemy intents, fog memory, offers, event log,
and run stats. Loading it and issuing the same commands yields identical JSON.
