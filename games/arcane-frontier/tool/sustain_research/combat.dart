// Reduced, fully visible combat experiment; not the M1/W2 gameplay resolver.
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

enum Recovery { binary, partial, steady }

class Cell {
  const Cell(this.x, this.y);
  final int x, y;
  int distance(Cell b) => math.max((x - b.x).abs(), (y - b.y).abs());
  Cell add(Cell b) => Cell(x + b.x, y + b.y);
  String get key => '$x,$y';
  @override
  bool operator ==(Object other) =>
      other is Cell && x == other.x && y == other.y;
  @override
  int get hashCode => Object.hash(x, y);
}

const directions = [
  Cell(-1, -1),
  Cell(0, -1),
  Cell(1, -1),
  Cell(-1, 0),
  Cell(1, 0),
  Cell(-1, 1),
  Cell(0, 1),
  Cell(1, 1),
];

class Command {
  const Command(this.kind, [this.target]);
  final String kind;
  final Cell? target;
  String get key => '$kind:${target?.key ?? "self"}';
  int get cost => switch (kind) {
    'sear' || 'cool' => 1,
    'impulse' || 'aegis' => 2,
    'line' => 3,
    _ => 0,
  };
}

class Fighter {
  Fighter(
    this.id,
    this.cell,
    this.hp, {
    this.role = 'melee',
    this.focus = 0,
    this.capacity = 12,
    this.team = 1,
    this.physicalResistance = 0,
    this.heatResistance = 0,
  });
  final int id, capacity, team, physicalResistance, heatResistance;
  final String role;
  Cell cell;
  int hp, focus;
  Fighter copy() => Fighter(
    id,
    cell,
    hp,
    role: role,
    focus: focus,
    capacity: capacity,
    team: team,
    physicalResistance: physicalResistance,
    heatResistance: heatResistance,
  );
}

class Ward {
  Ward(this.owner, this.target, this.pool, this.expires);
  final int owner, target, expires;
  int pool;
  Ward copy() => Ward(owner, target, pool, expires);
}

class CombatState {
  List<Fighter> actors = [Fighter(0, const Cell(0, 2), 6, team: 0)];
  Set<Cell> walls = {};
  Map<Cell, int> fire = {}; // Remaining finite fuel exposure boundaries.
  List<Ward> wards = [];
  Map<int, Command> intents = {};
  List<String> kit = ['sear', 'impulse', 'aegis'];
  Cell objective = const Cell(6, 2);
  bool protectedObjective = false, secured = false;
  int objectiveHp = 8, cycle = 0;
  int attempts = 0, successes = 0, interrupted = 0, recovered = 0;
  int hpInterrupted = 0, displacedInterrupted = 0;
  int casts = 0, contacts = 0, damage = 0, received = 0, moves = 0;
  int npcRecovered = 0, npcAttempts = 0, lostMaintenance = 0, utility = 0;
  List<String> events = [];
  Fighter get player => actors.first;
  bool get won => secured && player.hp > 0 && objectiveHp > 0;
  bool get ended => won || player.hp <= 0 || objectiveHp <= 0;
  Fighter? at(Cell cell) {
    for (final a in actors) {
      if (a.hp > 0 && a.cell == cell) return a;
    }
    return null;
  }

  Fighter? byId(int id) {
    for (final a in actors) {
      if (a.id == id) return a;
    }
    return null;
  }

  bool open(Cell p) =>
      p.x >= 0 && p.y >= 0 && p.x < 7 && p.y < 5 && !walls.contains(p);
  bool contact(Cell a, Cell b) =>
      a.distance(b) == 1 &&
      open(b) &&
      (a.x == b.x ||
          a.y == b.y ||
          (open(Cell(a.x, b.y)) && open(Cell(b.x, a.y))));
  bool empty(Cell p) => open(p) && at(p) == null;
  List<Cell> ray(Cell a, Cell b) {
    final dx = b.x - a.x, dy = b.y - a.y;
    if (a == b || (dx != 0 && dy != 0 && dx.abs() != dy.abs())) return [];
    final d = Cell(dx.sign, dy.sign);
    final cells = <Cell>[];
    var p = a;
    for (var i = 0; i < 3; i++) {
      final next = p.add(d);
      if (!contact(p, next)) break;
      cells.add(next);
      p = next;
    }
    return cells;
  }

