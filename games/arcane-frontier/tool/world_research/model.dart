// Isolated W2 reference model. No production gameplay imports or authority.
import 'dart:convert';

const worldModelVersion = 'world-w2-2026-09-07-v1';
const factionIds = ['rootbound', 'hearth', 'custodians'];
// These are waypoints inside ONE loaded glasshouse, not separate world sites.
const siteIds = ['entrance', 'valve', 'nursery', 'hearth'];
const waterSlotIds = ['nursery0', 'nursery1', 'hearth0', 'hearth1'];
const modes = ['leftOnly', 'split', 'rightOnly'];
const outcomes = ['restore', 'preserve', 'concord'];
const dryLinks = {
  'entrance': ['valve'],
  'valve': ['entrance', 'nursery', 'hearth'],
  'nursery': ['valve'],
  'hearth': ['valve'],
};
const traitDefinitions = {
  'waterwise': ('skill', 'redirect', 1),
  'patient': ('temperament', 'wait', 0),
  'volatile': ('temperament', 'warn', 0),
  'oathbound': ('loyalty', 'help', 0),
  'mercenary': ('loyalty', 'bargain', 0),
};

String stableJson(Object? value) {
  Object? sort(Object? item) {
    if (item is Map) {
      final keys = item.keys.cast<String>().toList()..sort();
      return {for (final key in keys) key: sort(item[key])};
    }
    if (item is Iterable) {
      return item.map(sort).toList();
    }
    return item;
  }

  return jsonEncode(sort(value));
}

class HistoryEvent {
  const HistoryEvent(this.id, this.kind, this.parents, this.subject);
  final String id, kind, subject;
  final List<String> parents;
  Map<String, Object> toJson() => {
    'id': id,
    'kind': kind,
    'parents': parents,
    'subject': subject,
  };
}

class Trait {
  const Trait(this.id, this.eventId);
  final String id, eventId;
  Map<String, Object> toJson() => {'id': id, 'eventId': eventId};
}

class Inhabitant {
  Inhabitant(
    this.id,
    this.species,
    this.faction,
    this.site, {
    this.focus = 2,
    this.alive = true,
    Map<String, Trait>? traits,
  }) : traits = traits ?? {};
  final String id, species, faction;
  String site;
  int focus;
  bool alive;
  Map<String, Trait> traits;
  Inhabitant copy() => Inhabitant(
    id,
    species,
    faction,
    site,
    focus: focus,
    alive: alive,
    traits: Map.of(traits),
  );
  Map<String, Object> toJson() => {
    'id': id,
    'species': species,
    'faction': faction,
    'site': site,
    'focus': focus,
    'alive': alive,
    'traits': traits.map((k, v) => MapEntry(k, v.toJson())),
  };
}

class Fact {
  const Fact(this.id, this.kind, this.site, this.value, this.witnesses);
  final String id, kind, site, value;
  final List<String> witnesses;
  Map<String, Object> toJson() => {
    'id': id,
    'kind': kind,
    'site': site,
    'value': value,
    'witnesses': witnesses,
  };
}

class Memory {
  const Memory(
    this.factId,
    this.kind,
    this.sourceActor,
    this.rootWitness,
    this.parentKey,
  );
  final String factId, kind, sourceActor, rootWitness;
  final String? parentKey;
  Map<String, Object?> toJson() => {
    'factId': factId,
    'kind': kind,
    'sourceActor': sourceActor,
    'rootWitness': rootWitness,
    'parentKey': parentKey,
  };
}

class WorldAction {
  const WorldAction(this.kind, [this.target = '', this.detail = '']);
  final String kind, target, detail;
  String get key => '$kind:$target:$detail';
}

class Transition {
  const Transition(this.world, this.accepted, this.reason);
  final World world;
  final bool accepted;
  final String reason;
}

class ProposalResult {
  const ProposalResult(
    this.world,
    this.accepted,
    this.reason, {
    this.replay = false,
  });
  final World world;
  final bool accepted, replay;
  final String reason;
}

