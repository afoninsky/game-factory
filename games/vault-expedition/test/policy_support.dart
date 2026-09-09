import 'dart:collection';

import 'package:vault_expedition/model/knellburrow_game.dart';

class PolicyReport {
  const PolicyReport({
    required this.seed,
    required this.status,
    required this.turns,
    required this.shards,
    required this.kills,
    required this.actions,
  });

  final int seed;
  final RunStatus status;
  final int turns;
  final int shards;
  final int kills;
  final List<String> actions;

  Map<String, Object?> toJson() => <String, Object?>{
    'seed': seed,
    'status': status.name,
    'turns': turns,
    'shards': shards,
    'kills': kills,
    'actions': actions,
  };
}

PolicyReport runSkilledPolicy(int seed, {int turnLimit = 900}) {
  final game = KnellburrowGame.newRun(seed);
  final actions = <String>[];
  var rejectedInARow = 0;
  while (game.status != RunStatus.won &&
      game.status != RunStatus.lost &&
      game.turn < turnLimit) {
    if (game.status == RunStatus.choosingUpgrade) {
      final priorities = <UpgradeType>[
        UpgradeType.damage,
        UpgradeType.hp,
        UpgradeType.pulse,
        UpgradeType.guard,
        UpgradeType.healing,
        UpgradeType.pressure,
      ];
      final choice = priorities.firstWhere(
        (type) => game.upgradeOffers.any((offer) => offer.type == type),
      );
      game.chooseUpgrade(choice);
      actions.add('upgrade:${choice.name}');
      continue;
    }

    final tile = game.floor.tileAt(game.player.position);
    if (tile == TileType.seal ||
        tile == TileType.stairs ||
        tile == TileType.exit) {
      final result = game.interact();
      if (result.accepted) {
        actions.add('interact');
        rejectedInARow = 0;
        continue;
      }
    }

    if (game.player.hp <= game.player.maxHp - game.player.healAmount &&
        game.player.salves > 0) {
      game.heal();
      actions.add('heal');
      continue;
    }

    final threatened = game.visibleIntentions
        .where((intent) => intent.cells.contains(game.player.position))
        .toList();
    if (threatened.isNotEmpty) {
      final safe = _safeDodge(game);
      if (safe != null) {
        final delta = _delta(game.player.position, safe);
        game.move(delta.x, delta.y);
        actions.add('move:${delta.x},${delta.y}');
      } else if (game.player.charge >= game.player.pulseCost) {
        game.pulse();
        actions.add('pulse');
      } else {
        game.guard();
        actions.add('guard');
      }
      continue;
    }

    final adjacent = game.visibleEnemies
        .where((enemy) => enemy.position.manhattanTo(game.player.position) == 1)
        .toList();
    final nearby = game.visibleEnemies
        .where(
          (enemy) =>
              enemy.position.manhattanTo(game.player.position) <=
              game.player.pulseRadius,
        )
        .toList();
    if (nearby.length >= 2 && game.player.charge >= game.player.pulseCost) {
      game.pulse();
      actions.add('pulse');
      continue;
    }
    if (adjacent.isNotEmpty) {
      final delta = _delta(game.player.position, adjacent.first.position);
      game.move(delta.x, delta.y);
      actions.add('move:${delta.x},${delta.y}');
      continue;
    }

    final objective = _knownObjective(game);
    var path = objective == null ? const <Position>[] : _path(game, objective);
    if (path.length < 2) {
      final frontier = _explorationFrontier(game);
      path = frontier == null ? const <Position>[] : _path(game, frontier);
    }
    if (path.length >= 2) {
      final delta = _delta(game.player.position, path[1]);
      final result = game.move(delta.x, delta.y);
      if (result.accepted) {
        actions.add('move:${delta.x},${delta.y}');
        rejectedInARow = 0;
      } else {
        rejectedInARow++;
      }
    } else {
      game.guard();
      actions.add('guard');
      rejectedInARow++;
    }
    if (rejectedInARow > 8) break;
  }
  return PolicyReport(
    seed: seed,
    status: game.status,
    turns: game.turn,
    shards: game.stats.shards,
    kills: game.stats.kills,
    actions: List<String>.unmodifiable(actions),
  );
}

