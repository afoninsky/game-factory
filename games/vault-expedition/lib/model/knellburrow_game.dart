import 'dart:collection';
import 'dart:math' as math;

enum TileType { wall, floor, hazard, seal, stairs, exit }

enum PickupType { salve, charge, shards }

enum EnemyType { shardling, husk, cantor, bellheart }

enum EnemyIntentKind { melee, line, radial }

enum RunStatus { playing, choosingUpgrade, won, lost }

enum DefeatCause { enemy, pressure, hazard }

enum UpgradeType { damage, hp, pulse, guard, healing, pressure }

enum EventKind {
  move,
  attack,
  hit,
  guard,
  pulse,
  heal,
  pickup,
  seal,
  stairs,
  intent,
  stun,
  kill,
  levelUp,
  pressure,
  upgrade,
  win,
  loss,
}

class Position {
  const Position(this.x, this.y);

  final int x;
  final int y;

  int manhattanTo(Position other) => (x - other.x).abs() + (y - other.y).abs();

  Map<String, Object?> toJson() => <String, Object?>{'x': x, 'y': y};

  static Position fromJson(Map<String, Object?> json) =>
      Position(json['x']! as int, json['y']! as int);

  @override
  bool operator ==(Object other) =>
      other is Position && x == other.x && y == other.y;

  @override
  int get hashCode => Object.hash(x, y);

  @override
  String toString() => '($x,$y)';
}

class PlayerState {
  const PlayerState({
    required this.position,
    required this.hp,
    required this.maxHp,
    required this.damage,
    required this.guardBlock,
    required this.charge,
    required this.maxCharge,
    required this.pulseCost,
    required this.pulseDamage,
    required this.pulseRadius,
    required this.salves,
    required this.healAmount,
    required this.xp,
    required this.xpToNext,
    required this.level,
    required this.hasSeal,
    required this.guarding,
  });

  final Position position;
  final int hp;
  final int maxHp;
  final int damage;
  final int guardBlock;
  final int charge;
  final int maxCharge;
  final int pulseCost;
  final int pulseDamage;
  final int pulseRadius;
  final int salves;
  final int healAmount;
  final int xp;
  final int xpToNext;
  final int level;
  final bool hasSeal;
  final bool guarding;
}

class EnemyIntentView {
  const EnemyIntentView({
    required this.enemyId,
    required this.kind,
    required this.cells,
    required this.damage,
  });

  final int enemyId;
  final EnemyIntentKind kind;
  final List<Position> cells;
  final int damage;
}

class EnemyState {
  const EnemyState({
    required this.id,
    required this.type,
    required this.position,
    required this.hp,
    required this.maxHp,
    required this.active,
    required this.stunned,
    required this.intent,
  });

  final int id;
  final EnemyType type;
  final Position position;
  final int hp;
  final int maxHp;
  final bool active;
  final bool stunned;
  final EnemyIntentView? intent;
}

class PickupState {
  const PickupState({
    required this.position,
    required this.type,
    required this.amount,
  });

  final Position position;
  final PickupType type;
  final int amount;
}

class RunStats {
  const RunStats({
    required this.turns,
    required this.floorsCleared,
    required this.kills,
    required this.damageDealt,
    required this.damageTaken,
    required this.pulses,
    required this.guards,
    required this.salvesUsed,
    required this.shards,
    required this.upgrades,
  });

  final int turns;
  final int floorsCleared;
  final int kills;
  final int damageDealt;
  final int damageTaken;
  final int pulses;
  final int guards;
  final int salvesUsed;
  final int shards;
  final int upgrades;
}

class GameEvent {
  const GameEvent({
    required this.kind,
    required this.message,
    required this.turn,
    this.position,
    this.sourceId,
    this.amount,
  });

  final EventKind kind;
  final String message;
  final int turn;
  final Position? position;
  final int? sourceId;
  final int? amount;

  Map<String, Object?> toJson() => <String, Object?>{
    'kind': kind.name,
    'message': message,
    'turn': turn,
    'position': position?.toJson(),
    'sourceId': sourceId,
    'amount': amount,
  };

  static GameEvent fromJson(Map<String, Object?> json) => GameEvent(
    kind: _enumByName(EventKind.values, json['kind']! as String),
    message: json['message']! as String,
    turn: json['turn']! as int,
    position: json['position'] == null
        ? null
        : Position.fromJson(_map(json['position'])),
    sourceId: json['sourceId'] as int?,
    amount: json['amount'] as int?,
  );
}

class ActionResult {
  const ActionResult({
    required this.accepted,
    required this.turnSpent,
    required this.events,
    this.reason,
  });

  final bool accepted;
  final bool turnSpent;
  final List<GameEvent> events;
  final String? reason;
}

class UpgradeOffer {
  const UpgradeOffer({
    required this.type,
    required this.title,
    required this.description,
  });

  final UpgradeType type;
  final String title;
  final String description;
}

class FloorState {
  FloorState._({
    required this.width,
    required this.height,
    required List<List<TileType>> tiles,
    required List<EnemyState> enemies,
    required List<PickupState> pickups,
    required this.sealPosition,
    required this.stairsPosition,
    required this.exitPosition,
    required Set<Position> visible,
    required Set<Position> remembered,
  }) : tiles = List<List<TileType>>.unmodifiable(
         tiles.map((row) => List<TileType>.unmodifiable(row)),
       ),
       enemies = List<EnemyState>.unmodifiable(enemies),
       pickups = List<PickupState>.unmodifiable(pickups),
       _visible = Set<Position>.unmodifiable(visible),
       _remembered = Set<Position>.unmodifiable(remembered);

  final int width;
  final int height;
  final List<List<TileType>> tiles;
  final List<EnemyState> enemies;
  final List<PickupState> pickups;
  final Position? sealPosition;
  final Position? stairsPosition;
  final Position? exitPosition;
  final Set<Position> _visible;
  final Set<Position> _remembered;

  TileType tileAt(Position position) => tiles[position.y][position.x];
  bool isWalkable(Position position) =>
      position.x >= 0 &&
      position.x < width &&
      position.y >= 0 &&
      position.y < height &&
      tileAt(position) != TileType.wall;
  bool isVisible(Position position) => _visible.contains(position);
  bool isRemembered(Position position) => _remembered.contains(position);
  bool isHazardActive(Position position) =>
      isWalkable(position) && tileAt(position) == TileType.hazard;
}

class KnellburrowGame {
  KnellburrowGame._();

  static const int mapWidth = 11;
  static const int mapHeight = 13;

