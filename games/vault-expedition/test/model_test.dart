import 'dart:collection';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:vault_expedition/model/knellburrow_game.dart';

import 'policy_support.dart';

void main() {
  group('procedural floor', () {
    test('all carved terrain and objectives are reachable across seeds', () {
      for (var seed = 0; seed < 40; seed++) {
        final game = KnellburrowGame.newRun(seed);
        final reachable = _reachable(game.floor, game.player.position);
        final walkable = <Position>{
          for (var y = 0; y < game.floor.height; y++)
            for (var x = 0; x < game.floor.width; x++)
              if (game.floor.isWalkable(Position(x, y))) Position(x, y),
        };
        expect(
          reachable,
          walkable,
          reason: 'disconnected floor for seed $seed',
        );
        expect(
          reachable,
          contains(game.floor.sealPosition),
          reason: 'seal for seed $seed',
        );
        expect(
          reachable,
          contains(game.floor.stairsPosition),
          reason: 'stairs for seed $seed',
        );
        expect(
          walkable.where((p) => game.floor.tileAt(p) == TileType.hazard).length,
          greaterThanOrEqualTo(3),
        );
        expect(
          game.floor.pickups.map((pickup) => pickup.type).toSet(),
          PickupType.values.toSet(),
        );
        expect(
          game.floor.enemies.map((enemy) => enemy.type),
          contains(EnemyType.husk),
        );
      }
    });

    test('seed controls generation and fog remembers explored terrain', () {
      final first = KnellburrowGame.newRun(42);
      final same = KnellburrowGame.newRun(42);
      final other = KnellburrowGame.newRun(43);
      expect(jsonEncode(first.toJson()), jsonEncode(same.toJson()));
      expect(jsonEncode(first.toJson()), isNot(jsonEncode(other.toJson())));
      expect(first.rememberedCells.toSet(), first.visibleCells.toSet());

      final step = _firstOpenStep(first);
      first.move(step.x, step.y);
      expect(
        first.rememberedCells.length,
        greaterThanOrEqualTo(first.visibleCells.length),
      );
    });

    test('the depth-four exit is a distant reachable finale', () {
      final stairGame = _stairsArena()..interact();
      final json = _deepCopy(stairGame.toJson());
      json['depth'] = 3;
      final game = KnellburrowGame.fromJson(json);
      game.chooseUpgrade(game.upgradeOffers.first.type);

      final distances = _distances(game.floor, game.player.position);
      expect(game.depth, 4);
      expect(game.floor.exitPosition, isNotNull);
      expect(distances[game.floor.exitPosition], greaterThanOrEqualTo(8));
      expect(
        game.floor.enemies
            .singleWhere((enemy) => enemy.type == EnemyType.bellheart)
            .position,
        game.floor.exitPosition,
      );
    });
  });

  group('deterministic turn rules', () {
    test(
      'invalid actions are free and successful actions spend exactly one turn',
      () {
        final game = _arena();
        final before = game.toJson();
        final invalid = game.move(1, 1);
        expect(invalid.accepted, isFalse);
        expect(invalid.turnSpent, isFalse);
        expect(game.turn, 0);
        expect(jsonEncode(game.toJson()), jsonEncode(before));

        final valid = game.guard();
        expect(valid.accepted, isTrue);
        expect(valid.turnSpent, isTrue);
        expect(game.turn, 1);
        expect(valid.events.map((event) => event.turn).toSet(), <int>{
          game.turn,
        });
      },
    );

    test('telegraphs lock next-turn cells and allow a clean dodge', () {
      final game = _arena(enemyType: EnemyType.husk, enemyHp: 8);
      final hp = game.player.hp;
      game.guard();
      final intent = game.visibleIntentions.single;
      expect(intent.kind, EnemyIntentKind.melee);
      expect(intent.cells, contains(const Position(3, 3)));

      final dodge = game.move(-1, 0);
      expect(dodge.accepted, isTrue);
      expect(game.player.position, const Position(2, 3));
      expect(game.player.hp, hp);
      expect(
        dodge.events
            .where((event) => event.kind == EventKind.attack)
            .single
            .amount,
        0,
      );
    });

    test('guard blocks once across the whole enemy turn', () {
      final game = _arena(enemyType: EnemyType.husk, enemyHp: 8);
      game.guard();
      final hp = game.player.hp;
      final result = game.guard();
      expect(game.player.hp, hp - 1, reason: 'husk 4 damage minus guard 3');
      expect(
        result.events
            .where((event) => event.kind == EventKind.guard)
            .map((event) => event.amount),
        contains(3),
      );
      expect(game.visibleIntentions, isEmpty);
    });

    test('pulse spends charge, raises pressure, cancels intent, and skips one enemy phase', () {
      final game = _arena(enemyType: EnemyType.husk, enemyHp: 8);
      game.guard();
      expect(game.visibleIntentions, isNotEmpty);
      final result = game.pulse();
      expect(game.player.charge, 3);
      expect(game.pressure, 8, reason: 'normal guard +1 then pulse +7');
      expect(game.floor.enemies.single.hp, 5);
      expect(game.visibleIntentions, isEmpty);
      expect(
        result.events.map((event) => event.kind),
        contains(EventKind.stun),
      );
      expect(game.player.hp, game.player.maxHp);
    });

    test('a pulse kill refunds one bounded charge and awards XP', () {
      final game = _arena(enemyType: EnemyType.shardling, enemyHp: 3);
      game.pulse();
      expect(game.floor.enemies, isEmpty);
      expect(game.player.charge, 4, reason: '5 - 2 pulse + 1 kill');
      expect(game.player.xp, 1);
      expect(game.stats.kills, 1);
    });

    test('damage diagnostics clamp overkill to remaining enemy health', () {
      final game = _arena(enemyType: EnemyType.shardling, enemyHp: 1);
      final result = game.move(1, 0);
      final hit = result.events.singleWhere(
        (event) => event.kind == EventKind.hit,
      );
      expect(game.floor.enemies, isEmpty);
      expect(game.stats.damageDealt, 1);
      expect(hit.amount, 1);
      expect(hit.message, contains('deals 1'));
    });

    test(
      'full snapshot round-trips and continues byte-for-byte deterministically',
      () {
        final original = _arena(enemyType: EnemyType.husk, enemyHp: 8);
        original.guard();
        original.pulse();
        original.move(-1, 0);
        final encoded = jsonEncode(original.toJson());
        final restored = KnellburrowGame.fromJson(
          (jsonDecode(encoded) as Map).cast<String, Object?>(),
        );
        expect(jsonEncode(restored.toJson()), encoded);

        for (var i = 0; i < 6; i++) {
          original.guard();
          restored.guard();
          expect(jsonEncode(restored.toJson()), jsonEncode(original.toJson()));
        }
      },
    );

    test('semantically corrupt JSON is rejected before gameplay reads it', () {
      final corruptions = <void Function(Map<String, Object?>)>[
        (json) {
          final player = (json['player']! as Map).cast<String, Object?>();
          player['position'] = const Position(99, 3).toJson();
        },
        (json) {
          final floor = (json['floor']! as Map).cast<String, Object?>();
          (floor['tiles']! as List).removeLast();
        },
        (json) {
          final floor = (json['floor']! as Map).cast<String, Object?>();
          final enemy = ((floor['enemies']! as List).first as Map)
              .cast<String, Object?>();
          enemy['position'] = const Position(-1, 3).toJson();
        },
        (json) {
          final floor = (json['floor']! as Map).cast<String, Object?>();
          floor['sealPosition'] = const Position(30, 30).toJson();
        },
        (json) {
          final floor = (json['floor']! as Map).cast<String, Object?>();
          final tiles = (floor['tiles']! as List).cast<List<Object?>>();
          tiles[1][1] = 'unknown_tile';
        },
        (json) => json['status'] = 'unknown_status',
      ];

      final valid = KnellburrowGame.newRun(42).toJson();
      for (final corrupt in corruptions) {
        final json = _deepCopy(valid);
        corrupt(json);
        expect(
          () => KnellburrowGame.fromJson(json),
          throwsA(isA<FormatException>()),
        );
      }
      expect(
        jsonEncode(KnellburrowGame.fromJson(_deepCopy(valid)).toJson()),
        jsonEncode(valid),
      );
    });
  });

  group('progression and endings', () {
    test('three kills level up modestly and retain bounded charge', () {
      final game = _arena(
        enemyCount: 3,
        enemyType: EnemyType.shardling,
        enemyHp: 3,
      );
      game.pulse();
      expect(game.stats.kills, 3);
      expect(game.player.level, 2);
      expect(game.player.xp, 0);
      expect(game.player.maxHp, 19);
      expect(game.player.damage, 4);
      expect(game.player.charge, game.player.maxCharge);
    });

    test(
      'stairs open three seeded upgrades and transition has no enemy tick',
      () {
        final game = _stairsArena();
        final result = game.interact();
        expect(result.accepted, isTrue);
        expect(game.status, RunStatus.choosingUpgrade);
        expect(game.upgradeOffers.length, 3);
        expect(game.upgradeOffers.map((offer) => offer.type).toSet().length, 3);
        final turnAtChoice = game.turn;
        final choice = game.upgradeOffers.first.type;
        final transition = game.chooseUpgrade(choice);
        expect(transition.turnSpent, isFalse);
        expect(game.turn, turnAtChoice);
        expect(game.depth, 2);
        expect(game.status, RunStatus.playing);
        expect(game.stats.floorsCleared, 1);
        expect(game.stats.upgrades, 1);
        expect(game.player.charge, greaterThanOrEqualTo(2));
      },
    );

    test('Bellheart must die before taking the final seal to win', () {
      final game = _finalArena();
      expect(game.interact().accepted, isFalse);
      game.move(1, 0);
      expect(game.floor.enemies, isEmpty);
      game.move(1, 0);
      final result = game.interact();
      expect(result.accepted, isTrue);
      expect(game.status, RunStatus.won);
      expect(game.stats.floorsCleared, 4);
      expect(
        result.events.map((event) => event.kind),
        containsAll(<EventKind>[EventKind.seal, EventKind.win]),
      );
    });

    test('pressure defeats safe waiting and retry starts a clean deterministic run', () {
      final game = _emptyArena(hp: 3);
      while (game.status == RunStatus.playing) {
        game.guard();
        expect(game.turn, lessThan(200));
      }
      expect(game.status, RunStatus.lost);
      expect(game.defeatCause, DefeatCause.pressure);
      expect(game.stats.shards, 0);

      final retry = KnellburrowGame.newRun(game.seed);
      expect(retry.status, RunStatus.playing);
      expect(retry.turn, 0);
      expect(retry.player.hp, retry.player.maxHp);
      expect(
        jsonEncode(retry.toJson()),
        jsonEncode(KnellburrowGame.newRun(game.seed).toJson()),
      );
    });
  });

  test('visible-state skilled policy wins while repetitive policies lose', () {
    final skilled = <PolicyReport>[
      for (final seed in <int>[1, 7, 42]) runSkilledPolicy(seed),
    ];
    final guardOnly = runGuardOnlyPolicy(42);
    final pulseMash = runPulseMashPolicy(42);
    final report = <String, Object?>{
      'skilled': skilled.map((result) => result.toJson()).toList(),
      'guardOnly': guardOnly.toJson(),
      'pulseMash': pulseMash.toJson(),
    };
    // This JSON includes the reproducible seed/action sequence used by browser
    // and device smoke tests without exposing model-only shortcuts.
    // ignore: avoid_print
    print('KNELLBURROW_POLICY_REPORT=${jsonEncode(report)}');

    for (final result in skilled) {
      expect(
        result.status,
        RunStatus.won,
        reason: 'skilled seed ${result.seed}',
      );
      expect(result.turns, lessThan(900));
      expect(result.kills, greaterThan(0));
    }
    expect(guardOnly.status, RunStatus.lost);
    expect(guardOnly.shards, 0);
    expect(pulseMash.status, RunStatus.lost);
    expect(pulseMash.shards, 0);
  });
}