PolicyReport runGuardOnlyPolicy(int seed, {int turnLimit = 500}) {
  final game = KnellburrowGame.newRun(seed);
  final actions = <String>[];
  while (game.status == RunStatus.playing && game.turn < turnLimit) {
    game.guard();
    actions.add('guard');
  }
  return PolicyReport(
    seed: seed,
    status: game.status,
    turns: game.turn,
    shards: game.stats.shards,
    kills: game.stats.kills,
    actions: List<String>.unmodifiable(actions),
  );
}

PolicyReport runPulseMashPolicy(int seed, {int turnLimit = 500}) {
  final game = KnellburrowGame.newRun(seed);
  final actions = <String>[];
  while (game.status == RunStatus.playing && game.turn < turnLimit) {
    if (game.player.charge >= game.player.pulseCost) {
      game.pulse();
      actions.add('pulse');
    } else {
      game.guard();
      actions.add('guard');
    }
  }
  return PolicyReport(
    seed: seed,
    status: game.status,
    turns: game.turn,
    shards: game.stats.shards,
    kills: game.stats.kills,
    actions: List<String>.unmodifiable(actions),
  );
}

Position? _knownObjective(KnellburrowGame game) {
  final candidate = game.depth == 4
      ? game.floor.exitPosition
      : game.player.hasSeal
      ? game.floor.stairsPosition
      : game.floor.sealPosition;
  return candidate != null && game.floor.isRemembered(candidate)
      ? candidate
      : null;
}

Position? _explorationFrontier(KnellburrowGame game) {
  Position? best;
  var bestDistance = 1 << 30;
  for (final position in game.rememberedCells) {
    if (!game.floor.isWalkable(position)) continue;
    final bordersUnknown = _neighbors(
      position,
      game.floor.width,
      game.floor.height,
    ).any((neighbor) => !game.floor.isRemembered(neighbor));
    if (!bordersUnknown) continue;
    final path = _path(game, position);
    // A current cell beside terrain hidden around a corner can itself be a
    // frontier. Selecting its zero-step path repeatedly made the policy guard
    // forever instead of walking to a different reveal point.
    if (path.length >= 2 && path.length < bestDistance) {
      best = position;
      bestDistance = path.length;
    }
  }
  return best;
}

List<Position> _path(KnellburrowGame game, Position target) {
  final start = game.player.position;
  final queue = Queue<Position>()..add(start);
  final previous = <Position, Position?>{start: null};
  final danger = game.visibleIntentions
      .expand((intent) => intent.cells)
      .toSet();
  while (queue.isNotEmpty) {
    final current = queue.removeFirst();
    if (current == target) break;
    for (final next in _neighbors(
      current,
      game.floor.width,
      game.floor.height,
    )) {
      if (previous.containsKey(next) ||
          !game.floor.isRemembered(next) ||
          !game.floor.isWalkable(next) ||
          danger.contains(next)) {
        continue;
      }
      previous[next] = current;
      queue.add(next);
    }
  }
  if (!previous.containsKey(target)) return const <Position>[];
  final reversed = <Position>[target];
  var cursor = target;
  while (previous[cursor] != null) {
    cursor = previous[cursor]!;
    reversed.add(cursor);
  }
  return reversed.reversed.toList();
}

Position? _safeDodge(KnellburrowGame game) {
  final danger = game.visibleIntentions
      .expand((intent) => intent.cells)
      .toSet();
  final occupied = game.visibleEnemies.map((enemy) => enemy.position).toSet();
  final options =
      _neighbors(game.player.position, game.floor.width, game.floor.height)
          .where(
            (position) =>
                game.floor.isWalkable(position) &&
                !occupied.contains(position) &&
                !danger.contains(position),
          )
          .toList()
        ..sort((a, b) {
          final hazard = game.floor
              .isHazardActive(a)
              .toString()
              .compareTo(game.floor.isHazardActive(b).toString());
          return hazard != 0
              ? hazard
              : a
                    .manhattanTo(game.player.position)
                    .compareTo(b.manhattanTo(game.player.position));
        });
  return options.isEmpty ? null : options.first;
}

List<Position> _neighbors(Position p, int width, int height) =>
    <Position>[
          Position(p.x + 1, p.y),
          Position(p.x - 1, p.y),
          Position(p.x, p.y + 1),
          Position(p.x, p.y - 1),
        ]
        .where(
          (next) =>
              next.x >= 0 && next.x < width && next.y >= 0 && next.y < height,
        )
        .toList();

Position _delta(Position from, Position to) =>
    Position(to.x - from.x, to.y - from.y);