  factory KnellburrowGame.newRun(int seed) {
    final game = KnellburrowGame._()
      ..seed = seed
      .._rng = _Rng(seed)
      ..depth = 1
      ..turn = 0
      ..pressure = 0
      ..status = RunStatus.playing
      .._playerHp = 18
      .._playerMaxHp = 18
      .._playerDamage = 3
      .._guardBlock = 3
      .._charge = 5
      .._maxCharge = 5
      .._pulseCost = 2
      .._pulseDamage = 3
      .._pulseRadius = 2
      .._salves = 3
      .._healAmount = 8
      .._xp = 0
      .._level = 1
      .._stats = _MutableStats()
      .._eventLog = <GameEvent>[]
      .._pressureThresholdBonus = 0
      .._pressureTurns = 0
      .._nextEnemyId = 1
      .._guarding = false
      .._upgradeOffers = <UpgradeType>[];
    game._generateFloor();
    game._addEvents(<GameEvent>[
      game._event(
        EventKind.move,
        'The first bell stirs below.',
        position: game._playerPosition,
      ),
    ]);
    return game;
  }

  late int seed;
  late int depth;
  late int turn;
  late int pressure;
  late RunStatus status;
  DefeatCause? defeatCause;
  late _Rng _rng;
  late List<List<TileType>> _tiles;
  late Position _playerPosition;
  late int _playerHp;
  late int _playerMaxHp;
  late int _playerDamage;
  late int _guardBlock;
  late int _charge;
  late int _maxCharge;
  late int _pulseCost;
  late int _pulseDamage;
  late int _pulseRadius;
  late int _salves;
  late int _healAmount;
  late int _xp;
  late int _level;
  late bool _guarding;
  late bool _hasSeal;
  late int _pressureThresholdBonus;
  late int _pressureTurns;
  late int _nextEnemyId;
  late List<_Enemy> _enemies;
  late List<_Pickup> _pickups;
  Position? _sealPosition;
  Position? _stairsPosition;
  Position? _exitPosition;
  late Set<Position> _visible;
  late Set<Position> _remembered;
  late List<UpgradeType> _upgradeOffers;
  late List<GameEvent> _eventLog;
  late _MutableStats _stats;

  int get pressureThreshold => 120 + (20 * depth) + _pressureThresholdBonus;

  PlayerState get player => PlayerState(
    position: _playerPosition,
    hp: _playerHp,
    maxHp: _playerMaxHp,
    damage: _playerDamage,
    guardBlock: _guardBlock,
    charge: _charge,
    maxCharge: _maxCharge,
    pulseCost: _pulseCost,
    pulseDamage: _pulseDamage,
    pulseRadius: _pulseRadius,
    salves: _salves,
    healAmount: _healAmount,
    xp: _xp,
    xpToNext: _xpToNext,
    level: _level,
    hasSeal: _hasSeal,
    guarding: _guarding,
  );

  int get _xpToNext => 3 + ((_level - 1) * 2);

  FloorState get floor => FloorState._(
    width: mapWidth,
    height: mapHeight,
    tiles: _tiles,
    enemies: _enemies.map(_enemyView).toList(),
    pickups: _pickups
        .map(
          (p) =>
              PickupState(position: p.position, type: p.type, amount: p.amount),
        )
        .toList(),
    sealPosition: _sealPosition,
    stairsPosition: _stairsPosition,
    exitPosition: _exitPosition,
    visible: _visible,
    remembered: _remembered,
  );

  Iterable<Position> get visibleCells => Set<Position>.unmodifiable(_visible);
  Iterable<Position> get rememberedCells =>
      Set<Position>.unmodifiable(_remembered);
  Iterable<EnemyState> get visibleEnemies => _enemies
      .where((enemy) => _visible.contains(enemy.position))
      .map(_enemyView);
  Iterable<EnemyIntentView> get visibleIntentions =>
      visibleEnemies.map((enemy) => enemy.intent).whereType<EnemyIntentView>();
  List<UpgradeOffer> get upgradeOffers =>
      List<UpgradeOffer>.unmodifiable(_upgradeOffers.map(_offerFor));
  List<GameEvent> get eventLog => List<GameEvent>.unmodifiable(_eventLog);
  RunStats get stats => _stats.view;

  ActionResult move(int dx, int dy) {
    if (!_canAct) return _invalid('The run is not accepting play actions.');
    if (dx.abs() + dy.abs() != 1) {
      return _invalid('Movement must be one orthogonal step.');
    }
    final target = Position(_playerPosition.x + dx, _playerPosition.y + dy);
    if (!_inBounds(target) || _tileAt(target) == TileType.wall) {
      return _invalid('Stone blocks the way.');
    }
    final events = <GameEvent>[];
    final enemy = _enemyAt(target);
    if (enemy != null) {
      _damageEnemy(enemy, _playerDamage, events, pulse: false);
    } else {
      _playerPosition = target;
      events.add(_event(EventKind.move, 'You step deeper.', position: target));
      _collectPickup(events);
      if (_tileAt(target) == TileType.hazard) {
        _damagePlayer(
          1,
          DefeatCause.hazard,
          events,
          'The burial thorns cut for 1.',
        );
      }
    }
    return _finishTurn(events, pressureGain: 1);
  }

  ActionResult guard() {
    if (!_canAct) return _invalid('The run is not accepting play actions.');
    _guarding = true;
    _stats.guards++;
    return _finishTurn(<GameEvent>[
      _event(EventKind.guard, 'You brace to block $_guardBlock damage.'),
    ], pressureGain: 1);
  }

  ActionResult pulse() {
    if (!_canAct) return _invalid('The run is not accepting play actions.');
    if (_charge < _pulseCost) return _invalid('The lantern lacks charge.');
    _charge -= _pulseCost;
    _stats.pulses++;
    final events = <GameEvent>[
      _event(
        EventKind.pulse,
        'The lantern tolls in a bright circle.',
        position: _playerPosition,
      ),
    ];
    for (final enemy in List<_Enemy>.of(_enemies)) {
      enemy.wakeTurns = math.max(enemy.wakeTurns, 2);
      if (enemy.position.manhattanTo(_playerPosition) <= _pulseRadius &&
          _hasLineOfSight(_playerPosition, enemy.position)) {
        if (enemy.intent != null) {
          events.add(
            _event(
              EventKind.stun,
              '${_enemyName(enemy.type)} loses its attack.',
              sourceId: enemy.id,
            ),
          );
        }
        enemy.intent = null;
        enemy.recoveryTurns = 0;
        enemy.stunnedTurns = 1;
        _damageEnemy(enemy, _pulseDamage, events, pulse: true);
      }
    }
    return _finishTurn(events, pressureGain: 7);
  }

  ActionResult heal() {
    if (!_canAct) return _invalid('The run is not accepting play actions.');
    if (_salves <= 0) return _invalid('No salves remain.');
    if (_playerHp >= _playerMaxHp) {
      return _invalid('You are already at full health.');
    }
    _salves--;
    _stats.salvesUsed++;
    final restored = math.min(_healAmount, _playerMaxHp - _playerHp);
    _playerHp += restored;
    return _finishTurn(<GameEvent>[
      _event(
        EventKind.heal,
        'A grave-salve restores $restored health.',
        amount: restored,
      ),
    ], pressureGain: 1);
  }