  CombatState copy() => CombatState()
    ..actors = actors.map((a) => a.copy()).toList()
    ..walls = Set.of(walls)
    ..fire = Map.of(fire)
    ..wards = wards.map((w) => w.copy()).toList()
    ..intents = Map.of(intents)
    ..kit = List.of(kit)
    ..objective = objective
    ..protectedObjective = protectedObjective
    ..secured = secured
    ..objectiveHp = objectiveHp
    ..cycle = cycle
    ..attempts = attempts
    ..successes = successes
    ..interrupted = interrupted
    ..recovered = recovered
    ..hpInterrupted = hpInterrupted
    ..displacedInterrupted = displacedInterrupted
    ..casts = casts
    ..contacts = contacts
    ..damage = damage
    ..received = received
    ..moves = moves
    ..npcRecovered = npcRecovered
    ..npcAttempts = npcAttempts
    ..lostMaintenance = lostMaintenance
    ..utility = utility
    ..events = List.of(events);

  List<Command> legalActions() {
    final result = <Command>[const Command('wait')];
    if (player.focus < player.capacity) result.add(const Command('channel'));
    if (player.cell == objective && objectiveHp > 0) {
      result.add(const Command('secure'));
    }
    for (final d in directions) {
      final p = player.cell.add(d);
      if (!contact(player.cell, p)) continue;
      if (empty(p)) result.add(Command('move', p));
      result.add(Command('contact', p));
      for (final k in kit.where((k) => k != 'aegis')) {
        final action = Command(k, p);
        if (action.cost <= player.focus) result.add(action);
      }
    }
    if (kit.contains('cool') && player.focus >= 1) {
      result.add(Command('cool', player.cell));
    }
    if (kit.contains('aegis') && player.focus >= 2) {
      for (final a in actors.where(
        (a) =>
            a.hp > 0 && (a.cell == player.cell || contact(player.cell, a.cell)),
      )) {
        result.add(Command('aegis', a.cell));
      }
    }
    result.sort((a, b) => a.key.compareTo(b.key));
    return result;
  }

  // All actors/cells and previously published commands are public in this model.
  // NPC decisions are frozen here, before receiving the player's command.
  void publish() {
    intents.clear();
    for (final a in actors.skip(1).where((a) => a.hp > 0)) {
      final opponents =
          actors.where((b) => b.hp > 0 && b.team != a.team).toList()..sort(
            (b, c) =>
                a.cell.distance(b.cell).compareTo(a.cell.distance(c.cell)),
          );
      if (opponents.isEmpty) {
        intents[a.id] = const Command('wait');
        continue;
      }
      final target = opponents.first;
      final risk =
          fire.containsKey(a.cell) ||
          opponents.any((b) => contact(a.cell, b.cell));
      Fighter? ally;
      for (final b in actors) {
        if (b.hp > 0 &&
            b.team == a.team &&
            b.id != a.id &&
            contact(a.cell, b.cell)) {
          ally = b;
        }
      }
      final friend = ally;
      if (a.role == 'support' &&
          friend != null &&
          a.focus >= 2 &&
          !wards.any((w) => w.target == friend.id && w.pool >= 2)) {
        intents[a.id] = Command('aegis', friend.cell);
      } else if (a.role == 'ranged' &&
          a.focus >= 3 &&
          ray(a.cell, target.cell).contains(target.cell)) {
        intents[a.id] = Command('line', target.cell);
      } else if (contact(a.cell, target.cell)) {
        intents[a.id] = Command('contact', target.cell);
      } else if (a.role == 'vandal' && contact(a.cell, objective)) {
        intents[a.id] = Command('vandal', objective);
      } else if ((a.role == 'ranged' || a.role == 'support') &&
          a.focus < 3 &&
          !risk) {
        intents[a.id] = const Command('channel');
      } else {
        final goal = a.role == 'vandal' ? objective : target.cell;
        final steps =
            directions
                .map(a.cell.add)
                .where((p) => contact(a.cell, p) && empty(p))
                .toList()
              ..sort((b, c) {
                final d = b.distance(goal).compareTo(c.distance(goal));
                return d != 0 ? d : b.key.compareTo(c.key);
              });
        intents[a.id] = steps.isEmpty
            ? const Command('wait')
            : Command('move', steps.first);
      }
    }
  }

