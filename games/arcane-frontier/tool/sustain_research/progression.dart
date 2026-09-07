// Isolated progression experiment; event admission is supplied by the fixture,
// not proof that the production world emits truthful research evidence.
import 'dart:convert';
import 'dart:math' as math;

enum ResearchKind {
  seen,
  understood,
  problemResolved,
  problemEvidence,
  noReward,
}

class ProgressionSchedule {
  const ProgressionSchedule(
    this.id,
    this.thresholds, {
    this.seenXp = 0,
    this.understoodXp = 1,
    this.problemXp = 3,
    this.version = 1,
  });

  final String id;
  final List<int> thresholds;
  final int seenXp, understoodXp, problemXp, version;

  int level(int xp) => thresholds.where((threshold) => xp >= threshold).length;

  Map<String, Object> toJson() => {
    'id': id,
    'thresholds': thresholds,
    'seenXp': seenXp,
    'understoodXp': understoodXp,
    'problemXp': problemXp,
    'version': version,
  };

  factory ProgressionSchedule.fromJson(Map<String, dynamic> json) {
    final thresholds = List<int>.from(json['thresholds'] as List);
    if (thresholds.isEmpty || thresholds.first != 0) {
      throw const FormatException('Missing initial level');
    }
    for (var i = 1; i < thresholds.length; i++) {
      if (thresholds[i] <= thresholds[i - 1]) {
        throw const FormatException('Non-increasing levels');
      }
    }
    final schedule = ProgressionSchedule(
      json['id'] as String,
      List.unmodifiable(thresholds),
      seenXp: json['seenXp'] as int,
      understoodXp: json['understoodXp'] as int,
      problemXp: json['problemXp'] as int,
      version: json['version'] as int,
    );
    if (schedule.seenXp < 0 ||
        schedule.understoodXp < 0 ||
        schedule.problemXp < 0 ||
        schedule.version < 1) {
      throw const FormatException('Invalid progression rules');
    }
    return schedule;
  }
}

const currentSchedule = ProgressionSchedule('b1-current', [0, 6, 15, 27]);
const frequentSchedule = ProgressionSchedule('earlier-milestones', [
  0,
  3,
  7,
  12,
]);
const stagedSchedule = ProgressionSchedule('staged-observation', [
  0,
  4,
  10,
  18,
], seenXp: 1);
const progressionSchedules = [
  currentSchedule,
  frequentSchedule,
  stagedSchedule,
];

class ProgressionContent {
  const ProgressionContent({
    required this.id,
    required this.laws,
    required this.problems,
    required this.guaranteedLawCount,
  });

  final String id;
  final Set<String> laws, problems;
  final int guaranteedLawCount;

  int budget(ProgressionSchedule schedule, {bool guaranteed = true}) =>
      (guaranteed ? guaranteedLawCount : laws.length) *
          (schedule.seenXp + schedule.understoodXp) +
      problems.length * schedule.problemXp;

  Map<String, Object> toJson() => {
    'id': id,
    'laws': laws.toList()..sort(),
    'problems': problems.toList()..sort(),
    'guaranteedLawCount': guaranteedLawCount,
  };

  factory ProgressionContent.fromJson(Map<String, dynamic> json) {
    final result = ProgressionContent(
      id: json['id'] as String,
      laws: Set.unmodifiable(List<String>.from(json['laws'] as List)),
      problems: Set.unmodifiable(List<String>.from(json['problems'] as List)),
      guaranteedLawCount: json['guaranteedLawCount'] as int,
    );
    if (result.guaranteedLawCount < 0 ||
        result.guaranteedLawCount > result.laws.length) {
      throw const FormatException('Invalid content budget');
    }
    return result;
  }
}

// W2 names two world problems and these two alternative Atlas contrasts. One
// contrast is required; both being available in one seed is not yet proven.
const pilotContent = ProgressionContent(
  id: 'w2-two-sites-proposed-award-ledger-v1',
  laws: {'force.landing', 'heat.body'},
  problems: {'whose-spring', 'unfinished-atlas'},
  guaranteedLawCount: 1,
);

class ResearchEvent {
  const ResearchEvent({
    required this.worldId,
    required this.eventId,
    required this.kind,
    required this.groupId,
    required this.turn,
    this.provenance = 'committed-fixture-event',
    this.informative = true,
    this.playerKnows = true,
    this.verified = true,
    this.outcomeHolds = true,
    this.committed = true,
    this.training = false,
    this.worldChanged = false,
    this.appliedLaws = const {},
    this.actorId = '',
    this.contentRevision = 1,
    this.resolution = '',
  });