  ActionResult interact() {
    if (!_canAct) return _invalid('The run is not accepting play actions.');
    final tile = _tileAt(_playerPosition);
    if (depth < 4 && tile == TileType.seal && !_hasSeal) {
      _hasSeal = true;
      _tiles[_playerPosition.y][_playerPosition.x] = TileType.floor;
      final events = <GameEvent>[
        _event(
          EventKind.seal,
          'You recover the floor seal.',
          position: _playerPosition,
        ),
      ];
      return _finishTurn(events, pressureGain: 1);
    }
    if (depth < 4 && tile == TileType.stairs) {
      if (!_hasSeal) return _invalid('The stairs reject you without the seal.');
      return _reachStairs();
    }
    if (depth == 4 && tile == TileType.exit) {
      if (_enemies.any((enemy) => enemy.type == EnemyType.bellheart)) {
        return _invalid('Bellheart still guards the final seal.');
      }
      status = RunStatus.won;
      _stats.floorsCleared = 4;
      turn++;
      _stats.turns++;
      final events = <GameEvent>[
        _event(
          EventKind.seal,
          'You lift the final seal from Bellheart’s dais.',
          position: _playerPosition,
        ),
        _event(
          EventKind.win,
          'Knellburrow falls silent. You escape with every seal.',
        ),
      ];
      _addEvents(events);
      return ActionResult(
        accepted: true,
        turnSpent: true,
        events: List.unmodifiable(events),
      );
    }
    return _invalid('There is nothing to use here.');
  }

  ActionResult descend() => interact();

  ActionResult chooseUpgrade(UpgradeType upgrade) {
    if (status != RunStatus.choosingUpgrade) {
      return _invalid('No upgrade choice is open.');
    }
    if (!_upgradeOffers.contains(upgrade)) {
      return _invalid('That upgrade was not offered.');
    }
    _applyUpgrade(upgrade);
    _stats.upgrades++;
    depth++;
    _charge = math.min(_maxCharge, _charge + 2);
    _playerHp = math.min(_playerMaxHp, _playerHp + 3);
    pressure = 0;
    _pressureTurns = 0;
    status = RunStatus.playing;
    _upgradeOffers = <UpgradeType>[];
    _generateFloor();
    final offer = _offerFor(upgrade);
    final events = <GameEvent>[
      _event(EventKind.upgrade, '${offer.title}: ${offer.description}'),
      _event(
        EventKind.stairs,
        'You enter depth $depth with 2 charge and a little health restored.',
      ),
    ];
    _addEvents(events);
    return ActionResult(
      accepted: true,
      turnSpent: false,
      events: List.unmodifiable(events),
    );
  }

  bool get _canAct => status == RunStatus.playing;

  ActionResult _reachStairs() {
    turn++;
    _stats.turns++;
    _stats.floorsCleared++;
    _upgradeOffers = _drawUpgradeOffers();
    status = RunStatus.choosingUpgrade;
    final events = <GameEvent>[
      _event(
        EventKind.stairs,
        'The recovered seal opens the stair. Choose a boon.',
      ),
    ];
    _addEvents(events);
    return ActionResult(
      accepted: true,
      turnSpent: true,
      events: List.unmodifiable(events),
    );
  }

  ActionResult _finishTurn(
    List<GameEvent> events, {
    required int pressureGain,
  }) {
    turn++;
    _stats.turns++;
    pressure += pressureGain;
    if (status == RunStatus.playing) _runEnemyPhase(events);
    _guarding = false;
    if (status == RunStatus.playing && pressure >= pressureThreshold) {
      _pressureTurns++;
      if (_pressureTurns % 3 == 0) {
        _damagePlayer(
          1,
          DefeatCause.pressure,
          events,
          'The knell pressure crushes 1 health.',
        );
        events.add(
          _event(EventKind.pressure, 'The depth punishes delay.', amount: 1),
        );
      }
    }
    _updateVisibility();
    _stampEvents(events, turn);
    _addEvents(events);
    return ActionResult(
      accepted: true,
      turnSpent: true,
      events: List.unmodifiable(events),
    );
  }

  void _runEnemyPhase(List<GameEvent> events) {
    var incomingDamage = 0;
    for (final enemy in List<_Enemy>.of(_enemies)) {
      if (enemy.stunnedTurns > 0) {
        enemy.stunnedTurns--;
        events.add(
          _event(
            EventKind.stun,
            '${_enemyName(enemy.type)} reels in the lantern-light.',
            sourceId: enemy.id,
          ),
        );
        continue;
      }

      final seesPlayer =
          enemy.position.manhattanTo(_playerPosition) <= 5 &&
          _hasLineOfSight(enemy.position, _playerPosition);
      if (seesPlayer) enemy.activated = true;
      final active = enemy.activated || enemy.wakeTurns > 0;
      if (enemy.wakeTurns > 0) enemy.wakeTurns--;
      if (!active) continue;

      if (enemy.intent != null) {
        final intent = enemy.intent!;
        final hit = intent.cells.contains(_playerPosition);
        events.add(
          _event(
            EventKind.attack,
            hit
                ? '${_enemyName(enemy.type)} strikes the locked ground.'
                : '${_enemyName(enemy.type)} strikes where you stood.',
            sourceId: enemy.id,
            position: hit ? _playerPosition : null,
            amount: hit ? intent.damage : 0,
          ),
        );
        if (hit) incomingDamage += intent.damage;
        enemy.intent = null;
        enemy.recoveryTurns = 1;
        enemy.attacks++;
        continue;
      }

      if (enemy.recoveryTurns > 0) {
        enemy.recoveryTurns--;
        continue;
      }

      final intent = _buildIntent(enemy);
      if (intent != null) {
        enemy.intent = intent;
        events.add(
          _event(
            EventKind.intent,
            '${_enemyName(enemy.type)} marks ${intent.kind.name} danger for its next turn.',
            sourceId: enemy.id,
            position: enemy.position,
            amount: intent.damage,
          ),
        );
      } else {
        final step = _nextEnemyStep(enemy);
        if (step != null) enemy.position = step;
      }
    }
    if (incomingDamage > 0 && status == RunStatus.playing) {
      final blocked = _guarding ? math.min(_guardBlock, incomingDamage) : 0;
      final dealt = incomingDamage - blocked;
      if (blocked > 0) {
        events.add(
          _event(
            EventKind.guard,
            'Your guard blocks $blocked damage.',
            amount: blocked,
          ),
        );
      }
      if (dealt > 0) {
        _damagePlayer(
          dealt,
          DefeatCause.enemy,
          events,
          'The enemy turn deals $dealt damage.',
        );
      }
    }
  }