  CombatState step(Command command, Recovery mode) {
    if (ended) return copy();
    if (!legalActions().any((a) => a.key == command.key)) {
      throw ArgumentError('Illegal ${command.key}');
    }
    final s = copy()..events = [];
    final harmed = <int>{}, displaced = <int>{}, pending = <int>{};
    void hurt(Fighter a, int amount, {bool heat = false}) {
      var left = math.max(
        0,
        amount - (heat ? a.heatResistance : a.physicalResistance),
      );
      for (final ward in s.wards.where((w) => w.target == a.id)) {
        final absorbed = math.min(left, ward.pool);
        ward.pool -= absorbed;
        left -= absorbed;
      }
      left = math.min(left, a.hp);
      a.hp -= left;
      if (left > 0) {
        harmed.add(a.id);
        s.events.add('harm:${a.id}:$left');
      }
      if (a.id == 0) {
        s.received += left;
      } else if (a.team != 0) {
        s.damage += left;
      }
      if (a.hp <= 0) {
        s.wards.removeWhere((w) => w.owner == a.id || w.target == a.id);
      }
    }

    void execute(Fighter a, Command action) {
      if (a.hp <= 0 || displaced.contains(a.id) || a.focus < action.cost) {
        return;
      }
      final target = action.target == null ? null : s.at(action.target!);
      if (action.kind == 'aegis' &&
          (target == null ||
              (a.cell != target.cell && !s.contact(a.cell, target.cell)))) {
        return;
      }
      a.focus -= action.cost;
      if (a.id == 0 && action.cost > 0) s.casts++;
      s.events.add('act:${a.id}:${action.kind}');
      switch (action.kind) {
        case 'channel':
          if (a.focus >= a.capacity) break;
          final count = s.wards.where((w) => w.owner == a.id).length;
          s.wards.removeWhere((w) => w.owner == a.id);
          if (a.id == 0) {
            s.attempts++;
            s.lostMaintenance += count;
          } else {
            s.npcAttempts++;
          }
          pending.add(a.id);
        case 'contact':
        case 'sear':
          if (a.id == 0 && action.kind == 'contact') s.contacts++;
          if (target != null && s.contact(a.cell, target.cell)) {
            hurt(
              target,
              action.kind == 'sear' ? 2 : 1,
              heat: action.kind == 'sear',
            );
          }
        case 'line':
          for (final cell in s.ray(a.cell, action.target!)) {
            final hit = s.at(cell);
            if (hit != null) hurt(hit, 2, heat: true);
            if (s.protectedObjective && cell == s.objective) {
              s.objectiveHp = math.max(0, s.objectiveHp - 2);
            }
          }
        case 'impulse':
          if (target != null && s.contact(a.cell, target.cell)) {
            final landing = target.cell.add(
              Cell(
                (target.cell.x - a.cell.x).sign,
                (target.cell.y - a.cell.y).sign,
              ),
            );
            if (s.empty(landing) && s.contact(target.cell, landing)) {
              target.cell = landing;
              displaced.add(target.id);
              s.events.add('push:${target.id}');
            }
          }
        case 'aegis':
          if (target != null &&
              (a.cell == target.cell || s.contact(a.cell, target.cell))) {
            s.wards.removeWhere(
              (w) => w.owner == a.id || w.target == target.id,
            );
            s.wards.add(Ward(a.id, target.id, 3, s.cycle + 2));
          }
        case 'cool':
          if (s.fire.remove(action.target) != null && a.id == 0) s.utility++;
        case 'move':
          if (s.empty(action.target!) && s.contact(a.cell, action.target!)) {
            a.cell = action.target!;
            if (a.id == 0) s.moves++;
          }
        case 'secure':
          s.secured = true;
        case 'vandal':
          if (s.contact(a.cell, s.objective)) {
            s.objectiveHp = math.max(0, s.objectiveHp - 1);
          }
        case 'wait':
          break;
        default:
          throw ArgumentError(action.kind);
      }
    }

    execute(s.player, command);
    for (final a in s.actors.skip(1)) {
      if (s.player.hp <= 0) break;
      execute(a, s.intents[a.id] ?? const Command('wait'));
    }
    s.events.add('environment');
    for (final a in s.actors.where((a) => a.hp > 0)) {
      if (s.fire.containsKey(a.cell)) hurt(a, 1, heat: true);
    }
    s.fire.updateAll((p, fuel) => fuel - 1);
    s.fire.removeWhere((p, fuel) => fuel <= 0);
    s.wards.removeWhere((w) => w.pool <= 0 || w.expires <= s.cycle);
    for (final id in pending) {
      final a = s.byId(id)!;
      final canceled = a.hp <= 0 || displaced.contains(id);
      final gain = canceled
          ? 0
          : switch (mode) {
              Recovery.binary => harmed.contains(id) ? 0 : 4,
              Recovery.partial => harmed.contains(id) ? 2 : 4,
              Recovery.steady => 3,
            };
      final actual = math.min(gain, a.capacity - a.focus);
      a.focus += actual;
      s.events.add('recovery:$id:$actual');
      if (id == 0) {
        s.recovered += actual;
        if (actual > 0) {
          s.successes++;
        } else {
          s.interrupted++;
        }
        if (harmed.contains(id)) s.hpInterrupted++;
        if (displaced.contains(id)) s.displacedInterrupted++;
      } else {
        s.npcRecovered += actual;
      }
    }
    s.cycle++;
    s.publish();
    return s;
  }
}

