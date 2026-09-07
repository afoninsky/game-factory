import 'model.dart';

WorldAction actionFromKey(String key) {
  final parts = key.split(':');
  return WorldAction(parts[0], parts[1], parts[2]);
}

World follow(World initial, List<String> trace) {
  var world = initial;
  for (final key in trace) {
    final next = world.apply(actionFromKey(key));
    if (!next.accepted) throw StateError('Rejected $key: ${next.reason}');
    world = next.world;
  }
  return world;
}

Map<String, Object?> seedTrial(int seed) {
  final initial = World.generate(seed);
  final available = reachableOutcomes(initial);
  final proposal = initial.proposal(
    intent: initial.splitExists ? 'concord' : 'restore',
  );
  final accepted = initial.validateAndCommit(proposal);
  final runs = <Map<String, Object?>>[];
  for (final outcome in available.keys) {
    var world = follow(accepted.world, available[outcome]!);
    final preComplete = world;
    world = world.apply(WorldAction('complete', outcome)).world;
    final repeated = world.apply(WorldAction('complete', outcome));
    final zero = world.copy()..focus = 0;
    final exitTrace = dryExitTrace(zero);
    final exited = follow(zero, exitTrace);
    runs.add({
      'outcome': outcome,
      'trace': [...available[outcome]!, 'complete:$outcome:'],
      'allocation': [world.allocation.$1, world.allocation.$2],
      'ordinaryFocusSpent': initial.focus - preComplete.focus,
      'reward': world.reward,
      'repeatCompletion': repeated.reason,
      'zeroFocusExit': exited.phase == 'exited' && exited.focus == 0,
      'exitTrace': exitTrace,
      'violations': world.invariantViolations(),
    });
  }
  final zeroInitial = initial.copy()..focus = 0;
  final zeroOutcomes = reachableOutcomes(zeroInitial).keys.toList()..sort();
  // Reject one predefined malformed proposal per seed. This is an adversarial
  // fixture distribution, not the predicted failure rate of a future model.
  final bad = initial.proposal(id: 'pbad');
  final badKind = (seed ~/ 8) % 4;
  switch (badKind) {
    case 0:
      bad['focus'] = 999;
    case 1:
      bad['baseRevision'] = -1;
    case 2:
      bad['sourceEventIds'] = ['invented'];
    case 3:
      bad['speakerId'] = 'missing';
  }
  final rejected = initial.validateAndCommit(bad);
  final fallback = initial.proposeOrFallback(bad);
  final semantic = {
    'outcomes': available.keys.toList()..sort(),
    'relations': initial.relations,
    'traits': initial.actors.map(
      (k, v) => MapEntry(k, v.traits.keys.toList()..sort()),
    ),
    'reactions': {
      for (final actor in initial.actors.keys)
        actor: initial.reaction(actor, 'hearth'),
    },
    'capabilities': ['redirect', if (initial.splitExists) 'inspect_to_split'],
  };
  return {
    'seed': seed,
    'partition': seed < 256 ? 'development' : 'holdout',
    'family': initial.family,
    'historyKinds': initial.history.map((e) => e.kind).toList(),
    'semantic': semantic,
    'initialViolations': initial.invariantViolations(),
    'zeroFocusOutcomes': zeroOutcomes,
    'proposalAccepted': accepted.accepted,
    'candidateRejected': !rejected.accepted,
    'rejectionReason': rejected.reason,
    'rejectionAtomic': rejected.world.fingerprint == initial.fingerprint,
    'fallbackAttempted': true,
    'fallbackAccepted': fallback.accepted,
    'fallbackIntent': fallback.world.opportunity,
    'runs': runs,
  };
}