  _EnemyIntent? _buildIntent(_Enemy enemy) {
    final damage = _enemyDamage(enemy.type);
    if (enemy.type == EnemyType.cantor) {
      final cells = _lineTowardPlayer(enemy.position, 4);
      return cells.contains(_playerPosition)
          ? _EnemyIntent(EnemyIntentKind.line, cells, damage)
          : null;
    }
    if (enemy.type == EnemyType.bellheart) {
      if (enemy.attacks.isEven) {
        final cells = <Position>[];
        for (var dy = -1; dy <= 1; dy++) {
          for (var dx = -1; dx <= 1; dx++) {
            if (dx == 0 && dy == 0) continue;
            final p = Position(enemy.position.x + dx, enemy.position.y + dy);
            if (_inBounds(p) && _tileAt(p) != TileType.wall) cells.add(p);
          }
        }
        return cells.contains(_playerPosition)
            ? _EnemyIntent(EnemyIntentKind.radial, cells, damage)
            : null;
      }
      final cells = _crossLines(enemy.position, 3);
      return cells.contains(_playerPosition)
          ? _EnemyIntent(EnemyIntentKind.line, cells, damage)
          : null;
    }
    if (enemy.position.manhattanTo(_playerPosition) == 1) {
      return _EnemyIntent(EnemyIntentKind.melee, <Position>[
        _playerPosition,
      ], damage);
    }
    return null;
  }

  List<Position> _lineTowardPlayer(Position from, int range) {
    if (from.x != _playerPosition.x && from.y != _playerPosition.y) {
      return <Position>[];
    }
    final dx = (_playerPosition.x - from.x).sign;
    final dy = (_playerPosition.y - from.y).sign;
    final result = <Position>[];
    var p = from;
    for (var i = 0; i < range; i++) {
      p = Position(p.x + dx, p.y + dy);
      if (!_inBounds(p) || _tileAt(p) == TileType.wall) break;
      result.add(p);
    }
    return result;
  }

  List<Position> _crossLines(Position from, int range) {
    final result = <Position>[];
    for (final direction in const <Position>[
      Position(1, 0),
      Position(-1, 0),
      Position(0, 1),
      Position(0, -1),
    ]) {
      var p = from;
      for (var i = 0; i < range; i++) {
        p = Position(p.x + direction.x, p.y + direction.y);
        if (!_inBounds(p) || _tileAt(p) == TileType.wall) break;
        result.add(p);
      }
    }
    return result;
  }

  Position? _nextEnemyStep(_Enemy enemy) {
    final occupied = _enemies
        .where((other) => other.id != enemy.id)
        .map((other) => other.position)
        .toSet();
    final queue = Queue<Position>()..add(enemy.position);
    final previous = <Position, Position?>{enemy.position: null};
    Position? found;
    while (queue.isNotEmpty) {
      final current = queue.removeFirst();
      if (current.manhattanTo(_playerPosition) == 1) {
        found = current;
        break;
      }
      for (final next in _neighbors(current)) {
        if (previous.containsKey(next) ||
            !_isWalkable(next) ||
            occupied.contains(next)) {
          continue;
        }
        previous[next] = current;
        queue.add(next);
      }
    }
    if (found == null || found == enemy.position) return null;
    var step = found;
    while (previous[step] != enemy.position) {
      final parent = previous[step];
      if (parent == null) return null;
      step = parent;
    }
    return step == _playerPosition ? null : step;
  }

  void _damageEnemy(
    _Enemy enemy,
    int amount,
    List<GameEvent> events, {
    required bool pulse,
  }) {
    final dealt = math.min(amount, enemy.hp);
    enemy.hp -= dealt;
    _stats.damageDealt += dealt;
    events.add(
      _event(
        EventKind.hit,
        '${pulse ? 'The pulse' : 'Your blade'} deals $dealt to ${_enemyName(enemy.type)}.',
        sourceId: enemy.id,
        position: enemy.position,
        amount: dealt,
      ),
    );
    if (enemy.hp > 0) return;
    _enemies.remove(enemy);
    _stats.kills++;
    _charge = math.min(_maxCharge, _charge + 1);
    _xp++;
    events.add(
      _event(
        EventKind.kill,
        '${_enemyName(enemy.type)} breaks; the lantern recovers 1 charge.',
        sourceId: enemy.id,
        position: enemy.position,
        amount: 1,
      ),
    );
    while (_xp >= _xpToNext) {
      _xp -= _xpToNext;
      _level++;
      _playerMaxHp++;
      _playerHp = math.min(_playerMaxHp, _playerHp + 1);
      if (_level.isEven) _playerDamage++;
      events.add(
        _event(
          EventKind.levelUp,
          'Level $_level: health rises${_level.isEven ? ' and damage sharpens' : ''}.',
        ),
      );
    }
  }

  void _damagePlayer(
    int amount,
    DefeatCause cause,
    List<GameEvent> events,
    String message,
  ) {
    if (amount <= 0 || status != RunStatus.playing) return;
    _playerHp -= amount;
    _stats.damageTaken += amount;
    events.add(
      _event(EventKind.hit, message, position: _playerPosition, amount: amount),
    );
    if (_playerHp <= 0) {
      _playerHp = 0;
      status = RunStatus.lost;
      defeatCause = cause;
      events.add(_event(EventKind.loss, 'The expedition ends: ${cause.name}.'));
    }
  }

  void _collectPickup(List<GameEvent> events) {
    final index = _pickups.indexWhere(
      (pickup) => pickup.position == _playerPosition,
    );
    if (index < 0) return;
    final pickup = _pickups.removeAt(index);
    switch (pickup.type) {
      case PickupType.salve:
        _salves += pickup.amount;
      case PickupType.charge:
        _charge = math.min(_maxCharge, _charge + pickup.amount);
      case PickupType.shards:
        _stats.shards += pickup.amount;
    }
    events.add(
      _event(
        EventKind.pickup,
        'You gather ${pickup.amount} ${pickup.type.name}.',
        position: pickup.position,
        amount: pickup.amount,
      ),
    );
  }