  final String worldId, eventId, groupId, provenance, actorId, resolution;
  final ResearchKind kind;
  final int turn, contentRevision;
  final bool informative, playerKnows, verified, outcomeHolds;
  final bool committed, training, worldChanged;
  final Set<String> appliedLaws;

  Map<String, Object> toJson() => {
    'worldId': worldId,
    'eventId': eventId,
    'kind': kind.name,
    'groupId': groupId,
    'turn': turn,
    'provenance': provenance,
    'informative': informative,
    'playerKnows': playerKnows,
    'verified': verified,
    'outcomeHolds': outcomeHolds,
    'committed': committed,
    'training': training,
    'worldChanged': worldChanged,
    'appliedLaws': appliedLaws.toList()..sort(),
    'actorId': actorId,
    'contentRevision': contentRevision,
    'resolution': resolution,
  };
}

class AwardReceipt {
  const AwardReceipt({
    required this.awardId,
    required this.amount,
    required this.scheduleId,
    required this.scheduleVersion,
    required this.eventId,
    required this.provenance,
    required this.turn,
  });

  final String awardId, scheduleId, eventId, provenance;
  final int amount, scheduleVersion, turn;

  Map<String, Object> toJson() => {
    'awardId': awardId,
    'amount': amount,
    'scheduleId': scheduleId,
    'scheduleVersion': scheduleVersion,
    'eventId': eventId,
    'provenance': provenance,
    'turn': turn,
  };

  factory AwardReceipt.fromJson(Map<String, dynamic> json) => AwardReceipt(
    awardId: json['awardId'] as String,
    amount: json['amount'] as int,
    scheduleId: json['scheduleId'] as String,
    scheduleVersion: json['scheduleVersion'] as int,
    eventId: json['eventId'] as String,
    provenance: json['provenance'] as String,
    turn: json['turn'] as int,
  );
}

class ProgressionResult {
  const ProgressionResult(
    this.state, {
    this.feedback = const [],
    this.xpGained = 0,
    this.accepted = true,
    this.reason = '',
  });

  final ProgressionState state;
  final List<String> feedback;
  final int xpGained;
  final bool accepted;
  final String reason;
}

class ProgressionState {
  ProgressionState({
    required this.worldId,
    required ProgressionSchedule schedule,
    ProgressionContent content = pilotContent,
  }) : schedule = ProgressionSchedule.fromJson(schedule.toJson()),
       content = ProgressionContent.fromJson(content.toJson());

  final String worldId;
  final ProgressionSchedule schedule;
  final ProgressionContent content;
  final Map<String, int> knowledge = {};
  final Set<String> resolvedProblems = {};
  final Set<String> knownOutcomes = {};
  final Set<String> applied = {};
  final Map<String, Set<String>> applicationEvidence = {};
  final Map<String, AwardReceipt> awards = {};
  final Map<String, String> processedEvents = {};
  int turn = 0;

  int get xp => awards.values.fold(0, (sum, award) => sum + award.amount);
  int get exposedLevelCap => schedule.level(content.budget(schedule));
  int get level => math.min(schedule.level(xp), exposedLevelCap);