const families = ['melee', 'cover', 'protected'];
const policies = [
  'contact',
  'sear',
  'impulseChannel',
  'selfwardChannel',
  'recharge',
  'wait',
  'movement',
  'greedy',
  'informed',
];

List<Command> _planningActions(CombatState s) => s.legalActions().where((a) {
  if (['wait', 'move', 'channel', 'secure'].contains(a.kind)) return true;
  if (a.kind == 'cool') return s.fire.containsKey(a.target);
  final target = a.target == null ? null : s.at(a.target!);
  return a.kind == 'aegis' ? target?.team == 0 : target?.team == 1;
}).toList();

CombatState fixture(int seed, String family, int focus) {
  final random = math.Random(seed);
  final row = 1 + random.nextInt(3);
  final s = CombatState()..objective = Cell(6, row);
  s.player.cell = Cell(0, row);
  s.player.focus = focus;
  if (family == 'melee') {
    s.actors.add(
      Fighter(1, Cell(3 + random.nextInt(2), row), 5 + random.nextInt(2)),
    );
  } else if (family == 'cover') {
    s.walls.add(Cell(3, row));
    s.actors.add(
      Fighter(
        1,
        Cell(5, row),
        6,
        role: 'ranged',
        focus: random.nextBool() ? 0 : 6,
      ),
    );
  } else if (family == 'protected') {
    s.protectedObjective = true;
    s.actors.add(Fighter(1, Cell(4, row), 6, role: 'vandal'));
    s.actors.add(
      Fighter(2, Cell(4, row == 3 ? 2 : row + 1), 5, role: 'support', focus: 4),
    );
  } else {
    throw ArgumentError(family);
  }
  s.publish();
  return s;
}

List<int> _rank(CombatState s) => [
  s.won ? 1 : 0,
  s.player.hp > 0 ? 1 : 0,
  s.objectiveHp > 0 ? 1 : 0,
  s.objectiveHp,
  s.player.hp,
  -s.player.cell.distance(s.objective),
  s.damage,
  s.player.focus,
];
int _compare(List<int> a, List<int> b) {
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return a[i].compareTo(b[i]);
  }
  return 0;
}

