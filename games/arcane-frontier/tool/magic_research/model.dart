// Isolated research model. This is not the production gameplay resolver.
import 'dart:convert';
import 'dart:math' as math;

const modelVersion = 'magic-m1-2026-09-06';
const width = 7, height = 4;

int exposureCost(int magnitude, int targets, int pulses, {int reach = 0}) =>
    (magnitude * targets * pulses + 1) ~/ 2 + reach;

class Point {
  const Point(this.x, this.y);
  final int x, y;
  int distance(Point b) => (x - b.x).abs() + (y - b.y).abs();
  Point add(Point b) => Point(x + b.x, y + b.y);
  String get key => '$x,$y';
  @override
  bool operator ==(Object other) =>
      other is Point && x == other.x && y == other.y;
  @override
  int get hashCode => x * 17 + y;
}

const directions = [Point(1, 0), Point(0, 1), Point(-1, 0), Point(0, -1)];

class Burn {
  Burn(this.damage, this.ticks, this.nextCycle);
  int damage, ticks, nextCycle;
  Burn copy() => Burn(damage, ticks, nextCycle);
  void apply(int power, int duration, int firstCycle) {
    if (power > damage) {
      damage = power;
      ticks = duration;
      nextCycle = math.min(nextCycle, firstCycle);
    } else if (power == damage) {
      ticks = math.max(ticks, duration);
      nextCycle = math.min(nextCycle, firstCycle);
    }
  }
}

class Unit {
  Unit(this.id, this.pos, this.hp, {this.resistance = 0, this.caster = false});
  final int id;
  Point pos;
  int hp, resistance;
  int focus = 6;
  bool caster;
  Burn? burn;
  Unit copy() => Unit(id, pos, hp, resistance: resistance, caster: caster)
    ..burn = burn?.copy()
    ..focus = focus;
}

class Action {
  const Action(this.kind, [this.at = const Point(0, 0)]);
  final String kind;
  final Point at;
  String get key => '$kind:${at.key}';
}

class Arena {
  Arena();
  Point hero = const Point(0, 1);
  int hp = 6, focus = 12, cycle = 0, shield = 0, shieldExpiry = -1;
  int dealt = 0, received = 0, casts = 0, interrupts = 0, triggers = 0;
  int doused = 0, collateral = 0, hazardDamage = 0, enemyCasts = 0;
  int triggerApplications = 0, refreshes = 0;
  List<Unit> foes = [];
  Map<Point, String> terrain = {};
  Point? trap;
  int armedCycle = 0, trapExpiry = 0;
  Point? fragile;
  bool get won => foes.every((e) => e.hp <= 0) && hp > 0;
  bool get ended => hp <= 0 || won || cycle >= 20;
  Arena copy() => Arena()
    ..hero = hero
    ..hp = hp
    ..focus = focus
    ..cycle = cycle
    ..shield = shield
    ..shieldExpiry = shieldExpiry
    ..dealt = dealt
    ..received = received
    ..casts = casts
    ..interrupts = interrupts
    ..triggers = triggers
    ..doused = doused
    ..collateral = collateral
    ..hazardDamage = hazardDamage
    ..enemyCasts = enemyCasts
    ..triggerApplications = triggerApplications
    ..refreshes = refreshes
    ..foes = foes.map((e) => e.copy()).toList()
    ..terrain = Map.of(terrain)
    ..trap = trap
    ..armedCycle = armedCycle
    ..trapExpiry = trapExpiry
    ..fragile = fragile;
  bool open(Point p) =>
      p.x >= 0 &&
      p.x < width &&
      p.y >= 0 &&
      p.y < height &&
      terrain[p] != 'wall';
  bool empty(Point p) =>
      open(p) && p != hero && !foes.any((e) => e.hp > 0 && e.pos == p);
  bool clearRay(Point from, Point to, int range) {
    if (from == to ||
        from.distance(to) > range ||
        (from.x != to.x && from.y != to.y)) {
      return false;
    }
    final d = Point((to.x - from.x).sign, (to.y - from.y).sign);
    var at = from.add(d);
    while (at != to) {
      if (!open(at) || foes.any((e) => e.hp > 0 && e.pos == at)) return false;
      at = at.add(d);
    }
    return open(to);
  }