  void _generateFloor() {
    _hasSeal = false;
    _guarding = false;
    _tiles = List<List<TileType>>.generate(
      mapHeight,
      (_) => List<TileType>.filled(mapWidth, TileType.wall),
    );
    final start = const Position(1, 1);
    _carveMaze(start);
    _carveRooms();
    _playerPosition = start;

    final fromStart = _distancesFrom(start);
    final objective = _farthest(fromStart, excluding: <Position>{start});
    final fromObjective = _distancesFrom(objective);
    final destination = _farthest(
      fromObjective,
      excluding: <Position>{start, objective},
    );

    if (depth < 4) {
      _sealPosition = objective;
      _stairsPosition = destination;
      _exitPosition = null;
      _tiles[objective.y][objective.x] = TileType.seal;
      _tiles[destination.y][destination.x] = TileType.stairs;
    } else {
      // Keep the finale at the far end of the entrance route. The return point
      // used for earlier stairs can be close to the entrance.
      _sealPosition = objective;
      _stairsPosition = null;
      _exitPosition = objective;
      _tiles[objective.y][objective.x] = TileType.exit;
    }

    final reserved = <Position>{start, objective, destination};
    final candidates = fromStart.keys
        .where((p) => !reserved.contains(p) && p.manhattanTo(start) >= 3)
        .toList();
    _rng.shuffle(candidates);

    final hazardCount = math.min(2 + depth, candidates.length);
    for (var i = 0; i < hazardCount; i++) {
      final p = candidates.removeLast();
      _tiles[p.y][p.x] = TileType.hazard;
    }

    _pickups = <_Pickup>[];
    final pickupTypes = <PickupType>[
      PickupType.shards,
      PickupType.salve,
      PickupType.charge,
    ];
    for (final type in pickupTypes) {
      if (candidates.isEmpty) break;
      final p = candidates.removeLast();
      final amount = type == PickupType.shards ? 2 + _rng.nextInt(4) : 1;
      _pickups.add(_Pickup(p, type, amount));
    }

    _enemies = <_Enemy>[];
    if (depth == 4) {
      _enemies.add(_createEnemy(EnemyType.bellheart, objective));
      candidates.remove(objective);
    }
    final composition = switch (depth) {
      1 => <EnemyType>[
        EnemyType.shardling,
        EnemyType.shardling,
        EnemyType.husk,
      ],
      2 => <EnemyType>[
        EnemyType.shardling,
        EnemyType.shardling,
        EnemyType.husk,
        EnemyType.husk,
        EnemyType.cantor,
      ],
      3 => <EnemyType>[
        EnemyType.shardling,
        EnemyType.husk,
        EnemyType.husk,
        EnemyType.cantor,
        EnemyType.cantor,
        EnemyType.shardling,
      ],
      _ => <EnemyType>[
        EnemyType.shardling,
        EnemyType.husk,
        EnemyType.husk,
        EnemyType.cantor,
        EnemyType.cantor,
      ],
    };
    for (final type in composition) {
      if (candidates.isEmpty) break;
      final p = candidates.removeLast();
      _enemies.add(_createEnemy(type, p));
    }

    _visible = <Position>{};
    _remembered = <Position>{};
    _updateVisibility();
  }

  void _carveMaze(Position start) {
    final stack = <Position>[start];
    _tiles[start.y][start.x] = TileType.floor;
    while (stack.isNotEmpty) {
      final current = stack.last;
      final directions = <Position>[
        const Position(2, 0),
        const Position(-2, 0),
        const Position(0, 2),
        const Position(0, -2),
      ];
      _rng.shuffle(directions);
      Position? next;
      for (final d in directions) {
        final candidate = Position(current.x + d.x, current.y + d.y);
        if (candidate.x <= 0 ||
            candidate.x >= mapWidth - 1 ||
            candidate.y <= 0 ||
            candidate.y >= mapHeight - 1) {
          continue;
        }
        if (_tiles[candidate.y][candidate.x] == TileType.wall) {
          next = candidate;
          break;
        }
      }
      if (next == null) {
        stack.removeLast();
        continue;
      }
      _tiles[(current.y + next.y) ~/ 2][(current.x + next.x) ~/ 2] =
          TileType.floor;
      _tiles[next.y][next.x] = TileType.floor;
      stack.add(next);
    }
  }

  void _carveRooms() {
    for (var room = 0; room < 3; room++) {
      final left = 1 + _rng.nextInt(mapWidth - 4);
      final top = 1 + _rng.nextInt(mapHeight - 4);
      for (var y = top; y < top + 3; y++) {
        for (var x = left; x < left + 3; x++) {
          _tiles[y][x] = TileType.floor;
        }
      }
    }
  }

  Map<Position, int> _distancesFrom(Position start) {
    final distances = <Position, int>{start: 0};
    final queue = Queue<Position>()..add(start);
    while (queue.isNotEmpty) {
      final current = queue.removeFirst();
      for (final next in _neighbors(current)) {
        if (!_isWalkable(next) || distances.containsKey(next)) continue;
        distances[next] = distances[current]! + 1;
        queue.add(next);
      }
    }
    return distances;
  }

  Position _farthest(
    Map<Position, int> distances, {
    required Set<Position> excluding,
  }) {
    final candidates =
        distances.entries
            .where((entry) => !excluding.contains(entry.key))
            .toList()
          ..sort((a, b) {
            final distance = b.value.compareTo(a.value);
            if (distance != 0) return distance;
            final y = a.key.y.compareTo(b.key.y);
            return y != 0 ? y : a.key.x.compareTo(b.key.x);
          });
    return candidates.first.key;
  }

  void _updateVisibility() {
    _visible = <Position>{};
    for (var y = 0; y < mapHeight; y++) {
      for (var x = 0; x < mapWidth; x++) {
        final p = Position(x, y);
        if ((x - _playerPosition.x).abs() <= 4 &&
            (y - _playerPosition.y).abs() <= 4 &&
            _hasLineOfSight(_playerPosition, p)) {
          _visible.add(p);
        }
      }
    }
    _remembered.addAll(_visible);
  }

  bool _hasLineOfSight(Position from, Position to) {
    var x = from.x;
    var y = from.y;
    final dx = (to.x - from.x).abs();
    final dy = (to.y - from.y).abs();
    final sx = from.x < to.x ? 1 : -1;
    final sy = from.y < to.y ? 1 : -1;
    var error = dx - dy;
    while (x != to.x || y != to.y) {
      final twice = 2 * error;
      if (twice > -dy) {
        error -= dy;
        x += sx;
      }
      if (twice < dx) {
        error += dx;
        y += sy;
      }
      if (x == to.x && y == to.y) return true;
      if (_tiles[y][x] == TileType.wall) return false;
    }
    return true;
  }

  List<Position> _neighbors(Position p) => <Position>[
    Position(p.x + 1, p.y),
    Position(p.x - 1, p.y),
    Position(p.x, p.y + 1),
    Position(p.x, p.y - 1),
  ].where(_inBounds).toList();

  bool _inBounds(Position p) =>
      p.x >= 0 && p.x < mapWidth && p.y >= 0 && p.y < mapHeight;
  TileType _tileAt(Position p) => _tiles[p.y][p.x];
  bool _isWalkable(Position p) => _inBounds(p) && _tileAt(p) != TileType.wall;
  _Enemy? _enemyAt(Position p) {
    for (final enemy in _enemies) {
      if (enemy.position == p) return enemy;
    }
    return null;
  }

  _Enemy _createEnemy(EnemyType type, Position position) {
    final maxHp = switch (type) {
      EnemyType.shardling => 4,
      EnemyType.husk => 8,
      EnemyType.cantor => 5,
      EnemyType.bellheart => 18,
    };
    return _Enemy(
      id: _nextEnemyId++,
      type: type,
      position: position,
      hp: maxHp,
      maxHp: maxHp,
    );
  }

  int _enemyDamage(EnemyType type) => switch (type) {
    EnemyType.shardling => 2,
    EnemyType.husk => 4,
    EnemyType.cantor => 3,
    EnemyType.bellheart => 5,
  };

  String _enemyName(EnemyType type) => switch (type) {
    EnemyType.shardling => 'Shardling',
    EnemyType.husk => 'Husk',
    EnemyType.cantor => 'Cantor',
    EnemyType.bellheart => 'Bellheart',
  };