Map<String, Object?> worldExperiment() {
  final seeds = [
    ...List.generate(256, (i) => i),
    ...List.generate(64, (i) => 4096 + i),
  ];
  final trials = <Map<String, Object?>>[];
  var replayMismatches = 0;
  final rejectionCounts = <String, int>{};
  for (final seed in seeds) {
    final first = seedTrial(seed);
    final repeated = seedTrial(seed);
    if (stableJson(first) != stableJson(repeated)) replayMismatches++;
    trials.add(first);
    final reason = first['rejectionReason']! as String;
    rejectionCounts.update(reason, (v) => v + 1, ifAbsent: () => 1);
  }
  final pairs = <Map<String, Object?>>[];
  for (final seed in [0, 8, 24, 64, 128, 248, 4096, 4152]) {
    for (final bit in [1, 2, 4]) {
      final a = World.generate(seed, family: 0);
      final b = World.generate(seed, family: bit);
      final aEnds = reachableOutcomes(a).keys.toList()..sort();
      final bEnds = reachableOutcomes(b).keys.toList()..sort();
      final traitA = a.actors.map(
        (k, v) => MapEntry(k, v.traits.keys.toList()),
      );
      final traitB = b.actors.map(
        (k, v) => MapEntry(k, v.traits.keys.toList()),
      );
      final differences = <String>[
        if (stableJson(aEnds) != stableJson(bEnds)) 'attainable_outcomes',
        if (stableJson(a.relations) != stableJson(b.relations))
          'faction_relation',
        if (stableJson(traitA) != stableJson(traitB)) 'behavior_trait',
      ];
      pairs.add({
        'seed': seed,
        'familyA': 0,
        'familyB': bit,
        'differingHistory': a.history.indexed
            .where((e) => e.$2.kind != b.history[e.$1].kind)
            .map((e) => e.$2.id)
            .toList(),
        'semanticDifferences': differences,
        'outcomesA': aEnds,
        'outcomesB': bEnds,
        'relationA': a.relation('rootbound', 'hearth'),
        'relationB': b.relation('rootbound', 'hearth'),
        'traitsA': traitA,
        'traitsB': traitB,
        'reactionsA': {
          for (final id in a.actors.keys) id: a.reaction(id, 'hearth'),
        },
        'reactionsB': {
          for (final id in b.actors.keys) id: b.reaction(id, 'hearth'),
        },
      });
    }
  }
  return {
    'modelVersion': worldModelVersion,
    'evidenceLabel': 'tested-finite-reference-model',
    'seedProtocol': {
      'development': '0..255',
      'holdout': '4096..4159',
      'families': 8,
      'developmentPerFamily': 32,
      'holdoutPerFamily': 8,
    },
    'counts': {
      'seeds': seeds.length,
      'sameSeedReplays': seeds.length,
      'replayMismatches': replayMismatches,
      'semanticSignatures': trials
          .map((t) => stableJson(t['semantic']))
          .toSet()
          .length,
      'outcomeRuns': trials.fold<int>(
        0,
        (n, t) => n + (t['runs']! as List).length,
      ),
      'candidateRejected': trials
          .where((t) => t['candidateRejected'] == true)
          .length,
      'fallbackAttempts': trials
          .where((t) => t['fallbackAttempted'] == true)
          .length,
      'fallbackAccepted': trials
          .where((t) => t['fallbackAccepted'] == true)
          .length,
      'pairedWitnesses': pairs.length,
      'pairsWithSemanticDifference': pairs
          .where((p) => (p['semanticDifferences']! as List).isNotEmpty)
          .length,
    },
    'rejectionCounts': rejectionCounts,
    'limitations': [
      'Eight binary probe families, not the three authored W2 histories or 320 distinct mechanics.',
      'Three synthetic test actors; canonical species labels probe faction independence only.',
      'Reduced Focus budgets 3/2 and immediate helper/completion do not emulate the six-actor W2 cycle.',
      'Concord is the reference alias for production share; inspect timing is simplified.',
      'Holdout seeds use the same generator and are not independent human evidence.',
      'Water is a conserved allocation inside one loaded glasshouse; graph reachability does not prove tile navigation.',
      'No hazards, combat, pathfinding, elapsed animation or player enjoyment modeled.',
      'Rejected candidates are deliberately malformed; fallback frequency is synthetic.',
      'No on-device language model, inference latency, actual persistence or renderer tested.',
      'Runtime memory is bounded by the experiment horizon, not yet production eviction.',
    ],
    'pairedWitnesses': pairs,
    'trials': trials,
  };
}