  ProgressionResult apply(ResearchEvent event) {
    ProgressionResult reject(String reason) =>
        ProgressionResult(this, accepted: false, reason: reason);
    if (event.worldId != worldId) return reject('wrong-world');
    if (event.eventId.isEmpty || event.provenance.isEmpty || event.turn < 0) {
      return reject('missing-provenance');
    }
    final fingerprint = jsonEncode(event.toJson());
    final prior = processedEvents[event.eventId];
    if (prior != null) {
      return prior == fingerprint
          ? ProgressionResult(this, reason: 'replay')
          : reject('event-id-collision');
    }
    if (!event.committed) return reject('uncommitted-event');
    if (event.turn < turn) return reject('stale-event');
    if ((event.kind == ResearchKind.seen ||
            event.kind == ResearchKind.understood) &&
        !content.laws.contains(event.groupId)) {
      return reject('unadmitted-law');
    }
    if ((event.kind == ResearchKind.problemResolved ||
            event.kind == ResearchKind.problemEvidence) &&
        !content.problems.contains(event.groupId)) {
      return reject('unadmitted-problem');
    }
    if (!event.appliedLaws.every(content.laws.contains)) {
      return reject('unadmitted-application');
    }
    final next = ProgressionState.decode(encode(), expectedWorldId: worldId);
    next.turn = event.turn;
    next.processedEvents[event.eventId] = fingerprint;
    final feedback = <String>[];
    final previousXp = xp;

    void award(String id, int amount) {
      if (amount == 0 || next.awards.containsKey(id)) return;
      next.awards[id] = AwardReceipt(
        awardId: id,
        amount: amount,
        scheduleId: schedule.id,
        scheduleVersion: schedule.version,
        eventId: event.eventId,
        provenance: event.provenance,
        turn: event.turn,
      );
    }

    if (!event.training) {
      if ((event.kind == ResearchKind.seen ||
              event.kind == ResearchKind.understood) &&
          event.playerKnows &&
          event.informative &&
          event.verified) {
        final previous = next.knowledge[event.groupId] ?? 0;
        final stage = event.kind == ResearchKind.understood ? 2 : 1;
        if (previous == 0) {
          feedback.add('seen:${event.groupId}');
          award('law:${event.groupId}:seen', schedule.seenXp);
        }
        if (stage == 2 && previous < 2) {
          feedback.add('understood:${event.groupId}');
          award('law:${event.groupId}:understood', schedule.understoodXp);
        }
        next.knowledge[event.groupId] = math.max(previous, stage);
      }
      if (event.kind == ResearchKind.problemResolved &&
          event.outcomeHolds &&
          event.verified) {
        // W2 settlement is a historical terminal fact. A later failed attempt
        // or valve reversal does not erase the original completed chronicle.
        next.resolvedProblems.add(event.groupId);
        next.applicationEvidence
            .putIfAbsent(event.groupId, () => {})
            .addAll(event.appliedLaws);
        if (event.playerKnows) next.knownOutcomes.add(event.groupId);
      }
      if (event.kind == ResearchKind.problemEvidence &&
          event.playerKnows &&
          event.verified &&
          event.informative) {
        next.knownOutcomes.add(event.groupId);
        next.applicationEvidence
            .putIfAbsent(event.groupId, () => {})
            .addAll(event.appliedLaws);
      }
      if ((event.kind == ResearchKind.problemResolved ||
              event.kind == ResearchKind.problemEvidence) &&
          next.resolvedProblems.contains(event.groupId) &&
          next.knownOutcomes.contains(event.groupId) &&
          !next.awards.containsKey('problem:${event.groupId}')) {
        award('problem:${event.groupId}', schedule.problemXp);
        feedback.add('resolved:${event.groupId}');
      }
      // Earlier valid applications become understood without repeating the
      // action or paying another problem reward.
      for (final problem in next.resolvedProblems.intersection(
        next.knownOutcomes,
      )) {
        for (final law in next.applicationEvidence[problem] ?? <String>{}) {
          if ((next.knowledge[law] ?? 0) == 2 && next.applied.add(law)) {
            feedback.add('applied:$law');
          }
        }
      }
      if (event.kind == ResearchKind.noReward && event.worldChanged) {
        feedback.add('world-progress:no-new-research');
      }
    }
    if (next.level > level) feedback.add('level:${next.level}');
    return ProgressionResult(
      next,
      feedback: List.unmodifiable(feedback),
      xpGained: next.xp - previousXp,
    );
  }

  String encode() => jsonEncode({
    'version': 1,
    'worldId': worldId,
    'schedule': schedule.toJson(),
    'content': content.toJson(),
    'knowledge': knowledge,
    'resolvedProblems': resolvedProblems.toList()..sort(),
    'knownOutcomes': knownOutcomes.toList()..sort(),
    'applied': applied.toList()..sort(),
    'applicationEvidence': {
      for (final entry in applicationEvidence.entries)
        entry.key: entry.value.toList()..sort(),
    },
    'awards': [for (final award in awards.values) award.toJson()],
    'processedEvents': processedEvents,
    'turn': turn,
  });