  EnemyState _enemyView(_Enemy enemy) {
    final active = enemy.activated || enemy.wakeTurns > 0;
    return EnemyState(
      id: enemy.id,
      type: enemy.type,
      position: enemy.position,
      hp: enemy.hp,
      maxHp: enemy.maxHp,
      active: active,
      stunned: enemy.stunnedTurns > 0,
      intent: enemy.intent == null
          ? null
          : EnemyIntentView(
              enemyId: enemy.id,
              kind: enemy.intent!.kind,
              cells: List<Position>.unmodifiable(enemy.intent!.cells),
              damage: enemy.intent!.damage,
            ),
    );
  }

  List<UpgradeType> _drawUpgradeOffers() {
    final all = List<UpgradeType>.of(UpgradeType.values);
    _rng.shuffle(all);
    return all.take(3).toList();
  }

  UpgradeOffer _offerFor(UpgradeType type) => switch (type) {
    UpgradeType.damage => const UpgradeOffer(
      type: UpgradeType.damage,
      title: 'Grave Edge',
      description: '+1 melee damage.',
    ),
    UpgradeType.hp => const UpgradeOffer(
      type: UpgradeType.hp,
      title: 'Deep Breath',
      description: '+4 maximum and current health.',
    ),
    UpgradeType.pulse => const UpgradeOffer(
      type: UpgradeType.pulse,
      title: 'Clear Tone',
      description: '+1 pulse damage.',
    ),
    UpgradeType.guard => const UpgradeOffer(
      type: UpgradeType.guard,
      title: 'Iron Refrain',
      description: '+2 guard block.',
    ),
    UpgradeType.healing => const UpgradeOffer(
      type: UpgradeType.healing,
      title: 'Rich Salve',
      description: '+4 healing and gain 1 salve.',
    ),
    UpgradeType.pressure => const UpgradeOffer(
      type: UpgradeType.pressure,
      title: 'Stillness Room',
      description: '+24 pressure threshold on every remaining floor.',
    ),
  };

  void _applyUpgrade(UpgradeType type) {
    switch (type) {
      case UpgradeType.damage:
        _playerDamage++;
      case UpgradeType.hp:
        _playerMaxHp += 4;
        _playerHp += 4;
      case UpgradeType.pulse:
        _pulseDamage++;
      case UpgradeType.guard:
        _guardBlock += 2;
      case UpgradeType.healing:
        _healAmount += 4;
        _salves++;
      case UpgradeType.pressure:
        _pressureThresholdBonus += 24;
    }
  }

  GameEvent _event(
    EventKind kind,
    String message, {
    Position? position,
    int? sourceId,
    int? amount,
  }) => GameEvent(
    kind: kind,
    message: message,
    turn: turn,
    position: position,
    sourceId: sourceId,
    amount: amount,
  );

  void _addEvents(List<GameEvent> events) => _eventLog.addAll(events);

  void _stampEvents(List<GameEvent> events, int actionTurn) {
    for (var i = 0; i < events.length; i++) {
      final event = events[i];
      if (event.turn == actionTurn) continue;
      events[i] = GameEvent(
        kind: event.kind,
        message: event.message,
        turn: actionTurn,
        position: event.position,
        sourceId: event.sourceId,
        amount: event.amount,
      );
    }
  }

  ActionResult _invalid(String reason) => ActionResult(
    accepted: false,
    turnSpent: false,
    events: const <GameEvent>[],
    reason: reason,
  );

  Map<String, Object?> toJson() => <String, Object?>{
    'version': 1,
    'seed': seed,
    'rngState': _rng.state,
    'depth': depth,
    'turn': turn,
    'pressure': pressure,
    'pressureTurns': _pressureTurns,
    'pressureThresholdBonus': _pressureThresholdBonus,
    'status': status.name,
    'defeatCause': defeatCause?.name,
    'nextEnemyId': _nextEnemyId,
    'player': <String, Object?>{
      'position': _playerPosition.toJson(),
      'hp': _playerHp,
      'maxHp': _playerMaxHp,
      'damage': _playerDamage,
      'guardBlock': _guardBlock,
      'charge': _charge,
      'maxCharge': _maxCharge,
      'pulseCost': _pulseCost,
      'pulseDamage': _pulseDamage,
      'pulseRadius': _pulseRadius,
      'salves': _salves,
      'healAmount': _healAmount,
      'xp': _xp,
      'level': _level,
      'guarding': _guarding,
      'hasSeal': _hasSeal,
    },
    'floor': <String, Object?>{
      'tiles': _tiles
          .map((row) => row.map((tile) => tile.name).toList())
          .toList(),
      'enemies': _enemies.map((enemy) => enemy.toJson()).toList(),
      'pickups': _pickups.map((pickup) => pickup.toJson()).toList(),
      'sealPosition': _sealPosition?.toJson(),
      'stairsPosition': _stairsPosition?.toJson(),
      'exitPosition': _exitPosition?.toJson(),
      'visible': _positionList(_visible),
      'remembered': _positionList(_remembered),
    },
    'upgradeOffers': _upgradeOffers.map((type) => type.name).toList(),
    'events': _eventLog.map((event) => event.toJson()).toList(),
    'stats': _stats.toJson(),
  };

  static KnellburrowGame fromJson(Map<String, Object?> json) {
    try {
      if (json['version'] != 1) {
        throw const FormatException('Unsupported Knellburrow save version.');
      }
      final player = _map(json['player']);
      final floor = _map(json['floor']);
      final game = KnellburrowGame._()
        ..seed = json['seed']! as int
        .._rng = _Rng.fromState(json['rngState']! as int)
        ..depth = json['depth']! as int
        ..turn = json['turn']! as int
        ..pressure = json['pressure']! as int
        .._pressureTurns = json['pressureTurns']! as int
        .._pressureThresholdBonus = json['pressureThresholdBonus']! as int
        ..status = _enumByName(RunStatus.values, json['status']! as String)
        ..defeatCause = json['defeatCause'] == null
            ? null
            : _enumByName(DefeatCause.values, json['defeatCause']! as String)
        .._nextEnemyId = json['nextEnemyId']! as int
        .._playerPosition = Position.fromJson(_map(player['position']))
        .._playerHp = player['hp']! as int
        .._playerMaxHp = player['maxHp']! as int
        .._playerDamage = player['damage']! as int
        .._guardBlock = player['guardBlock']! as int
        .._charge = player['charge']! as int
        .._maxCharge = player['maxCharge']! as int
        .._pulseCost = player['pulseCost']! as int
        .._pulseDamage = player['pulseDamage']! as int
        .._pulseRadius = player['pulseRadius']! as int
        .._salves = player['salves']! as int
        .._healAmount = player['healAmount']! as int
        .._xp = player['xp']! as int
        .._level = player['level']! as int
        .._guarding = player['guarding']! as bool
        .._hasSeal = player['hasSeal']! as bool
        .._tiles = _list(floor['tiles'])
            .map(
              (row) => _list(row)
                  .map((name) => _enumByName(TileType.values, name! as String))
                  .toList(),
            )
            .toList()
        .._enemies = _list(floor['enemies'])
            .map((value) => _Enemy.fromJson(_map(value)))
            .toList()
        .._pickups = _list(floor['pickups'])
            .map((value) => _Pickup.fromJson(_map(value)))
            .toList()
        .._sealPosition = floor['sealPosition'] == null
            ? null
            : Position.fromJson(_map(floor['sealPosition']))
        .._stairsPosition = floor['stairsPosition'] == null
            ? null
            : Position.fromJson(_map(floor['stairsPosition']))
        .._exitPosition = floor['exitPosition'] == null
            ? null
            : Position.fromJson(_map(floor['exitPosition']))
        .._visible = _positionSet(floor['visible'])
        .._remembered = _positionSet(floor['remembered'])
        .._upgradeOffers = _list(json['upgradeOffers'])
            .map((name) => _enumByName(UpgradeType.values, name! as String))
            .toList()
        .._eventLog = _list(json['events'])
            .map((value) => GameEvent.fromJson(_map(value)))
            .toList()
        .._stats = _MutableStats.fromJson(_map(json['stats']));
      game._validateLoadedSnapshot();
      return game;
    } on FormatException {
      rethrow;
    } catch (error) {
      throw FormatException('Malformed Knellburrow save.', error);
    }
  }