Map<String, Object?> policyTrial(int seed, String policy) {
  var world = World.generate(seed);
  world = world.validateAndCommit(world.proposal()).world;
  final script = switch (policy) {
    'waitOnly' => List.generate(12, (_) => const WorldAction('wait')),
    'directValve' => [
      const WorldAction('move', 'valve'),
      WorldAction('route', world.historicalMode),
      const WorldAction('complete', 'restore'),
    ],
    'evidenceFirst' => [
      const WorldAction('move', 'valve'),
      const WorldAction('move', 'nursery'),
      const WorldAction('observe', 'nursery'),
      const WorldAction('move', 'valve'),
      const WorldAction('move', 'hearth'),
      const WorldAction('observe', 'hearth'),
      const WorldAction('move', 'valve'),
      if (world.splitExists) const WorldAction('inspect', 'valve'),
      WorldAction('route', world.splitExists ? 'split' : world.historicalMode),
      WorldAction('complete', world.splitExists ? 'concord' : 'restore'),
    ],
    'repeatMagicRoute' => [
      const WorldAction('move', 'valve'),
      WorldAction('magicRoute', world.historicalMode),
      WorldAction('magicRoute', world.startingMode),
      WorldAction('magicRoute', world.historicalMode),
      WorldAction('magicRoute', world.startingMode),
      const WorldAction('complete', 'restore'),
    ],
    _ => throw ArgumentError.value(policy),
  };
  final trace = <Map<String, Object>>[];
  var rejected = 0;
  for (final action in script) {
    final result = world.apply(action);
    trace.add({
      'action': action.key,
      'accepted': result.accepted,
      'reason': result.reason,
    });
    if (!result.accepted) rejected++;
    world = result.world;
  }
  final observed = <String>{};
  for (final memory in world.memories.entries.where(
    (e) => e.key.startsWith('player:'),
  )) {
    final fact = world.facts.firstWhere((f) => f.id == memory.value.factId);
    if (fact.kind == 'allocation') observed.add(fact.site);
  }
  return {
    'seed': seed,
    'family': world.family,
    'policy': policy,
    'completion': world.completion,
    'reward': world.reward,
    'nurseryDemandMet': world.allocation.$1 >= 1,
    'hearthDemandMet': world.allocation.$2 >= 1,
    'focusRemaining': world.focus,
    'acceptedActions': world.revision - 1,
    'rejectedActions': rejected,
    'observedBasinCount': observed.length,
    'memoryProvenanceViolations': world
        .invariantViolations()
        .where(
          (e) =>
              e.contains('memory') ||
              e.contains('seen') ||
              e.contains('report'),
        )
        .toList(),
    'trace': trace,
  };
}

Map<String, Object?> policyExperiment() {
  const policies = [
    'waitOnly',
    'directValve',
    'evidenceFirst',
    'repeatMagicRoute',
  ];
  final trials = [
    for (var seed = 4096; seed < 4160; seed++)
      for (final policy in policies) policyTrial(seed, policy),
  ];
  final totals = <String, Object>{};
  for (final policy in policies) {
    final selected = trials.where((t) => t['policy'] == policy).toList();
    totals[policy] = {
      'trials': selected.length,
      'completions': selected.where((t) => t['completion'] != null).length,
      'bothDemandsMet': selected
          .where(
            (t) =>
                t['nurseryDemandMet'] == true && t['hearthDemandMet'] == true,
          )
          .length,
      'nurseryMet': selected.where((t) => t['nurseryDemandMet'] == true).length,
      'hearthMet': selected.where((t) => t['hearthDemandMet'] == true).length,
      'totalFocusSpent': selected.fold<int>(
        0,
        (n, t) => n + 3 - (t['focusRemaining']! as int),
      ),
      'observedBothBasins': selected
          .where((t) => t['observedBasinCount'] == 2)
          .length,
      'rejectedActions': selected.fold<int>(
        0,
        (n, t) => n + (t['rejectedActions']! as int),
      ),
    };
  }
  return {
    'modelVersion': worldModelVersion,
    'protocol':
        'Four fixed scripts, same 64 holdout seeds, at most 12 actions.',
    'interpretation':
        'State and provenance comparison only. Magic routing is a '
        'resource-use control, not an offense or combat proxy. Direct intervention '
        'can resolve the nursery objective without observing the harmed hearth; '
        'evidence-first can choose concord only when split hardware exists. '
        'No policy learns and no player preference or fun claim follows.',
    'excluded': [
      'combat',
      'eight-way geometry',
      'tile pathfinding',
      'rendering',
      'real inference',
      'human strategy',
      'replay enjoyment',
    ],
    'totals': totals,
    'trials': trials,
  };
}