Set<Position> _reachable(FloorState floor, Position start) {
  return _distances(floor, start).keys.toSet();
}

Map<Position, int> _distances(FloorState floor, Position start) {
  final reached = <Position>{start};
  final distances = <Position, int>{start: 0};
  final queue = Queue<Position>()..add(start);
  while (queue.isNotEmpty) {
    final current = queue.removeFirst();
    for (final next in <Position>[
      Position(current.x + 1, current.y),
      Position(current.x - 1, current.y),
      Position(current.x, current.y + 1),
      Position(current.x, current.y - 1),
    ]) {
      if (next.x < 0 ||
          next.x >= floor.width ||
          next.y < 0 ||
          next.y >= floor.height) {
        continue;
      }
      if (floor.isWalkable(next) && reached.add(next)) {
        distances[next] = distances[current]! + 1;
        queue.add(next);
      }
    }
  }
  return distances;
}

Position _firstOpenStep(KnellburrowGame game) {
  for (final delta in const <Position>[
    Position(1, 0),
    Position(-1, 0),
    Position(0, 1),
    Position(0, -1),
  ]) {
    final target = Position(
      game.player.position.x + delta.x,
      game.player.position.y + delta.y,
    );
    if (game.floor.isWalkable(target) &&
        !game.floor.enemies.any((enemy) => enemy.position == target)) {
      return delta;
    }
  }
  throw StateError('generated start has no open step');
}