  factory ProgressionState.decode(
    String source, {
    required String expectedWorldId,
  }) {
    final json = jsonDecode(source) as Map<String, dynamic>;
    if (json['version'] != 1 || json['worldId'] != expectedWorldId) {
      throw const FormatException('Wrong world or save version');
    }
    final state = ProgressionState(
      worldId: expectedWorldId,
      schedule: ProgressionSchedule.fromJson(
        json['schedule'] as Map<String, dynamic>,
      ),
      content: ProgressionContent.fromJson(
        json['content'] as Map<String, dynamic>,
      ),
    );
    state.knowledge.addAll(Map<String, int>.from(json['knowledge'] as Map));
    state.resolvedProblems.addAll(
      List<String>.from(json['resolvedProblems'] as List),
    );
    state.knownOutcomes.addAll(
      List<String>.from(json['knownOutcomes'] as List),
    );
    state.applied.addAll(List<String>.from(json['applied'] as List));
    for (final entry
        in (json['applicationEvidence'] as Map<String, dynamic>).entries) {
      state.applicationEvidence[entry.key] = Set<String>.from(
        entry.value as List,
      );
    }
    state.processedEvents.addAll(
      Map<String, String>.from(json['processedEvents'] as Map),
    );
    state.turn = json['turn'] as int;
    for (final value in json['awards'] as List) {
      final award = AwardReceipt.fromJson(value as Map<String, dynamic>);
      final validIds = {
        for (final law in state.content.laws) ...[
          'law:$law:seen',
          'law:$law:understood',
        ],
        for (final problem in state.content.problems) 'problem:$problem',
      };
      final expectedAmount = award.awardId.startsWith('problem:')
          ? state.schedule.problemXp
          : award.awardId.endsWith(':seen')
          ? state.schedule.seenXp
          : state.schedule.understoodXp;
      final sourceFingerprint = state.processedEvents[award.eventId];
      final sourceEvent = sourceFingerprint == null
          ? <String, dynamic>{}
          : jsonDecode(sourceFingerprint) as Map<String, dynamic>;
      final sourceGroup = sourceEvent['groupId'];
      final sourceKind = sourceEvent['kind'];
      final sourceMatches = award.awardId.startsWith('problem:')
          ? award.awardId == 'problem:$sourceGroup' &&
                (sourceKind == ResearchKind.problemResolved.name ||
                    sourceKind == ResearchKind.problemEvidence.name) &&
                state.resolvedProblems.contains(sourceGroup) &&
                state.knownOutcomes.contains(sourceGroup)
          : (award.awardId == 'law:$sourceGroup:seen' &&
                    (sourceKind == ResearchKind.seen.name ||
                        sourceKind == ResearchKind.understood.name)) ||
                (award.awardId == 'law:$sourceGroup:understood' &&
                    sourceKind == ResearchKind.understood.name);
      if (!validIds.contains(award.awardId) ||
          award.amount != expectedAmount ||
          award.amount <= 0 ||
          award.scheduleId != state.schedule.id ||
          award.scheduleVersion != state.schedule.version ||
          award.provenance.isEmpty ||
          !sourceMatches ||
          sourceEvent['worldId'] != expectedWorldId ||
          sourceEvent['eventId'] != award.eventId ||
          sourceEvent['provenance'] != award.provenance ||
          sourceEvent['turn'] != award.turn ||
          sourceEvent['committed'] != true ||
          sourceEvent['training'] != false ||
          sourceEvent['verified'] != true ||
          (award.awardId.startsWith('law:') &&
              (sourceEvent['informative'] != true ||
                  sourceEvent['playerKnows'] != true)) ||
          (sourceKind == ResearchKind.problemResolved.name &&
              sourceEvent['outcomeHolds'] != true) ||
          (sourceKind == ResearchKind.problemEvidence.name &&
              (sourceEvent['informative'] != true ||
                  sourceEvent['playerKnows'] != true)) ||
          award.turn > state.turn ||
          !state.processedEvents.containsKey(award.eventId) ||
          state.awards.containsKey(award.awardId)) {
        throw const FormatException('Invalid award receipt');
      }
      state.awards[award.awardId] = award;
    }
    if (state.turn < 0 ||
        state.knowledge.entries.any(
          (entry) =>
              !state.content.laws.contains(entry.key) ||
              entry.value < 1 ||
              entry.value > 2,
        ) ||
        !state.resolvedProblems.every(state.content.problems.contains) ||
        !state.knownOutcomes.every(state.content.problems.contains) ||
        state.applicationEvidence.entries.any(
          (entry) =>
              !state.content.problems.contains(entry.key) ||
              !entry.value.every(state.content.laws.contains),
        ) ||
        !state.applied.every((law) => state.knowledge[law] == 2)) {
      throw const FormatException('Invalid research state');
    }
    return state;
  }
}