class World {
  World._(this.seed, this.family);
  factory World.generate(int seed, {int? family}) {
    final f = family ?? seed % 8;
    if (f < 0 || f > 7) {
      throw ArgumentError.value(f, 'family');
    }
    final w = World._(seed, f);
    final split = f & 1 != 0;
    final treaty = f & 2 != 0;
    final raid = f & 4 != 0;
    w.history = [
      const HistoryEvent('h0', 'spring_found', [], 'source'),
      const HistoryEvent('h1', 'channel_built', ['h0'], 'valve'),
      HistoryEvent('h2', split ? 'split_preserved' : 'split_destroyed', [
        'h1',
      ], 'valve'),
      HistoryEvent('h3', treaty ? 'treaty_signed' : 'treaty_absent', [
        'h1',
      ], 'hearth:rootbound'),
      HistoryEvent('h4', raid ? 'oath_broken' : 'oath_kept', [
        'h3',
      ], 'hearth:rootbound'),
      const HistoryEvent('h5', 'water_training', ['h2'], 'sile'),
      HistoryEvent('h6', raid ? 'temper_volatile' : 'temper_patient', [
        'h4',
      ], 'iri'),
      HistoryEvent('h7', treaty ? 'loyal_oath' : 'paid_contract', [
        'h3',
      ], 'bran'),
      HistoryEvent('h8', raid ? 'hearth_dry' : 'nursery_dry', [
        'h2',
        'h4',
      ], raid ? 'hearth' : 'nursery'),
    ];
    w.relations = {
      'hearth:rootbound': raid ? 'hostile' : (treaty ? 'allied' : 'neutral'),
      'custodians:rootbound': 'neutral',
      'custodians:hearth': 'neutral',
    };
    // Seed varies species independently. It cannot change faction relations.
    const species = ['human', 'ceramic-sentinel', 'ash-bark-warden'];
    w.actors = {
      'iri': Inhabitant(
        'iri',
        species[(seed ~/ 8) % 3],
        'rootbound',
        'nursery',
        traits: {
          raid ? 'volatile' : 'patient': Trait(
            raid ? 'volatile' : 'patient',
            'h6',
          ),
        },
      ),
      'bran': Inhabitant(
        'bran',
        species[(seed ~/ 24 + 1) % 3],
        'hearth',
        'hearth',
        traits: {
          treaty ? 'oathbound' : 'mercenary': Trait(
            treaty ? 'oathbound' : 'mercenary',
            'h7',
          ),
        },
      ),
      'sile': Inhabitant(
        'sile',
        species[(seed ~/ 72 + 2) % 3],
        'custodians',
        'valve',
        traits: {'waterwise': const Trait('waterwise', 'h5')},
      ),
    };
    w.mode = w.startingMode;
    w.recordFact('allocation', 'nursery', '${w.allocation.$1}');
    w.recordFact('allocation', 'hearth', '${w.allocation.$2}');
    return w;
  }

  final int seed, family;
  int revision = 0, focus = 3, reward = 0;
  String playerSite = 'entrance', mode = 'rightOnly', phase = 'exploring';
  String? opportunity, completion;
  bool valveAlive = true, splitKnown = false;
  Set<String> frozenSlots = {};
  Map<String, String> slotOccupants = {}; // solid, prop, or actor
  List<HistoryEvent> history = [];
  Map<String, String> relations = {};
  Map<String, Inhabitant> actors = {};
  List<Fact> facts = [];
  Map<String, Memory> memories = {};
  Map<String, String> appliedProposals = {};
  Set<String> completionKeys = {};
  List<String> acceptedActions = [];
  String get problemId => 'supply-dispute:$seed';
  String get completionKey => '$problemId:resolved';
  bool get splitExists => family & 1 != 0;
  String get startingMode => family & 4 != 0 ? 'leftOnly' : 'rightOnly';
  String get historicalMode =>
      startingMode == 'leftOnly' ? 'rightOnly' : 'leftOnly';
  (int, int) get allocation => switch (mode) {
    'leftOnly' => (2, 0),
    'split' => (1, 1),
    _ => (0, 2),
  };
  List<String> slotsFor(String selectedMode) => switch (selectedMode) {
    'leftOnly' => ['nursery0', 'nursery1'],
    'split' => ['nursery0', 'hearth0'],
    _ => ['hearth0', 'hearth1'],
  };
  bool transferOpen(String selectedMode) =>
      !slotsFor(mode).any(frozenSlots.contains) &&
      !slotsFor(selectedMode)
          .any((slot) => ['solid', 'prop'].contains(slotOccupants[slot]));