  int cost(Action a) => switch (a.kind) {
    'sear' => 1,
    'impulse' => 2,
    'aegis' => 2,
    'smoulder' => 2,
    'cool' => 1,
    'sigil' => 2,
    'burst' => 6,
    _ => 0,
  };
  List<Action> actions(List<String> kit) {
    final result = [const Action('wait')];
    for (final d in directions) {
      final to = hero.add(d);
      if (empty(to)) result.add(Action('move', to));
    }
    for (final kind in kit) {
      if (cost(Action(kind)) > focus) continue;
      if (kind == 'aegis') {
        result.add(Action(kind, hero));
      } else if (kind == 'sigil') {
        for (final d in directions) {
          final to = hero.add(d);
          if (empty(to)) result.add(Action(kind, to));
        }
      } else if (kind == 'burst') {
        for (var x = 0; x < width; x++) {
          for (var y = 0; y < height; y++) {
            final p = Point(x, y);
            if (clearRay(hero, p, 3)) result.add(Action(kind, p));
          }
        }
      } else {
        for (final d in directions) {
          final to = hero.add(d);
          if (open(to)) result.add(Action(kind, to));
        }
        if (kind == 'cool' && terrain[hero] == 'fire') {
          result.add(Action(kind, hero));
        }
      }
    }
    result.sort((a, b) => a.key.compareTo(b.key));
    return result;
  }

  void hurtFoe(
    Unit foe,
    int damage, {
    bool thermal = true,
    bool hazard = false,
  }) {
    final amount = math.min(
      foe.hp,
      math.max(0, damage - (thermal ? foe.resistance : 0)),
    );
    foe.hp -= amount;
    dealt += amount;
    if (hazard) hazardDamage += amount;
  }

  void hurtHero(int damage) {
    final absorbed = math.min(shield, damage);
    shield -= absorbed;
    final amount = math.min(hp, damage - absorbed);
    hp -= amount;
    received += amount;
  }

  Arena step(Action a) {
    final s = copy();
    if (s.ended) return s;
    if (!actions(const [
      'sear',
      'impulse',
      'aegis',
      'smoulder',
      'cool',
      'sigil',
      'burst',
    ]).any((candidate) => candidate.key == a.key)) {
      throw ArgumentError('Illegal action');
    }
    // Enemy intentions are committed from the player-ready state, not retargeted.
    final promises = <int, Action>{};
    for (final e in foes.where((e) => e.hp > 0)) {
      if (e.pos.distance(hero) == 1) {
        promises[e.id] = Action('strike', hero);
      } else if (e.caster && e.focus >= 2 && clearRay(e.pos, hero, 4)) {
        promises[e.id] = Action('beam', hero);
      } else {
        final options = directions.map(e.pos.add).where(empty).toList()
          ..sort((a, b) {
            final score = a.distance(hero).compareTo(b.distance(hero));
            return score != 0 ? score : a.key.compareTo(b.key);
          });
        promises[e.id] = options.isEmpty
            ? const Action('wait')
            : Action('move', options.first);
      }
    }
    if (cost(a) > s.focus) throw ArgumentError('Insufficient Focus');
    s.cycle++;
    s.focus -= cost(a);
    final interrupted = <int>{};
    if (a.kind == 'move') {
      s.hero = a.at;
      if (s.trap == a.at && s.cycle >= s.armedCycle) {
        s.trap = null;
        s.triggers++;
        s.triggerApplications++;
        s.hurtHero(2);
      }
    } else if (a.kind == 'aegis') {
      s.trap = null;
      s.shield = 3;
      s.shieldExpiry = s.cycle + 2;
      s.casts++;
    } else if (a.kind == 'sigil') {
      s.shield = 0;
      s.trap = a.at;
      s.armedCycle = s.cycle + 1;
      s.trapExpiry = s.cycle + 6;
      s.casts++;
    } else if (a.kind != 'wait') {
      s.casts++;
      final cells = {a.at};
      if (a.kind == 'burst') {
        cells.addAll(directions.map(a.at.add).where(s.open));
      }
      for (final p in cells) {
        if (a.kind == 'sear' || a.kind == 'burst') {
          for (final e in s.foes.where((e) => e.hp > 0 && e.pos == p)) {
            s.hurtFoe(e, 2);
          }
          if (p == s.hero) s.hurtHero(2);
          if (s.fragile == p) {
            s.fragile = null;
            s.collateral++;
          }
          if (s.terrain[p] == 'ice') s.terrain[p] = 'water';
        } else if (a.kind == 'smoulder') {
          for (final e in s.foes.where((e) => e.hp > 0 && e.pos == p)) {
            if (e.burn != null) {
              s.refreshes++;
              e.burn!.apply(1, 3, s.cycle + 1);
            } else {
              e.burn = Burn(1, 3, s.cycle + 1);
            }
          }
        } else if (a.kind == 'cool') {
          if (s.terrain[p] == 'water') s.terrain[p] = 'ice';
          if (s.terrain[p] == 'fire') {
            s.terrain.remove(p);
            s.doused++;
          }
          for (final e in s.foes.where((e) => e.pos == p)) {
            e.burn = null;
          }
        } else if (a.kind == 'impulse') {
          for (final e in s.foes.where((e) => e.hp > 0 && e.pos == p)) {
            final landing = p.add(
              Point((p.x - s.hero.x).sign, (p.y - s.hero.y).sign),
            );
            if (s.empty(landing)) {
              e.pos = landing;
              interrupted.add(e.id);
              s.interrupts++;
              if (s.trap == landing && s.cycle >= s.armedCycle) {
                s.trap = null;
                s.triggers++;
                s.triggerApplications++;
                s.hurtFoe(e, 2);
              }
            }
          }
        }
      }
    }
    for (final e in s.foes) {
      if (s.hp <= 0) break;
      if (e.hp <= 0 || interrupted.contains(e.id)) continue;
      final promise = promises[e.id]!;
      if (promise.kind == 'move' && s.empty(promise.at)) {
        e.pos = promise.at;
        if (s.trap == e.pos && s.cycle >= s.armedCycle) {
          s.trap = null; // Consume before emitting its payload.
          s.triggers++;
          s.triggerApplications++;
          s.hurtFoe(e, 2);
        }
      } else if (promise.kind == 'strike' &&
          s.hero == promise.at &&
          e.pos.distance(s.hero) == 1) {
        s.hurtHero(1);
      } else if (promise.kind == 'beam' && s.clearRay(e.pos, promise.at, 4)) {
        if (e.focus >= 2) {
          e.focus -= 2;
          s.enemyCasts++;
          if (s.hero == promise.at) s.hurtHero(2);
        }
      }
    }
    for (final e in s.foes.where((e) => e.hp > 0)) {
      var heat = s.terrain[e.pos] == 'fire' ? 1 : 0;
      final burn = e.burn;
      if (s.terrain[e.pos] == 'water') {
        e.burn = null;
        s.hurtFoe(e, 1, thermal: false, hazard: true);
      } else if (burn != null && burn.nextCycle <= s.cycle) {
        heat = math.max(heat, burn.damage);
        burn.ticks--;
        burn.nextCycle++;
        if (burn.ticks == 0) e.burn = null;
      }
      if (e.hp > 0 && heat > 0) s.hurtFoe(e, heat, hazard: true);
    }
    if (s.hp > 0 && ['water', 'fire'].contains(s.terrain[s.hero])) {
      s.hurtHero(1);
    }
    if (s.shieldExpiry <= s.cycle) s.shield = 0;
    if (s.trapExpiry <= s.cycle) s.trap = null;
    return s;
  }