class EventTape {
  const EventTape(this.id, this.events, this.assumptions);
  final String id, assumptions;
  final List<ResearchEvent> events;
}

List<EventTape> representativeTapes() {
  ResearchEvent event(
    int turn,
    ResearchKind kind,
    String group, {
    bool knows = true,
    bool verified = true,
    bool changed = false,
    String resolution = '',
    Set<String> applied = const {},
  }) => ResearchEvent(
    worldId: 'pilot',
    eventId: 'event-$turn',
    kind: kind,
    groupId: group,
    turn: turn,
    playerKnows: knows,
    verified: verified,
    worldChanged: changed,
    resolution: resolution,
    appliedLaws: applied,
  );

  final common = [
    event(2, ResearchKind.seen, 'force.landing'),
    event(5, ResearchKind.understood, 'force.landing'),
  ];
  return [
    for (final route in ['combat', 'noncombat'])
      EventTape(
        'guaranteed-$route',
        [
          ...common,
          event(8, ResearchKind.noReward, '', changed: true),
          event(13, ResearchKind.noReward, '', changed: true),
          event(
            18,
            ResearchKind.problemResolved,
            'whose-spring',
            resolution: route,
          ),
          event(23, ResearchKind.noReward, '', changed: true),
          event(
            31,
            ResearchKind.problemResolved,
            'unfinished-atlas',
            resolution: route,
            applied: {'force.landing'},
          ),
        ],
        'Same semantic work and authored turns, differing solution label; '
            'one guaranteed Atlas contrast and both W2 problems. Turns are '
            'representative exposures, not measured player pacing.',
      ),
    EventTape(
      'optional-second-contrast',
      [
        ...common,
        event(10, ResearchKind.seen, 'heat.body'),
        event(12, ResearchKind.understood, 'heat.body'),
        event(18, ResearchKind.problemResolved, 'whose-spring'),
        event(
          31,
          ResearchKind.problemResolved,
          'unfinished-atlas',
          applied: {'force.landing', 'heat.body'},
        ),
      ],
      'Upper content envelope only: second contrast availability must be '
          'verified in an admitted pack; it never raises the guaranteed cap.',
    ),
    EventTape('autonomous-late-evidence', [
      event(4, ResearchKind.problemResolved, 'whose-spring', knows: false),
      event(7, ResearchKind.problemEvidence, 'whose-spring', verified: false),
      event(11, ResearchKind.problemEvidence, 'whose-spring'),
      event(15, ResearchKind.problemEvidence, 'whose-spring'),
    ], 'An unseen valid outcome, rumor, verified report and duplicate report.'),
  ];
}

Map<String, Object?> replayTape(
  ProgressionSchedule schedule,
  EventTape tape, {
  bool reloadEachEvent = false,
}) {
  var state = ProgressionState(worldId: 'pilot', schedule: schedule);
  final trace = <Map<String, Object?>>[];
  final feedbackTurns = <int>[];
  final xpTurns = <int>[];
  final levelTurns = <int>[];
  for (final event in tape.events) {
    final oldLevel = state.level;
    final result = state.apply(event);
    if (!result.accepted) throw StateError(result.reason);
    state = result.state;
    if (result.feedback.isNotEmpty) feedbackTurns.add(event.turn);
    if (result.xpGained > 0) xpTurns.add(event.turn);
    if (state.level > oldLevel) levelTurns.add(event.turn);
    trace.add({
      'turn': event.turn,
      'kind': event.kind.name,
      'group': event.groupId,
      'feedback': result.feedback,
      'xpGained': result.xpGained,
      'xp': state.xp,
      'level': state.level,
    });
    if (reloadEachEvent) {
      state = ProgressionState.decode(state.encode(), expectedWorldId: 'pilot');
    }
  }
  int maximumGap(List<int> turns) {
    var previous = 0, maximum = 0;
    for (final turn in turns) {
      maximum = math.max(maximum, turn - previous);
      previous = turn;
    }
    return math.max(maximum, tape.events.last.turn - previous);
  }

  return {
    'schedule': schedule.id,
    'tape': tape.id,
    'assumptions': tape.assumptions,
    'finalXp': state.xp,
    'level': state.level,
    'exposedLevelCap': state.exposedLevelCap,
    'firstFeedbackTurn': feedbackTurns.firstOrNull,
    'firstXpTurn': xpTurns.firstOrNull,
    'levelUpTurns': levelTurns,
    'maxFeedbackGapTurns': maximumGap(feedbackTurns),
    'maxXpGapTurns': maximumGap(xpTurns),
    'trace': trace,
    'save': state.encode(),
  };
}