KnellburrowGame _arena({
  EnemyType enemyType = EnemyType.husk,
  int enemyHp = 8,
  int enemyCount = 1,
}) {
  final game = _emptyArena();
  final json = _deepCopy(game.toJson());
  final floor = (json['floor']! as Map).cast<String, Object?>();
  final positions = <Position>[
    const Position(4, 3),
    const Position(3, 4),
    const Position(2, 3),
  ];
  floor['enemies'] = <Object?>[
    for (var i = 0; i < enemyCount; i++)
      <String, Object?>{
        'id': i + 1,
        'type': enemyType.name,
        'position': positions[i].toJson(),
        'hp': enemyHp,
        'maxHp': enemyType == EnemyType.shardling ? 4 : enemyHp,
        'activated': false,
        'wakeTurns': 0,
        'stunnedTurns': 0,
        'recoveryTurns': 0,
        'attacks': 0,
        'intent': null,
      },
  ];
  json['nextEnemyId'] = enemyCount + 1;
  return KnellburrowGame.fromJson(json);
}

KnellburrowGame _emptyArena({int hp = 18}) {
  final json = _deepCopy(KnellburrowGame.newRun(99).toJson());
  json['turn'] = 0;
  json['pressure'] = 0;
  json['pressureTurns'] = 0;
  json['events'] = <Object?>[];
  json['stats'] = <String, Object?>{
    'turns': 0,
    'floorsCleared': 0,
    'kills': 0,
    'damageDealt': 0,
    'damageTaken': 0,
    'pulses': 0,
    'guards': 0,
    'salvesUsed': 0,
    'shards': 0,
    'upgrades': 0,
  };
  final player = (json['player']! as Map).cast<String, Object?>();
  player['position'] = const Position(3, 3).toJson();
  player['hp'] = hp;
  player['maxHp'] = hp;
  final floor = (json['floor']! as Map).cast<String, Object?>();
  floor['tiles'] = <Object?>[
    for (var y = 0; y < KnellburrowGame.mapHeight; y++)
      <String>[
        for (var x = 0; x < KnellburrowGame.mapWidth; x++)
          if (x == 0 ||
              y == 0 ||
              x == KnellburrowGame.mapWidth - 1 ||
              y == KnellburrowGame.mapHeight - 1)
            TileType.wall.name
          else
            TileType.floor.name,
      ],
  ];
  floor['enemies'] = <Object?>[];
  floor['pickups'] = <Object?>[];
  floor['sealPosition'] = const Position(8, 10).toJson();
  floor['stairsPosition'] = const Position(9, 10).toJson();
  floor['exitPosition'] = null;
  final tiles = (floor['tiles']! as List).cast<List<Object?>>();
  tiles[10][8] = TileType.seal.name;
  tiles[10][9] = TileType.stairs.name;
  floor['visible'] = _allInteriorPositions();
  floor['remembered'] = _allInteriorPositions();
  return KnellburrowGame.fromJson(json);
}