  String reaction(String actorId, String otherFaction) {
    final actor = actors[actorId];
    if (actor == null || !actor.alive) {
      return 'unavailable';
    }
    final attitude = relation(actor.faction, otherFaction);
    if (attitude == 'hostile') {
      return actor.traits.containsKey('volatile') ? 'warn' : 'refuse';
    }
    if (actor.traits.containsKey('waterwise') && actor.focus > 0) {
      return 'offer_help';
    }
    if (actor.traits.containsKey('oathbound') && attitude == 'allied') {
      return 'offer_pledge';
    }
    if (actor.traits.containsKey('mercenary')) {
      return 'offer_trade';
    }
    return 'explain_need';
  }

  List<String> get physicalOutcomes => [
    'restore',
    'preserve',
    if (splitExists) 'concord',
  ];
  String relation(String a, String b) {
    if (a == b) {
      return 'allied';
    }
    final pair = [a, b]..sort();
    return relations[pair.join(':')] ?? 'neutral';
  }

  World copy() => World._(seed, family)
    ..revision = revision
    ..focus = focus
    ..reward = reward
    ..playerSite = playerSite
    ..mode = mode
    ..phase = phase
    ..opportunity = opportunity
    ..completion = completion
    ..valveAlive = valveAlive
    ..splitKnown = splitKnown
    ..frozenSlots = Set.of(frozenSlots)
    ..slotOccupants = Map.of(slotOccupants)
    ..history = List.of(history)
    ..relations = Map.of(relations)
    ..actors = actors.map((k, v) => MapEntry(k, v.copy()))
    ..facts = List.of(facts)
    ..memories = Map.of(memories)
    ..appliedProposals = Map.of(appliedProposals)
    ..completionKeys = Set.of(completionKeys)
    ..acceptedActions = List.of(acceptedActions);

  Map<String, Object?> toJson() => {
    'version': worldModelVersion,
    'seed': seed,
    'family': family,
    'revision': revision,
    'focus': focus,
    'reward': reward,
    'playerSite': playerSite,
    'mode': mode,
    'startingMode': startingMode,
    'historicalMode': historicalMode,
    'phase': phase,
    'opportunity': opportunity,
    'completion': completion,
    'valveAlive': valveAlive,
    'splitKnown': splitKnown,
    'frozenSlots': frozenSlots.toList()..sort(),
    'slotOccupants': slotOccupants,
    'history': history.map((e) => e.toJson()).toList(),
    'relations': relations,
    'actors': actors.map((k, v) => MapEntry(k, v.toJson())),
    'facts': facts.map((e) => e.toJson()).toList(),
    'memories': memories.map((k, v) => MapEntry(k, v.toJson())),
    'appliedProposals': appliedProposals,
    'completionKeys': completionKeys.toList()..sort(),
    'actions': acceptedActions,
  };
  String get fingerprint => stableJson(toJson());

  String? actorSite(String id) => id == 'player'
      ? playerSite
      : (actors[id]?.alive == true ? actors[id]!.site : null);
  void recordFact(String kind, String site, String value) {
    final witnesses = [
      'player',
      ...actors.keys,
    ].where((id) => actorSite(id) == site).toList()..sort();
    final fact = Fact('f${facts.length}', kind, site, value, witnesses);
    facts.add(fact);
    for (final id in witnesses) {
      memories['$id:${fact.id}'] = Memory(fact.id, 'seen', id, id, null);
    }
  }

  bool outcomeHolds(String outcome) => switch (outcome) {
    'restore' => mode == historicalMode,
    'preserve' => mode == startingMode,
    'concord' => allocation.$1 >= 1 && allocation.$2 >= 1,
    _ => false,
  };

  List<WorldAction> legalPhysicalActions() {
    if (phase == 'exited') {
      return [];
    }
    return [
      for (final next in dryLinks[playerSite]!) WorldAction('move', next),
      if (playerSite == 'entrance') const WorldAction('exit'),
      if (playerSite == 'valve' && valveAlive) ...[
        if (!splitKnown && splitExists) const WorldAction('inspect', 'valve'),
        if (mode != 'leftOnly' && transferOpen('leftOnly'))
          const WorldAction('route', 'leftOnly'),
        if (mode != 'rightOnly' && transferOpen('rightOnly'))
          const WorldAction('route', 'rightOnly'),
        if (splitKnown &&
            splitExists &&
            mode != 'split' &&
            transferOpen('split'))
          const WorldAction('route', 'split'),
      ],
    ];
  }