Command choose(CombatState s, String policy, Recovery mode) {
  final actions = s.legalActions();
  final secure = actions.where((a) => a.kind == 'secure').firstOrNull;
  if (secure != null) return secure;
  if (policy == 'wait') return const Command('wait');
  final hit = actions.where(
    (a) => s.at(a.target ?? const Cell(-1, -1))?.team == 1,
  );
  Command? first(String kind) => hit.where((a) => a.kind == kind).firstOrNull;
  final channel = actions.where((a) => a.kind == 'channel').firstOrNull;
  if (policy == 'informed' || policy == 'greedy') {
    var best = actions.first, bestRank = <int>[];
    for (final a in _planningActions(s)) {
      final next = s.step(a, mode);
      var rank = _rank(next);
      if (!next.ended && policy == 'informed') {
        for (final b in _planningActions(next)) {
          final candidate = _rank(next.step(b, mode));
          if (_compare(candidate, rank) > 0) rank = candidate;
        }
      }
      if (bestRank.isEmpty || _compare(rank, bestRank) > 0) {
        best = a;
        bestRank = rank;
      }
    }
    return best;
  }
  if (policy == 'recharge' &&
      s.player.focus < s.player.capacity &&
      channel != null) {
    return channel;
  }
  if (policy == 'selfwardChannel') {
    final ward = actions
        .where((a) => a.kind == 'aegis' && a.target == s.player.cell)
        .firstOrNull;
    if (!s.wards.any((w) => w.owner == 0) && ward != null) return ward;
    if (channel != null) return channel;
  }
  if (policy == 'impulseChannel') {
    final push = first('impulse');
    if (push != null) return push;
    if (channel != null) return channel;
  }
  if (policy != 'movement' && policy != 'contact' && first('sear') != null) {
    return first('sear')!;
  }
  if (policy != 'movement' && first('contact') != null) {
    return first('contact')!;
  }
  if (policy == 'sear' && s.player.focus == 0 && channel != null) {
    return channel;
  }
  final moves = actions.where((a) => a.kind == 'move').toList()
    ..sort((a, b) {
      final d = a.target!
          .distance(s.objective)
          .compareTo(b.target!.distance(s.objective));
      return d != 0 ? d : a.key.compareTo(b.key);
    });
  return moves.firstOrNull ?? const Command('wait');
}

Map<String, Object> outcome(CombatState s) => {
  'result': s.won
      ? 'success'
      : s.player.hp <= 0
      ? 'death'
      : s.objectiveHp <= 0
      ? 'objectiveLost'
      : 'unfinished',
  'hp': s.player.hp,
  'focus': s.player.focus,
  'objectiveHp': s.objectiveHp,
  'cycles': s.cycle,
  'damage': s.damage,
  'received': s.received,
  'casts': s.casts,
  'contact': s.contacts,
  'moves': s.moves,
  'channelAttempts': s.attempts,
  'channelSuccess': s.successes,
  'zeroGain': s.interrupted,
  'hpHarmDuringChannel': s.hpInterrupted,
  'displacementDuringChannel': s.displacedInterrupted,
  'focusRecovered': s.recovered,
  'npcRecovered': s.npcRecovered,
  'npcAttempts': s.npcAttempts,
  'lostMaintenance': s.lostMaintenance,
  'utilityCompleted': s.utility,
};

Map<String, Object> runTrial(
  int seed,
  String family,
  int focus,
  String policy,
  Recovery mode, {
  int? objectiveHp,
}) {
  var s = fixture(seed, family, focus);
  if (objectiveHp != null) s.objectiveHp = objectiveHp;
  while (!s.ended && s.cycle < 24) {
    s = s.step(choose(s, policy, mode), mode);
  }
  return {
    'seed': seed,
    'family': family,
    'startFocus': focus,
    'startHP': 6,
    'objectiveStartHp': objectiveHp ?? 8,
    'policy': policy,
    'mode': mode.name,
    ...outcome(s),
  };
}