KnellburrowGame _stairsArena() {
  final json = _deepCopy(_emptyArena().toJson());
  final player = (json['player']! as Map).cast<String, Object?>();
  player['hasSeal'] = true;
  final floor = (json['floor']! as Map).cast<String, Object?>();
  final tiles = (floor['tiles']! as List).cast<List<Object?>>();
  final seal = Position.fromJson(
    (floor['sealPosition']! as Map).cast<String, Object?>(),
  );
  tiles[seal.y][seal.x] = TileType.floor.name;
  tiles[3][3] = TileType.stairs.name;
  floor['stairsPosition'] = const Position(3, 3).toJson();
  return KnellburrowGame.fromJson(json);
}

KnellburrowGame _finalArena() {
  final json = _deepCopy(_emptyArena().toJson());
  json['depth'] = 4;
  final player = (json['player']! as Map).cast<String, Object?>();
  player['position'] = const Position(2, 3).toJson();
  final floor = (json['floor']! as Map).cast<String, Object?>();
  final tiles = (floor['tiles']! as List).cast<List<Object?>>();
  tiles[3][3] = TileType.exit.name;
  floor['exitPosition'] = const Position(3, 3).toJson();
  floor['sealPosition'] = const Position(3, 3).toJson();
  floor['stairsPosition'] = null;
  floor['enemies'] = <Object?>[
    <String, Object?>{
      'id': 1,
      'type': EnemyType.bellheart.name,
      'position': const Position(3, 3).toJson(),
      'hp': 3,
      'maxHp': 18,
      'activated': false,
      'wakeTurns': 0,
      'stunnedTurns': 0,
      'recoveryTurns': 0,
      'attacks': 0,
      'intent': null,
    },
  ];
  json['nextEnemyId'] = 2;
  return KnellburrowGame.fromJson(json);
}

List<Object?> _allInteriorPositions() => <Object?>[
  for (var y = 1; y < KnellburrowGame.mapHeight - 1; y++)
    for (var x = 1; x < KnellburrowGame.mapWidth - 1; x++)
      Position(x, y).toJson(),
];

Map<String, Object?> _deepCopy(Map<String, Object?> source) =>
    (jsonDecode(jsonEncode(source)) as Map).cast<String, Object?>();