  void _validateLoadedSnapshot() {
    void require(bool condition, String message) {
      if (!condition) {
        throw FormatException('Invalid Knellburrow save: $message');
      }
    }

    require(_rng.state > 0 && _rng.state <= 0x7fffffff, 'invalid RNG state.');
    require(depth >= 1 && depth <= 4, 'depth must be between 1 and 4.');
    require(
      turn >= 0 && pressure >= 0 && _pressureTurns >= 0,
      'negative run counter.',
    );
    require(_pressureThresholdBonus >= 0, 'negative pressure threshold bonus.');
    require(_tiles.length == mapHeight, 'floor height must be $mapHeight.');
    require(
      _tiles.every((row) => row.length == mapWidth),
      'every floor row must have width $mapWidth.',
    );

    bool inBounds(Position position) =>
        position.x >= 0 &&
        position.x < mapWidth &&
        position.y >= 0 &&
        position.y < mapHeight;
    bool walkable(Position position) =>
        inBounds(position) && _tiles[position.y][position.x] != TileType.wall;
    void requirePosition(Position? position, String label) {
      require(
        position != null && inBounds(position),
        '$label is outside the floor.',
      );
      require(walkable(position!), '$label is on a wall.');
    }

    requirePosition(_playerPosition, 'player');
    require(_playerMaxHp > 0, 'maximum health must be positive.');
    require(
      _playerHp >= 0 && _playerHp <= _playerMaxHp,
      'health is out of range.',
    );
    require(_playerDamage >= 0 && _guardBlock >= 0, 'negative combat value.');
    require(_maxCharge >= 0, 'negative maximum charge.');
    require(_charge >= 0 && _charge <= _maxCharge, 'charge is out of range.');
    require(
      _pulseCost > 0 && _pulseDamage >= 0 && _pulseRadius >= 0,
      'invalid pulse value.',
    );
    require(_salves >= 0 && _healAmount > 0, 'invalid healing value.');
    require(_xp >= 0 && _level >= 1, 'invalid progression value.');

    final enemyIds = <int>{};
    final enemyPositions = <Position>{};
    for (final enemy in _enemies) {
      require(
        enemy.id > 0 && enemyIds.add(enemy.id),
        'enemy IDs must be unique and positive.',
      );
      requirePosition(enemy.position, 'enemy ${enemy.id}');
      require(
        enemyPositions.add(enemy.position),
        'multiple enemies occupy ${enemy.position}.',
      );
      require(
        enemy.maxHp > 0 && enemy.hp >= 0 && enemy.hp <= enemy.maxHp,
        'enemy ${enemy.id} health is out of range.',
      );
      require(
        enemy.wakeTurns >= 0 &&
            enemy.stunnedTurns >= 0 &&
            enemy.recoveryTurns >= 0 &&
            enemy.attacks >= 0,
        'enemy ${enemy.id} has a negative counter.',
      );
      final intent = enemy.intent;
      if (intent != null) {
        require(
          intent.damage >= 0,
          'enemy ${enemy.id} intent damage is negative.',
        );
        for (final cell in intent.cells) {
          requirePosition(cell, 'enemy ${enemy.id} intent cell');
        }
      }
    }
    require(
      _nextEnemyId > 0 &&
          (enemyIds.isEmpty ||
              _nextEnemyId > enemyIds.reduce((a, b) => a > b ? a : b)),
      'next enemy ID does not follow retained enemies.',
    );

    final pickupPositions = <Position>{};
    for (final pickup in _pickups) {
      requirePosition(pickup.position, 'pickup');
      require(pickup.amount > 0, 'pickup amount must be positive.');
      require(
        pickupPositions.add(pickup.position),
        'multiple pickups share a cell.',
      );
    }
    for (final position in _remembered) {
      require(inBounds(position), 'remembered cell is outside the floor.');
    }
    for (final position in _visible) {
      require(inBounds(position), 'visible cell is outside the floor.');
      require(
        _remembered.contains(position),
        'visible cells must also be remembered.',
      );
    }

    if (depth < 4) {
      requirePosition(_sealPosition, 'seal objective');
      requirePosition(_stairsPosition, 'stairs objective');
      require(
        _sealPosition != _stairsPosition,
        'seal and stairs must be distinct.',
      );
      require(_exitPosition == null, 'early floors cannot have a final exit.');
      require(
        _tiles[_stairsPosition!.y][_stairsPosition!.x] == TileType.stairs,
        'stairs objective tile disagrees with its position.',
      );
      require(
        _tiles[_sealPosition!.y][_sealPosition!.x] ==
            (_hasSeal ? TileType.floor : TileType.seal),
        'seal objective tile disagrees with collection state.',
      );
    } else {
      requirePosition(_exitPosition, 'final exit');
      require(
        _sealPosition == _exitPosition,
        'final seal and exit must share a cell.',
      );
      require(_stairsPosition == null, 'depth four cannot have stairs.');
      require(
        _tiles[_exitPosition!.y][_exitPosition!.x] == TileType.exit,
        'final exit tile disagrees with its position.',
      );
    }

    final uniqueOffers = _upgradeOffers.toSet();
    require(
      uniqueOffers.length == _upgradeOffers.length,
      'upgrade offers repeat.',
    );
    if (status == RunStatus.choosingUpgrade) {
      require(
        depth < 4 && _hasSeal,
        'upgrade choice is not at a cleared stair.',
      );
      require(
        _playerPosition == _stairsPosition,
        'upgrade choice player is not on stairs.',
      );
      require(
        _upgradeOffers.length == 3,
        'upgrade choice must contain three offers.',
      );
    } else {
      require(_upgradeOffers.isEmpty, 'closed upgrade choice retains offers.');
    }
    if (status == RunStatus.lost) {
      require(
        _playerHp == 0 && defeatCause != null,
        'loss state lacks its defeat result.',
      );
    } else {
      require(
        _playerHp > 0 && defeatCause == null,
        'active/won state has a defeat result.',
      );
    }
    if (status == RunStatus.won) {
      require(
        depth == 4 && _playerPosition == _exitPosition,
        'win is not at the final exit.',
      );
      require(
        !_enemies.any(
          (enemy) => enemy.type == EnemyType.bellheart && enemy.hp > 0,
        ),
        'win retains a living Bellheart.',
      );
    }

    final stats = <int>[
      _stats.turns,
      _stats.floorsCleared,
      _stats.kills,
      _stats.damageDealt,
      _stats.damageTaken,
      _stats.pulses,
      _stats.guards,
      _stats.salvesUsed,
      _stats.shards,
      _stats.upgrades,
    ];
    require(
      stats.every((value) => value >= 0),
      'run statistics cannot be negative.',
    );
    for (final event in _eventLog) {
      require(event.turn >= 0, 'event turn cannot be negative.');
      if (event.position != null) {
        require(
          inBounds(event.position!),
          'event position is outside the floor.',
        );
      }
    }
  }
}