enum DevelopmentChoice { vitality, capacity }

class CharacterSheet {
  CharacterSheet({
    this.level = 1,
    this.hp = 6,
    this.focus = 12,
    this.capacityPerPoint = 1,
    List<DevelopmentChoice> allocations = const [],
  }) : allocations = List.unmodifiable(allocations) {
    if (level < 1 ||
        level > 4 ||
        (capacityPerPoint != 1 && capacityPerPoint != 2)) {
      throw ArgumentError('Outside pilot character rules');
    }
    if (allocations.length > level - 1 ||
        vitalityPoints > 2 ||
        capacityPoints > 2 ||
        hp < 0 ||
        hp > maxHp ||
        focus < 0 ||
        focus > capacity) {
      throw ArgumentError('Invalid character allocation/resources');
    }
  }

  final int level, hp, focus, capacityPerPoint;
  final List<DevelopmentChoice> allocations;
  int get vitalityPoints => allocations
      .where((choice) => choice == DevelopmentChoice.vitality)
      .length;
  int get capacityPoints => allocations
      .where((choice) => choice == DevelopmentChoice.capacity)
      .length;
  int get maxHp => 6 + vitalityPoints;
  int get capacity => 12 + capacityPoints * capacityPerPoint;

  CharacterSheet reallocate(
    List<DevelopmentChoice> choices, {
    required bool atRefuge,
  }) {
    if (!atRefuge) throw StateError('Refuge required');
    final maxima = CharacterSheet(
      level: level,
      hp: 0,
      focus: 0,
      capacityPerPoint: capacityPerPoint,
      allocations: choices,
    );
    return CharacterSheet(
      level: level,
      hp: math.min(hp, maxima.maxHp),
      focus: math.min(focus, maxima.capacity),
      capacityPerPoint: capacityPerPoint,
      allocations: choices,
    );
  }
}

// Finite deterministic exposure probes, not arena simulations. Each action has
// a predeclared paid cost/deadline; no regeneration or damage is invented here.
Map<String, Object> resourceWindow(
  int capacity,
  List<int> costs,
  int deadline,
) {
  var focus = capacity, turns = 0, channels = 0, completed = 0;
  for (final cost in costs) {
    if (cost < 1 || cost > capacity) throw ArgumentError('Impossible cost');
    while (focus < cost && turns < deadline) {
      focus = math.min(capacity, focus + 4);
      channels++;
      turns++;
    }
    if (turns == deadline) break;
    focus -= cost;
    turns++;
    completed++;
  }
  return {
    'capacity': capacity,
    'costs': costs,
    'deadline': deadline,
    'completed': completed,
    'success': completed == costs.length,
    'turns': turns,
    'channels': channels,
    'remainingFocus': focus,
  };
}

Map<String, Object> injuryWindow(int hp, List<int> incoming) {
  var remaining = hp, survivedOpportunities = 0;
  for (final damage in incoming) {
    remaining = math.max(0, remaining - damage);
    if (remaining == 0) break;
    survivedOpportunities++;
  }
  return {
    'hp': hp,
    'incoming': incoming,
    'survivedOpportunities': survivedOpportunities,
    'survived': remaining > 0,
    'remainingHp': remaining,
  };
}

Map<String, Object> patternLessonWitness(String lesson) {
  if (lesson != 'draw' && lesson != 'gentle') {
    throw ArgumentError('Unadmitted lesson');
  }
  // Same admitted M1 compiler prices and three prepared slots. These isolate
  // effect semantics; they do not prove a lesson's campaign availability.
  return lesson == 'draw'
      ? {
          'lesson': 'Draw Impulse Line',
          'requiredEvidence':
              'interpreted Draw diagram plus relevant application',
          'fixture': 'weight at ray cell 2; plate at 1; caster at 0',
          'ordinaryLanding': 3,
          'drawLanding': 1,
          'ordinarySolvesInOneAction': false,
          'lessonSolvesInOneAction': true,
          'focusCostBoth': 6,
          'preparedSlotsBoth': 3,
          'campaignAvailabilityProven': false,
          'evidenceKind': 'manual-law-trace-not-executed-world-fixture',
        }
      : {
          'lesson': 'Gentle Sear Touch',
          'requiredEvidence':
              'direct actor versus material collateral contrast',
          'fixture':
              'melt adjacent nonfuel ice occupied by a 1-HP specimen; '
              'rescuer takes it before ordinary water exposure',
          'ordinaryImmediateActorDamage': 2,
          'gentleImmediateActorDamage': 0,
          'bothMeltIce': true,
          'focusCostBoth': 1,
          'preparedSlotsBoth': 3,
          'laterWaterExposureStillApplies': true,
          'campaignAvailabilityProven': false,
          'evidenceKind': 'manual-law-trace-not-executed-world-fixture',
        };
}