  Transition apply(WorldAction action) {
    Transition reject(String reason) => Transition(this, false, reason);
    if (phase == 'exited') {
      return reject('session_exited');
    }
    final next = copy();
    switch (action.kind) {
      case 'move':
        if (!dryLinks[playerSite]!.contains(action.target)) {
          return reject('no_dry_link');
        }
        next.playerSite = action.target;
      case 'exit':
        if (playerSite != 'entrance') {
          return reject('not_at_exit');
        }
        next.phase = 'exited';
      case 'inspect':
        if (action.target != 'valve' ||
            playerSite != 'valve' ||
            !valveAlive ||
            !splitExists ||
            splitKnown) {
          return reject('no_new_inscription');
        }
        next.splitKnown = true;
        next.recordFact('inscription', 'valve', 'split_capability');
      case 'route':
      case 'magicRoute':
        final cost = action.kind == 'magicRoute'
            ? (action.target == 'split' ? 2 : 1)
            : 0;
        if (focus < cost ||
            !legalPhysicalActions().any(
              (a) => a.kind == 'route' && a.target == action.target,
            )) {
          return reject('route_prerequisite');
        }
        next.focus -= cost;
        next.mode = action.target;
        next.recordFact('valve_routed', 'valve', action.target);
        next.recordFact('allocation', 'nursery', '${next.allocation.$1}');
        next.recordFact('allocation', 'hearth', '${next.allocation.$2}');
      case 'observe':
        if (action.target != playerSite ||
            !['nursery', 'hearth'].contains(action.target)) {
          return reject('not_visible');
        }
        next.recordFact(
          'allocation',
          action.target,
          '${action.target == 'nursery' ? allocation.$1 : allocation.$2}',
        );
      case 'report':
        final source = memories['player:${action.detail}'];
        if (actors[action.target]?.alive != true ||
            actorSite(action.target) != playerSite ||
            source == null) {
          return reject('report_provenance');
        }
        final key = '${action.target}:${action.detail}';
        if (memories.containsKey(key)) {
          return reject('already_known');
        }
        next.memories[key] = Memory(
          action.detail,
          'reported',
          'player',
          source.rootWitness,
          'player:${action.detail}',
        );
      case 'askHelp':
        final actor = actors[action.target];
        if (actor == null ||
            !actor.alive ||
            actor.site != playerSite ||
            !actor.traits.containsKey('waterwise') ||
            actor.focus < 1 ||
            playerSite != 'valve' ||
            !valveAlive ||
            !['leftOnly', 'rightOnly'].contains(action.detail) ||
            mode == action.detail ||
            !transferOpen(action.detail)) {
          return reject('helper_prerequisite');
        }
        next.actors[action.target]!.focus--;
        next.mode = action.detail;
        next.recordFact('helper_routed', 'valve', action.detail);
        next.recordFact('allocation', 'nursery', '${next.allocation.$1}');
        next.recordFact('allocation', 'hearth', '${next.allocation.$2}');
      case 'complete':
        if (completionKeys.contains(completionKey)) {
          return reject('already_completed');
        }
        if (opportunity == null ||
            !outcomeHolds(action.target) ||
            !physicalOutcomes.contains(action.target)) {
          return reject('outcome_not_met');
        }
        next.completion = action.target;
        next.completionKeys.add(completionKey);
        next.reward++;
        next.phase = 'resolved';
      case 'destroy':
        // Adversarial lifecycle action, not a proposed player control.
        if (action.target == 'valve' && valveAlive) {
          next.valveAlive = false;
        } else if (actors[action.target]?.alive == true) {
          next.actors[action.target]!.alive = false;
        } else {
          return reject('not_alive');
        }
      case 'wait':
        break;
      default:
        return reject('unknown_action');
    }
    next.revision++;
    next.acceptedActions.add(action.key);
    return Transition(next, true, 'applied');
  }

  Map<String, Object?> proposal({
    String id = 'p0',
    String? intent,
    String speaker = 'iri',
    List<Map<String, Object>> traits = const [],
  }) => {
    'id': id,
    'baseRevision': revision,
    'problemId': problemId,
    'speakerId': speaker,
    'objectId': 'valve',
    'sourceEventIds': ['h8'],
    'intent': intent ?? 'restore',
    'traitGrants': traits,
    'label': 'Water for the nursery',
  };