  double utility() {
    if (hp <= 0) return -1000 + dealt.toDouble();
    if (won) return 1000 + hp * 12 + focus * 2 - cycle - collateral * 40;
    final living = foes.where((e) => e.hp > 0).toList();
    final nearest = living.map((e) => e.pos.distance(hero)).reduce(math.min);
    final remaining = living.fold(0, (v, e) => v + e.hp);
    final burning = living.fold(
      0,
      (v, e) =>
          v +
          (e.burn == null
              ? 0
              : math.min(
                  e.hp,
                  math.max(0, e.burn!.damage - e.resistance) * e.burn!.ticks,
                )),
    );
    return hp * 12 -
        remaining * 8 -
        living.length * 8 +
        focus * 2 -
        cycle -
        collateral * 40 -
        nearest * 0.3 +
        burning * 3 +
        shield * 1.5;
  }
}

Arena scenario(int seed) {
  final random = math.Random(seed);
  final s = Arena();
  final count = 1 + seed % 3;
  for (var i = 0; i < count; i++) {
    final e = Unit(
      i,
      Point(3 + i, random.nextInt(height)),
      2 + random.nextInt(5),
      resistance: seed % 4 == 0 ? 1 : 0,
      caster: seed % 5 == 0 && i == 0,
    );
    s.foes.add(e);
  }
  for (var i = 0; i < 4; i++) {
    final p = Point(1 + random.nextInt(6), random.nextInt(height));
    if (p != s.hero) s.terrain[p] = ['fire', 'water', 'ice'][random.nextInt(3)];
  }
  if (seed % 2 == 0) {
    s.fragile = Point(2 + random.nextInt(4), random.nextInt(height));
  }
  return s;
}