Map<String, Object?> progressionReport() => {
  'model': 'isolated-sustainable-progression-v1',
  'protocolBeforeResults': {
    'hypotheses': [
      'Earlier thresholds can offer two pilot advancements without new XP sources.',
      'Seen feedback can be immediate without paying additional Seen XP.',
      'Staged XP may change bar timing but cannot prove greater satisfaction.',
      '+2 capacity should change more sustained casting breakpoints than +1.',
    ],
    'acceptance': [
      'Every exposed threshold fits the guaranteed semantic source budget.',
      'Combat and noncombat semantic tapes receive equal XP.',
      'Feedback occurs at the first qualifying event, including zero-XP Seen.',
      '100-repeat farming, replay, version and world-import attempts add no XP.',
      'Resource and injury witnesses remain distinct; no universal best build claim.',
    ],
    'measurementUnits':
        'authored event exposures and paid turns, not human minutes',
  },
  'contentLedger': pilotContent.toJson(),
  'contentLimits':
      'Two W2 problems; one guaranteed Atlas contrast; second '
      'contrast conditional. No XP per new creature, cast, map tile or seed.',
  'completionSemantics':
      'A problemResolved event with outcomeHolds=true records '
      'historically valid terminal completion at that committed boundary. W2 '
      'later reversals do not erase it. A later verified report can award its '
      'knowledge; a failed attempt alone cannot. This is not a live maintain-X '
      'objective or an invented replacement for a lost unresolved quest.',
  'budgets': [
    for (final schedule in progressionSchedules)
      {
        'schedule': schedule.toJson(),
        'guaranteedXp': pilotContent.budget(schedule),
        'conditionalMaximumXp': pilotContent.budget(
          schedule,
          guaranteed: false,
        ),
        'exposedLevelCap': schedule.level(pilotContent.budget(schedule)),
        'unexposedLevels': [
          for (
            var level = schedule.level(pilotContent.budget(schedule)) + 1;
            level <= schedule.thresholds.length;
            level++
          )
            level,
        ],
      },
  ],
  'tapes': [
    for (final schedule in progressionSchedules)
      for (final tape in representativeTapes())
        replayTape(schedule, tape)..remove('save'),
  ],
  'ordinaryEncounterPayoff': {
    'researchXpWithoutNewSemanticEvidenceOrProblem': 0,
    'payoffs': [
      'access',
      'safety',
      'actual world progress',
      'immediate effect feedback',
    ],
    'optionalMastery':
        'An explicitly admitted distinct tactical problem may '
        'use one problem award group; count it in the content budget first. '
        'Renamed enemies and repeats do not create such groups.',
  },
  'developmentWitnesses': {
    'controlAndSearSequence': [
      for (final capacity in [12, 13, 14])
        resourceWindow(capacity, [6, 6, 1], 3),
    ],
    'threeSlotCost2Sequence': [
      for (final capacity in [12, 13, 14])
        resourceWindow(capacity, [2, 2, 2, 2, 2, 2, 2], 7),
    ],
    'ordinaryDamageSequence': [
      for (final hp in [6, 7, 8]) injuryWindow(hp, [2, 2, 2]),
    ],
    'negativeCapacityWitness': [
      for (final capacity in [12, 13, 14]) resourceWindow(capacity, [3, 3], 2),
    ],
    'lessons': [patternLessonWitness('draw'), patternLessonWitness('gentle')],
    'limits':
        'Resource/injury probes isolate arithmetic breakpoints. Lesson '
        'fixtures isolate unchanged effect semantics. Neither proves a full '
        'combat encounter, content availability, preferred build or fun.',
  },
};
