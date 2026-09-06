import 'dart:convert';

import 'package:arcane_frontier/game/content_catalog.dart';
import 'package:arcane_frontier/game/laboratory.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

const _heat = Spell(Magic.heat, Form.touch);
const _cold = Spell(Magic.cold, Form.touch);
const _force = Spell(Magic.force, Form.touch);
const _north = Intent(ActionKind.move, direction: Direction.north);
const _wait = Intent.wait();
const _horizon = 12;

// Prescribed, bounded agent simulations, not optimal play or player evidence.
// Every policy shares this arena and full production health/focus/spell costs.
LabState _arena(Behavior monster) {
  final tiles = <Cell, Terrain>{
    for (var y = -3; y <= 1; y++)
      for (var x = -2; x <= 4; x++) Cell(x, y): Terrain.ground,
    const Cell(0, -1): Terrain.water,
    const Cell(2, 0): Terrain.water,
  };
  return LabState(
    fixture: 'training-annex',
    rulesVersion: orderedRulesVersion,
    runId: 'ordered-policy-${monster.name}',
    tiles: tiles,
    actors: chooseIntents({
      'hero': Actor(
        id: 'hero',
        cell: const Cell(0, 0),
        hp: 6,
        behavior: Behavior.hero,
      ),
      'monster': monster.definition!.materialize(
        'monster',
        const Cell(1, 0),
        'policy-arena',
      ),
    }, tiles),
    entrance: const Cell(0, 0),
    sampleOrigin: const Cell(4, -3),
    prepared: const [_heat, _cold, _force],
  );
}

const _prefixes = <String, List<Intent>>{
  'repeated-heat': [],
  'retreat-heat': [_north],
  'force-terrain': [
    Intent(ActionKind.cast, spell: _force, direction: Direction.east),
    _wait,
    _wait,
  ],
  'cold-route': [
    Intent(ActionKind.cast, spell: _cold, direction: Direction.north),
    _north,
  ],
};

Map<String, Object?> _run(
  Behavior monster,
  String policy, {
  bool reload = false,
}) {
  var state = _arena(monster);
  final trace = <Map<String, Object?>>[];
  String? rejection;
  while (state.step < _horizon &&
      state.hero.hp > 0 &&
      state.actors.containsKey('monster')) {
    final prefix = _prefixes[policy]!;
    var action = _wait;
    if (state.step < prefix.length) {
      action = prefix[state.step];
    } else {
      // All four policies use the same continuation: Heat a reachable target;
      // otherwise hold position. Record that limitation rather than inventing
      // a successful rescue path or spending focus on an empty target.
      for (final direction in Direction.values) {
        if (footprint(
          state,
          _heat,
          direction,
        ).contains(state.actors['monster']!.cell)) {
          action = Intent(ActionKind.cast, spell: _heat, direction: direction);
          break;
        }
      }
    }
    final before = state.encode();
    final result = resolve(state, action, actionId: state.actionId);
    expect(
      state.encode(),
      before,
      reason: 'Each cycle is atomic and immutable',
    );
    trace.add({
      'action': action.toJson(),
      'accepted': result.accepted,
      if (result.error != null) 'error': result.error,
      'cycle': result.state.step,
      'heroCell': result.state.hero.cell.toJson(),
      'hp': result.state.hero.hp,
      'focus': result.state.focus,
      'monsterCell': result.state.actors['monster']?.cell.toJson(),
      'monsterHp': result.state.actors['monster']?.hp ?? 0,
      'nextMonsterIntent': result.state.actors['monster']?.intent.toJson(),
    });
    if (!result.accepted) {
      rejection = result.error;
      break;
    }
    expect(result.state.step, state.step + 1);
    expect(result.state.revision, state.revision + 1);
    expect(result.state.focus, state.focus - (action.spell?.cost ?? 0));
    state = reload ? LabState.decode(result.state.encode()) : result.state;
  }
  return {
    'evidence': 'bounded-agent-simulation',
    'monster': monster.definition!.name,
    'initialMonsterHp': monster.definition!.health,
    'policy': policy,
    'fixture':
        'hero(0,0); monster(1,0); water(0,-1),(2,0); ground[-2..4,-3..1]',
    'prepared': state.prepared.map((spell) => spell.key).toList(),
    'horizon': _horizon,
    'cycles': state.step,
    'focusSpent': 12 - state.focus,
    'hpLost': 6 - state.hero.hp,
    'remainingHp': state.hero.hp,
    'monsterHp': state.actors['monster']?.hp ?? 0,
    'outcome': state.hero.hp == 0
        ? 'hero-defeat'
        : !state.actors.containsKey('monster')
        ? 'monster-defeated'
        : rejection != null
        ? 'action-rejected'
        : 'horizon-unfinished',
    'trace': trace,
    'finalState': state.encode(),
  };
}

void main() {
  for (final monster in [
    Behavior.pursuer,
    Behavior.charger,
    Behavior.sentinel,
  ]) {
    for (final policy in _prefixes.keys) {
      test('ordered policy ${monster.name}: $policy', () {
        final receipt = _run(monster, policy);
        expect(
          _run(monster, policy, reload: true),
          receipt,
          reason: 'Reload at every boundary must preserve the entire trace',
        );
        // Retain compact exact-action evidence in the shared Kubernetes log.
        final logReceipt = Map<String, Object?>.of(receipt)
          ..remove('finalState');
        debugPrintSynchronously(
          'ORDERED_POLICY ${jsonEncode(logReceipt)}',
          wrapWidth: 100000,
        );
      });
    }
  }
}