  ProposalResult validateAndCommit(Object? input) {
    ProposalResult reject(String reason) => ProposalResult(this, false, reason);
    const fields = {
      'id',
      'baseRevision',
      'problemId',
      'speakerId',
      'objectId',
      'sourceEventIds',
      'intent',
      'traitGrants',
      'label',
    };
    if (input is! Map<String, Object?> ||
        input.keys.toSet().length != fields.length ||
        !input.keys.toSet().containsAll(fields)) {
      return reject('schema');
    }
    final canonical = stableJson(input);
    if (canonical.length > 8192) {
      return reject('oversize');
    }
    if (input['id'] is! String ||
        !RegExp(r'^p[a-zA-Z0-9_-]{1,48}$').hasMatch(input['id']! as String) ||
        input['baseRevision'] is! int ||
        input['problemId'] is! String ||
        input['speakerId'] is! String ||
        input['objectId'] is! String ||
        input['intent'] is! String ||
        input['label'] is! String ||
        (input['label']! as String).length > 120 ||
        input['sourceEventIds'] is! List ||
        input['traitGrants'] is! List) {
      return reject('schema');
    }
    final id = input['id']! as String;
    if (appliedProposals.containsKey(id)) {
      return appliedProposals[id] == canonical
          ? ProposalResult(this, true, 'replayed', replay: true)
          : reject('id_collision');
    }
    if (input['baseRevision'] != revision) {
      return reject('stale_revision');
    }
    if (phase == 'exited') {
      return reject('session_exited');
    }
    if (input['problemId'] != problemId) {
      return reject('wrong_problem');
    }
    if (completionKeys.contains(completionKey)) {
      return reject('already_completed');
    }
    final speaker = actors[input['speakerId']];
    if (speaker == null || !speaker.alive) {
      return reject('speaker_unavailable');
    }
    if (input['objectId'] != 'valve' || !valveAlive) {
      return reject('object_unavailable');
    }
    final sources = input['sourceEventIds']! as List;
    if (sources.isEmpty ||
        sources.length > 8 ||
        sources.toSet().length != sources.length ||
        sources.any((s) => s is! String || !history.any((e) => e.id == s)) ||
        !sources.contains('h8')) {
      return reject('causal_source');
    }
    if (!physicalOutcomes.contains(input['intent'])) {
      return reject('unattainable_intent');
    }
    if (!reachableOutcomes(this).containsKey(input['intent'])) {
      return reject('unreachable_now');
    }
    final grants = input['traitGrants']! as List;
    if (grants.length > 3) {
      return reject('trait_limit');
    }
    final next = copy();
    for (final grant in grants) {
      if (grant is! Map ||
          grant.length != 3 ||
          !grant.keys.toSet().containsAll({'actorId', 'traitId', 'eventId'}) ||
          grant.values.any((v) => v is! String)) {
        return reject('trait_schema');
      }
      final actor = next.actors[grant['actorId']];
      final definition = traitDefinitions[grant['traitId']];
      final source = history.where((e) => e.id == grant['eventId']).firstOrNull;
      if (actor == null ||
          !actor.alive ||
          definition == null ||
          source == null ||
          source.subject != actor.id ||
          !sources.contains(source.id)) {
        return reject('trait_provenance');
      }
      final allowed = switch (source.kind) {
        'water_training' => 'waterwise',
        'temper_patient' => 'patient',
        'temper_volatile' => 'volatile',
        'loyal_oath' => 'oathbound',
        'paid_contract' => 'mercenary',
        _ => '',
      };
      if (grant['traitId'] != allowed) {
        return reject('trait_source_mismatch');
      }
      if (actor.traits.values.any(
        (t) =>
            t.id != grant['traitId'] &&
            traitDefinitions[t.id]!.$1 == definition.$1,
      )) {
        return reject('contradictory_trait');
      }
      actor.traits[grant['traitId']! as String] = Trait(
        grant['traitId']! as String,
        source.id,
      );
    }
    next.opportunity = input['intent']! as String;
    next.appliedProposals[id] = canonical;
    next.revision++;
    return ProposalResult(next, true, 'committed');
  }