Map<String, Object> chain(Recovery mode, int focus) {
  var hp = 6, remaining = focus, totalCycles = 0, completed = 0;
  final segments = <Map<String, Object>>[];
  for (var i = 0; i < 6 && hp > 0 && totalCycles < 240; i++) {
    var s = fixture(4001 + i * 41, families[i % 3], remaining)..player.hp = hp;
    while (!s.ended && s.cycle < 24 && totalCycles + s.cycle < 240) {
      s = s.step(choose(s, 'informed', mode), mode);
    }
    totalCycles += s.cycle;
    segments.add({'segment': i, 'kind': 'encounter', ...outcome(s)});
    hp = s.player.hp;
    remaining = s.player.focus;
    if (!s.won) break;
    completed++;
    if (i == 5) break;
    // Explicit isolated safe corridor: no healing, real Cool cost and real
    // Channel cycles. Fresh fuel is a distinct authored obstacle per segment.
    var utility = CombatState()
      ..objective = const Cell(6, 4)
      ..kit = ['cool', 'sear', 'impulse'];
    utility.player.hp = hp;
    utility.player.focus = remaining;
    utility.fire[const Cell(1, 2)] = 8;
    if (remaining == 0) utility = utility.step(const Command('channel'), mode);
    utility = utility.step(const Command('cool', Cell(1, 2)), mode);
    for (var n = 0; n < 3 && utility.player.focus < 12; n++) {
      utility = utility.step(const Command('channel'), mode);
    }
    totalCycles += utility.cycle;
    hp = utility.player.hp;
    remaining = utility.player.focus;
    segments.add({
      'segment': i,
      'kind': 'utilityCorridor',
      ...outcome(utility),
    });
  }
  return {
    'mode': mode.name,
    'startFocus': focus,
    'completedEncounters': completed,
    'hp': hp,
    'focus': remaining,
    'totalCycles': totalCycles,
    'segments': segments,
  };
}

Map<String, Object> experiment() {
  final rows = <Map<String, Object>>[];
  for (final split in ['development', 'holdout']) {
    for (var i = 0; i < 8; i++) {
      final seed = split == 'development' ? 17 + 19 * i : 1009 + 37 * i;
      for (final mode in Recovery.values) {
        for (final family in families) {
          for (final focus in [0, 1, 4, 12]) {
            for (final policy in policies) {
              rows.add({
                'split': split,
                ...runTrial(seed, family, focus, policy, mode),
              });
            }
          }
        }
      }
    }
  }
  return {
    'version': 'sustain-reduced-v1',
    'protocol': {
      'seedsPerSplit': 8,
      'horizon': 24,
      'informedDepth': 2,
      'informedOrdering':
          'win,alive,objectiveAlive,objectiveHP,HP,distance,damage,Focus',
      'greedyDepth': 1,
      'screen': 'holdout informed >=75% each family; Focus0 drop <=25pp vs Focus12; no stall dominance in >=2 families',
    },
    'limitations': [
      'Fully visible reduced arenas; NPC policy and Line subset are not full M1/W2.',
      'No discovery, XP, social goals, save serialization, material spreading, AI perception or movement delay.',
      'No learned numerical fit. Held-out seeds share generator families; not independent game content.',
      'Informed uses exactly two deterministic public-state steps; baselines intentionally simpler.',
      'Chain uses explicit authored safe utility corridors and independent scene populations; only HP/Focus persist.',
    ],
    'trials': rows,
    'fragileControls': [
      for (final mode in Recovery.values)
        for (final focus in [0, 1, 4, 12])
          for (final policy in policies)
            for (final hp in [3, 8])
              runTrial(3001, 'protected', focus, policy, mode, objectiveHp: hp),
    ],
    'chains': [
      for (final mode in Recovery.values)
        for (final focus in [0, 12]) chain(mode, focus),
    ],
  };
}

void main() =>
    stdout.writeln('SUSTAIN_COMBAT_REPORT ${jsonEncode(experiment())}');