Action select(Arena state, List<String> kit, String policy) {
  if (policy == 'sear-only2') return select(state, ['sear'], 'adaptive2');
  var options = state.actions(kit);
  if (policy == 'maintain-once2') {
    options = options
        .where(
          (a) =>
              !(a.kind == 'aegis' && state.shield > 0) &&
              !(a.kind == 'sigil' && state.trap != null) &&
              !(a.kind == 'smoulder' &&
                  state.foes.any((e) => e.pos == a.at && e.burn != null)),
        )
        .toList();
  }
  if (policy == 'idle') return const Action('wait');
  if (policy == 'move-only' || policy.startsWith('repeat:')) {
    final kind = policy == 'move-only' ? 'none' : policy.substring(7);
    final spells = options
        .where((a) => a.kind == kind)
        .where(
          (a) =>
              kind == 'aegis' ||
              kind == 'sigil' ||
              state.foes.any(
                (e) =>
                    e.hp > 0 &&
                    (a.at == e.pos ||
                        (kind == 'burst' && a.at.distance(e.pos) <= 1)),
              ),
        )
        .toList();
    if (spells.isNotEmpty) {
      // Strong contextual targeting, rather than deliberately wasting casts.
      spells.sort(
        (a, b) => state.step(b).utility().compareTo(state.step(a).utility()),
      );
      return spells.first;
    }
    final movement = options
        .where((a) => a.kind == 'move' || a.kind == 'wait')
        .toList();
    movement.sort(
      (a, b) => state.step(b).utility().compareTo(state.step(a).utility()),
    );
    return movement.first;
  }
  Action best = options.first;
  var bestValue = -double.infinity;
  for (final a in options) {
    final after = state.step(a);
    var value = after.utility();
    if ((policy == 'adaptive2' || policy == 'maintain-once2') && !after.ended) {
      value = after
          .actions(kit)
          .map((b) => after.step(b).utility())
          .reduce(math.max);
    }
    if (value > bestValue) {
      bestValue = value;
      best = a;
    }
  }
  return best;
}

Map<String, Object> runTrial(int seed, List<String> kit, String policy) {
  var s = scenario(seed);
  final usage = <String, int>{};
  final trace = <String>[];
  while (!s.ended) {
    final a = select(s, kit, policy);
    usage.update(a.kind, (v) => v + 1, ifAbsent: () => 1);
    trace.add(a.key);
    s = s.step(a);
  }
  return {
    'seed': seed,
    'policy': policy,
    'kit': kit.join('/'),
    'won': s.won,
    'reason': s.won
        ? 'victory'
        : s.hp <= 0
        ? 'defeat'
        : 'horizon',
    'cycles': s.cycle,
    'hp': s.hp,
    'focus': s.focus,
    'damageDealt': s.dealt,
    'damageReceived': s.received,
    'casts': s.casts,
    'interrupts': s.interrupts,
    'triggers': s.triggers,
    'triggerApplications': s.triggerApplications,
    'hazardDamage': s.hazardDamage,
    'doused': s.doused,
    'enemyCasts': s.enemyCasts,
    'collateral': s.collateral,
    'usage': usage,
    'trace': trace,
    'utility': s.utility(),
  };
}

Map<String, Object> experiment() {
  const kits = [
    ['sear', 'impulse', 'aegis'],
    ['sear', 'smoulder', 'cool'],
    ['sear', 'sigil', 'burst'],
  ];
  final trials = <Map<String, Object>>[];
  for (final kit in kits) {
    for (final policy in [
      'idle',
      'move-only',
      'sear-only2',
      'maintain-once2',
      ...kit.map((k) => 'repeat:$k'),
      'greedy1',
      'adaptive2',
    ]) {
      for (var offset = 0; offset < 64; offset++) {
        trials.add(runTrial(10000 + offset, kit, policy));
      }
    }
  }
  final summaries = <String, Map<String, Object>>{};
  for (final t in trials) {
    final key = '${t['kit']}:${t['policy']}';
    final row = summaries.putIfAbsent(
      key,
      () => <String, Object>{
        'n': 0,
        'wins': 0,
        'hp': 0,
        'focus': 0,
        'cycles': 0,
        'casts': 0,
        'interrupts': 0,
        'triggers': 0,
        'hazardDamage': 0,
        'collateral': 0,
        'enemyCasts': 0,
        'doused': 0,
      },
    );
    row['n'] = (row['n'] as int) + 1;
    row['wins'] = (row['wins'] as int) + (t['won'] == true ? 1 : 0);
    for (final field in [
      'hp',
      'focus',
      'cycles',
      'casts',
      'interrupts',
      'triggers',
      'hazardDamage',
      'collateral',
      'enemyCasts',
      'doused',
    ]) {
      row[field] = (row[field] as int) + (t[field] as int);
    }
  }
  return {
    'model': modelVersion,
    'seeds': '10000..10063',
    'horizon': 20,
    'trialCount': trials.length,
    'summaries': summaries,
    'trials': trials,
  };
}

String reportJson(Map<String, Object> report) => jsonEncode(report);