  ProposalResult proposeOrFallback(
    Object? candidate, {
    String id = 'pfallback',
  }) {
    final result = validateAndCommit(candidate);
    if (result.accepted) {
      return result;
    }
    final reachable = reachableOutcomes(this);
    if (completionKeys.contains(completionKey) ||
        phase == 'exited' ||
        !valveAlive ||
        reachable.isEmpty) {
      return result;
    }
    final speaker = actors.values.where((a) => a.alive).firstOrNull;
    if (speaker == null) {
      return result;
    }
    final intent = [
      'restore',
      'preserve',
      'concord',
    ].firstWhere(reachable.containsKey);
    return validateAndCommit(
      proposal(id: id, intent: intent, speaker: speaker.id),
    );
  }

  List<String> invariantViolations() {
    final errors = <String>[];
    if (allocation.$1 < 0 ||
        allocation.$2 < 0 ||
        allocation.$1 + allocation.$2 != 2) {
      errors.add('water_conservation');
    }
    if (focus < 0 ||
        focus > 3 ||
        actors.values.any((a) => a.focus < 0 || a.focus > 2)) {
      errors.add('finite_focus');
    }
    if (reward != completionKeys.length || reward > 1) {
      errors.add('reward_dedupe');
    }
    if (mode == 'split' && !splitExists) {
      errors.add('missing_split_topology');
    }
    final seen = <String>{};
    for (final event in history) {
      if (seen.contains(event.id) ||
          event.parents.any((p) => !seen.contains(p))) {
        errors.add('history_dag');
      }
      seen.add(event.id);
    }
    for (final actor in actors.values) {
      final axes = <String>{};
      for (final trait in actor.traits.values) {
        final axis = traitDefinitions[trait.id]?.$1;
        if (axis == null || !axes.add(axis)) {
          errors.add('trait_conflict');
        }
        if (!history.any(
          (e) => e.id == trait.eventId && e.subject == actor.id,
        )) {
          errors.add('trait_provenance');
        }
      }
    }
    for (final entry in memories.entries) {
      final m = entry.value;
      final owner = entry.key.split(':').first;
      final fact = facts.where((f) => f.id == m.factId).firstOrNull;
      if (fact == null || !fact.witnesses.contains(m.rootWitness)) {
        errors.add('memory_root');
      }
      if (m.kind == 'seen' &&
          (owner != m.rootWitness ||
              fact == null ||
              !fact.witnesses.contains(owner))) {
        errors.add('false_seen');
      }
      if (m.kind == 'reported') {
        final parent = memories[m.parentKey];
        if (parent == null ||
            parent.factId != m.factId ||
            parent.rootWitness != m.rootWitness ||
            m.parentKey != '${m.sourceActor}:${m.factId}') {
          errors.add('report_chain');
        }
      }
    }
    if (relation('custodians', 'rootbound') != 'neutral' ||
        relation('custodians', 'hearth') != 'neutral') {
      errors.add('inherited_war');
    }
    return errors;
  }
}

// Exhaustive finite *physical* graph search; no tiles, hazards or NPC simulation.
Map<String, List<String>> reachableOutcomes(World initial) {
  final queue = <(World, List<String>)>[(initial, [])];
  final seen = <String>{};
  final found = <String, List<String>>{};
  for (var i = 0; i < queue.length; i++) {
    final (world, trace) = queue[i];
    final key =
        '${world.playerSite}:${world.mode}:${world.focus}:'
        '${world.splitKnown}:${world.phase}';
    if (!seen.add(key) || world.phase == 'exited') continue;
    for (final outcome in outcomes) {
      if (world.outcomeHolds(outcome)) found.putIfAbsent(outcome, () => trace);
    }
    for (final action in world.legalPhysicalActions()) {
      final next = world.apply(action);
      if (next.accepted) queue.add((next.world, [...trace, action.key]));
    }
  }
  return found;
}

List<String> dryExitTrace(World world) {
  if (world.phase == 'exited') {
    return [];
  }
  final trace = <String>[];
  var current = world;
  if (current.playerSite != 'entrance' && current.playerSite != 'valve') {
    current = current.apply(const WorldAction('move', 'valve')).world;
    trace.add('move:valve:');
  }
  if (current.playerSite == 'valve') {
    current = current.apply(const WorldAction('move', 'entrance')).world;
    trace.add('move:entrance:');
  }
  final exit = current.apply(const WorldAction('exit'));
  if (!exit.accepted || exit.world.focus != world.focus) {
    return ['FAILED'];
  }
  return [...trace, 'exit::'];
}