class _Enemy {
  _Enemy({
    required this.id,
    required this.type,
    required this.position,
    required this.hp,
    required this.maxHp,
  });
  final int id;
  final EnemyType type;
  Position position;
  int hp;
  final int maxHp;
  bool activated = false;
  int wakeTurns = 0;
  int stunnedTurns = 0;
  int recoveryTurns = 0;
  int attacks = 0;
  _EnemyIntent? intent;

  Map<String, Object?> toJson() => <String, Object?>{
    'id': id,
    'type': type.name,
    'position': position.toJson(),
    'hp': hp,
    'maxHp': maxHp,
    'activated': activated,
    'wakeTurns': wakeTurns,
    'stunnedTurns': stunnedTurns,
    'recoveryTurns': recoveryTurns,
    'attacks': attacks,
    'intent': intent?.toJson(),
  };

  static _Enemy fromJson(Map<String, Object?> json) =>
      _Enemy(
          id: json['id']! as int,
          type: _enumByName(EnemyType.values, json['type']! as String),
          position: Position.fromJson(_map(json['position'])),
          hp: json['hp']! as int,
          maxHp: json['maxHp']! as int,
        )
        ..activated = json['activated']! as bool
        ..wakeTurns = json['wakeTurns']! as int
        ..stunnedTurns = json['stunnedTurns']! as int
        ..recoveryTurns = json['recoveryTurns']! as int
        ..attacks = json['attacks']! as int
        ..intent = json['intent'] == null
            ? null
            : _EnemyIntent.fromJson(_map(json['intent']));
}

class _EnemyIntent {
  _EnemyIntent(this.kind, this.cells, this.damage);
  final EnemyIntentKind kind;
  final List<Position> cells;
  final int damage;

  Map<String, Object?> toJson() => <String, Object?>{
    'kind': kind.name,
    'cells': cells.map((p) => p.toJson()).toList(),
    'damage': damage,
  };
  static _EnemyIntent fromJson(Map<String, Object?> json) => _EnemyIntent(
    _enumByName(EnemyIntentKind.values, json['kind']! as String),
    _list(json['cells']).map((p) => Position.fromJson(_map(p))).toList(),
    json['damage']! as int,
  );
}

class _Pickup {
  _Pickup(this.position, this.type, this.amount);
  final Position position;
  final PickupType type;
  final int amount;
  Map<String, Object?> toJson() => <String, Object?>{
    'position': position.toJson(),
    'type': type.name,
    'amount': amount,
  };
  static _Pickup fromJson(Map<String, Object?> json) => _Pickup(
    Position.fromJson(_map(json['position'])),
    _enumByName(PickupType.values, json['type']! as String),
    json['amount']! as int,
  );
}

class _MutableStats {
  int turns = 0;
  int floorsCleared = 0;
  int kills = 0;
  int damageDealt = 0;
  int damageTaken = 0;
  int pulses = 0;
  int guards = 0;
  int salvesUsed = 0;
  int shards = 0;
  int upgrades = 0;

  RunStats get view => RunStats(
    turns: turns,
    floorsCleared: floorsCleared,
    kills: kills,
    damageDealt: damageDealt,
    damageTaken: damageTaken,
    pulses: pulses,
    guards: guards,
    salvesUsed: salvesUsed,
    shards: shards,
    upgrades: upgrades,
  );
  Map<String, Object?> toJson() => <String, Object?>{
    'turns': turns,
    'floorsCleared': floorsCleared,
    'kills': kills,
    'damageDealt': damageDealt,
    'damageTaken': damageTaken,
    'pulses': pulses,
    'guards': guards,
    'salvesUsed': salvesUsed,
    'shards': shards,
    'upgrades': upgrades,
  };
  static _MutableStats fromJson(Map<String, Object?> json) => _MutableStats()
    ..turns = json['turns']! as int
    ..floorsCleared = json['floorsCleared']! as int
    ..kills = json['kills']! as int
    ..damageDealt = json['damageDealt']! as int
    ..damageTaken = json['damageTaken']! as int
    ..pulses = json['pulses']! as int
    ..guards = json['guards']! as int
    ..salvesUsed = json['salvesUsed']! as int
    ..shards = json['shards']! as int
    ..upgrades = json['upgrades']! as int;
}

class _Rng {
  _Rng(int seed)
    : state = (seed & 0x7fffffff) == 0 ? 0x6d2b79f5 : seed & 0x7fffffff;
  _Rng.fromState(this.state);
  int state;
  int nextInt(int max) {
    if (max <= 0) throw ArgumentError.value(max, 'max');
    var x = state;
    x ^= (x << 13) & 0x7fffffff;
    x ^= x >> 17;
    x ^= (x << 5) & 0x7fffffff;
    state = x & 0x7fffffff;
    return state % max;
  }

  void shuffle<T>(List<T> values) {
    for (var i = values.length - 1; i > 0; i--) {
      final j = nextInt(i + 1);
      final temp = values[i];
      values[i] = values[j];
      values[j] = temp;
    }
  }
}

T _enumByName<T extends Enum>(List<T> values, String name) =>
    values.firstWhere((value) => value.name == name);
Map<String, Object?> _map(Object? value) =>
    (value! as Map).cast<String, Object?>();
List<Object?> _list(Object? value) => (value! as List).cast<Object?>();
List<Map<String, Object?>> _positionList(Iterable<Position> positions) {
  final sorted = positions.toList()
    ..sort((a, b) => a.y != b.y ? a.y.compareTo(b.y) : a.x.compareTo(b.x));
  return sorted.map((p) => p.toJson()).toList();
}

Set<Position> _positionSet(Object? value) =>
    _list(value).map((p) => Position.fromJson(_map(p))).toSet();
