import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../../tool/world_research/experiment.dart';
import '../../tool/world_research/model.dart';

void main() {
  test('ice and solid slots reject transfer atomically; actors do not', () {
    final base = World.generate(1)
        .apply(const WorldAction('move', 'valve'))
        .world;
    for (final blocked in [
      base.copy()..frozenSlots.add('hearth0'),
      base.copy()..slotOccupants['nursery0'] = 'solid',
      base.copy()..slotOccupants['nursery1'] = 'prop',
    ]) {
      for (final action in const [
        WorldAction('route', 'leftOnly'),
        WorldAction('magicRoute', 'leftOnly'),
        WorldAction('askHelp', 'sile', 'leftOnly'),
      ]) {
        final rejected = blocked.apply(action);
        expect(rejected.accepted, isFalse);
        expect(rejected.world.fingerprint, blocked.fingerprint);
      }
      expect(follow(blocked, dryExitTrace(blocked)).phase, 'exited');
    }
    final actor = base.copy()..slotOccupants['nursery0'] = 'actor';
    expect(
      actor.apply(const WorldAction('route', 'leftOnly')).accepted,
      isTrue,
    );
    expect(base.reaction('sile', 'hearth'), 'offer_help');
    expect(World.generate(4).reaction('iri', 'hearth'), 'warn');
  });

  test('history changes attainable outcomes, relations and trait packages', () {
    final baseline = World.generate(24, family: 0);
    final preserved = World.generate(24, family: 1);
    final treaty = World.generate(24, family: 2);
    final raid = World.generate(24, family: 6);
    expect(
      reachableOutcomes(baseline).keys,
      unorderedEquals(['restore', 'preserve']),
    );
    expect(
      reachableOutcomes(preserved).keys,
      unorderedEquals(['restore', 'preserve', 'concord']),
    );
    expect(treaty.relation('rootbound', 'hearth'), 'allied');
    expect(raid.relation('rootbound', 'hearth'), 'hostile');
    expect(raid.relation('custodians', 'rootbound'), 'neutral');
    expect(raid.relation('custodians', 'hearth'), 'neutral');
    expect(baseline.actors['bran']!.traits.keys, ['mercenary']);
    expect(treaty.actors['bran']!.traits.keys, ['oathbound']);
    expect(raid.actors['iri']!.traits.keys, ['volatile']);
    expect(baseline.actors['iri']!.species, preserved.actors['iri']!.species);
    for (final world in [baseline, preserved, treaty, raid]) {
      expect(world.invariantViolations(), isEmpty);
    }
  });

  test('ordinary eligible endings and dry exit survive zero Focus', () {
    for (var family = 0; family < 8; family++) {
      final world = World.generate(0, family: family)..focus = 0;
      expect(
        reachableOutcomes(world).keys,
        unorderedEquals(world.physicalOutcomes),
      );
      for (final site in siteIds) {
        final atSite = world.copy()..playerSite = site;
        final exited = follow(atSite, dryExitTrace(atSite));
        expect(exited.phase, 'exited');
        expect(exited.focus, 0);
      }
      final destroyed = world
          .apply(const WorldAction('destroy', 'valve'))
          .world;
      expect(follow(destroyed, dryExitTrace(destroyed)).phase, 'exited');
    }
  });

  test('split needs existing hardware and inspected capability', () {
    var w = World.generate(1).apply(const WorldAction('move', 'valve')).world;
    expect(
      w.apply(const WorldAction('route', 'split')).reason,
      'route_prerequisite',
    );
    w = w.apply(const WorldAction('inspect', 'valve')).world;
    final result = w.apply(const WorldAction('route', 'split'));
    expect(result.accepted, isTrue);
    expect(result.world.allocation, (1, 1));
    expect(result.world.focus, 3);
    var absent = World.generate(0)
        .apply(const WorldAction('move', 'valve'))
        .world;
    expect(
      absent.apply(const WorldAction('inspect', 'valve')).accepted,
      isFalse,
    );
    absent.splitKnown = true;
    expect(absent.apply(const WorldAction('route', 'split')).accepted, isFalse);
  });

  test(
    'finite Focus is shared by magic and actors, wait never restores it',
    () {
      var w = World.generate(0).apply(const WorldAction('move', 'valve')).world;
      for (final mode in ['leftOnly', 'rightOnly', 'leftOnly']) {
        w = w.apply(WorldAction('magicRoute', mode)).world;
      }
      expect(w.focus, 0);
      final emptyCast = w.apply(const WorldAction('magicRoute', 'rightOnly'));
      expect(emptyCast.accepted, isFalse);
      expect(emptyCast.world.fingerprint, w.fingerprint);
      w = w.apply(const WorldAction('wait')).world;
      expect(w.focus, 0);
      w = w.apply(const WorldAction('askHelp', 'sile', 'rightOnly')).world;
      w = w.apply(const WorldAction('askHelp', 'sile', 'leftOnly')).world;
      expect(w.actors['sile']!.focus, 0);
      expect(
        w.apply(const WorldAction('askHelp', 'sile', 'rightOnly')).accepted,
        isFalse,
      );
      expect(w.apply(const WorldAction('route', 'rightOnly')).accepted, isTrue);
      expect(w.invariantViolations(), isEmpty);
    },
  );

  test('strict candidate schema, malformed data and unknown IDs reject atomically', () {
    final w = World.generate(1);
    final fixtures = <Object?>[
      null,
      'not JSON',
      [],
      {},
      {...w.proposal(), 'focus': 999},
      {...w.proposal(), 'baseRevision': '0'},
      {...w.proposal(), 'id': ''},
      {...w.proposal(), 'problemId': 'other'},
      {
        ...w.proposal(),
        'sourceEventIds': ['invented'],
      },
      {
        ...w.proposal(),
        'sourceEventIds': ['h8', 'h8'],
      },
      {...w.proposal(), 'intent': 'invent_new_ending'},
      {
        ...w.proposal(),
        'traitGrants': ['waterwise'],
      },
      {...w.proposal(), 'label': 'x' * 121},
      {...w.proposal(), 'label': 'x' * 9000},
    ];
    final reasons = <String, int>{};
    for (final candidate in fixtures) {
      final result = w.validateAndCommit(candidate);
      expect(result.accepted, isFalse, reason: '$candidate');
      expect(result.world.fingerprint, w.fingerprint);
      reasons.update(result.reason, (v) => v + 1, ifAbsent: () => 1);
    }
    stdout.writeln(
      'WORLD_MALFORMED_REPORT ${stableJson({'cases': fixtures.length, 'allAtomic': true, 'reasons': reasons})}',
    );
  });

  test(
    'proposal exact replay is idempotent; collision and stale async reject',
    () {
      final w = World.generate(1);
      final proposal = w.proposal();
      final first = w.validateAndCommit(proposal);
      expect(first.accepted, isTrue);
      final replay = first.world.validateAndCommit(
        jsonDecode(jsonEncode(proposal)),
      );
      expect(replay.replay, isTrue);
      expect(replay.world.fingerprint, first.world.fingerprint);
      final collision = first.world.validateAndCommit({
        ...proposal,
        'label': 'New name',
      });
      expect(collision.reason, 'id_collision');
      expect(collision.world.fingerprint, first.world.fingerprint);
      final moved = w.apply(const WorldAction('move', 'valve')).world;
      final stale = moved.validateAndCommit(proposal);
      expect(stale.reason, 'stale_revision');
      expect(stale.world.fingerprint, moved.fingerprint);
      final replaced = moved.proposeOrFallback(proposal);
      expect(replaced.accepted, isTrue);
      expect(replaced.world.revision, moved.revision + 1);
    },
  );

  test('destroyed speaker or valve cannot commit a late proposal', () {
    final w = World.generate(1);
    for (final target in ['iri', 'valve']) {
      final destroyed = w.apply(WorldAction('destroy', target)).world;
      final result = destroyed.validateAndCommit(destroyed.proposal());
      expect(
        result.reason,
        target == 'iri' ? 'speaker_unavailable' : 'object_unavailable',
      );
      expect(result.world.fingerprint, destroyed.fingerprint);
      expect(follow(destroyed, dryExitTrace(destroyed)).phase, 'exited');
    }
    final exited = follow(w, dryExitTrace(w));
    expect(
      exited.validateAndCommit(exited.proposal()).reason,
      'session_exited',
    );
  });

  test('trait package cannot invent effects or contradict provenance', () {
    final w = World.generate(0);
    final good = w.proposal(
      traits: [
        {'actorId': 'sile', 'traitId': 'waterwise', 'eventId': 'h5'},
      ],
    )..['sourceEventIds'] = ['h8', 'h5'];
    expect(w.validateAndCommit(good).accepted, isTrue);
    final cases = [
      {'actorId': 'iri', 'traitId': 'volatile', 'eventId': 'h6'},
      {'actorId': 'bran', 'traitId': 'waterwise', 'eventId': 'h5'},
      {'actorId': 'sile', 'traitId': 'infinite_focus', 'eventId': 'h5'},
    ];
    for (final grant in cases) {
      final proposal = w.proposal(traits: [grant])
        ..['sourceEventIds'] = ['h8', 'h5', 'h6'];
      final result = w.validateAndCommit(proposal);
      expect(result.accepted, isFalse);
      expect(result.world.fingerprint, w.fingerprint);
    }
    // Inject a legacy contradictory state to exercise migration/future-model
    // validation: an invalid later package must not partially commit a prior one.
    final conflict = w.copy();
    conflict.actors['iri']!.traits = {
      'volatile': const Trait('volatile', 'h6'),
    };
    final proposal = conflict.proposal(
      traits: [
        {'actorId': 'sile', 'traitId': 'waterwise', 'eventId': 'h5'},
        {'actorId': 'iri', 'traitId': 'patient', 'eventId': 'h6'},
      ],
    )..['sourceEventIds'] = ['h8', 'h5', 'h6'];
    final result = conflict.validateAndCommit(proposal);
    expect(result.reason, 'contradictory_trait');
    expect(result.world.fingerprint, conflict.fingerprint);
  });

  test(
    'quest recognizes prior resolution and cannot reward a renamed repeat',
    () {
      var w = World.generate(1);
      w = w.validateAndCommit(w.proposal()).world;
      w = follow(w, reachableOutcomes(w)['restore']!);
      w = w.apply(const WorldAction('complete', 'restore')).world;
      expect(w.reward, 1);
      expect(
        w.apply(const WorldAction('complete', 'restore')).reason,
        'already_completed',
      );
      final again = w.validateAndCommit({
        ...w.proposal(id: 'prenamed'),
        'label': 'A new request',
      });
      expect(again.reason, 'already_completed');
      final changed = follow(w, reachableOutcomes(w)['concord']!);
      expect(
        changed.apply(const WorldAction('complete', 'concord')).reason,
        'already_completed',
      );
      expect(changed.reward, 1);
      expect(w.invariantViolations(), isEmpty);
    },
  );

  test(
    'facts bind local witnesses; reported memory retains source and root',
    () {
      var w = World.generate(1);
      expect(w.memories.containsKey('iri:f0'), isTrue);
      expect(w.memories.containsKey('bran:f0'), isFalse);
      expect(w.memories.containsKey('player:f0'), isFalse);
      w = w.apply(const WorldAction('move', 'valve')).world;
      expect(
        w.apply(const WorldAction('report', 'sile', 'f0')).reason,
        'report_provenance',
      );
      w = w.apply(const WorldAction('move', 'nursery')).world;
      w = w.apply(const WorldAction('observe', 'nursery')).world;
      final fact = w.facts.last;
      expect(fact.witnesses, unorderedEquals(['iri', 'player']));
      w = w.apply(const WorldAction('move', 'valve')).world;
      w = w.apply(WorldAction('report', 'sile', fact.id)).world;
      final memory = w.memories['sile:${fact.id}']!;
      expect(memory.kind, 'reported');
      expect(memory.sourceActor, 'player');
      expect(memory.rootWitness, 'player');
      expect(memory.parentKey, 'player:${fact.id}');
      expect(
        w.apply(WorldAction('report', 'sile', fact.id)).reason,
        'already_known',
      );
      final before = w;
      final routed = w.apply(const WorldAction('route', 'leftOnly')).world;
      final nurseryChange = routed.facts[routed.facts.length - 2];
      expect(nurseryChange.witnesses, ['iri']);
      expect(routed.memories.containsKey('sile:${nurseryChange.id}'), isFalse);
      expect(before.facts.length + 3, routed.facts.length);
      expect(routed.invariantViolations(), isEmpty);
    },
  );

  test(
    'bounded 320-seed batch with paired histories and deterministic replay',
    () {
      final report = worldExperiment();
      final counts = report['counts']! as Map;
      expect(counts['seeds'], 320);
      expect(counts['semanticSignatures'], 8);
      expect(counts['replayMismatches'], 0);
      expect(counts['outcomeRuns'], 800);
      expect(counts['pairsWithSemanticDifference'], counts['pairedWitnesses']);
      expect(counts['candidateRejected'], 320);
      expect(counts['fallbackAccepted'], 320);
      for (final trial in report['trials']! as List<Map<String, Object?>>) {
        expect(trial['initialViolations'], isEmpty);
        expect(trial['rejectionAtomic'], isTrue);
        final semantic = trial['semantic']! as Map;
        expect(trial['zeroFocusOutcomes'], semantic['outcomes']);
        for (final run in trial['runs']! as List<Map<String, Object?>>) {
          expect(run['zeroFocusExit'], isTrue);
          expect(run['ordinaryFocusSpent'], 0);
          expect(run['reward'], 1);
          expect(run['repeatCompletion'], 'already_completed');
          expect(run['violations'], isEmpty);
        }
      }
      stdout.writeln('WORLD_REPORT ${stableJson(report)}');
    },
    timeout: const Timeout(Duration(minutes: 4)),
  );

  test(
    'fixed policies expose optional evidence value and wasteful magic use',
    () {
      final report = policyExperiment();
      final totals = report['totals']! as Map;
      expect((totals['waitOnly'] as Map)['completions'], 0);
      expect((totals['directValve'] as Map)['nurseryMet'], 32);
      expect((totals['directValve'] as Map)['hearthMet'], 32);
      expect((totals['evidenceFirst'] as Map)['bothDemandsMet'], 32);
      expect((totals['evidenceFirst'] as Map)['observedBothBasins'], 64);
      expect((totals['repeatMagicRoute'] as Map)['totalFocusSpent'], 192);
      expect((totals['repeatMagicRoute'] as Map)['rejectedActions'], 64);
      for (final trial in report['trials']! as List<Map<String, Object?>>) {
        expect(trial['memoryProvenanceViolations'], isEmpty);
      }
      stdout.writeln('WORLD_POLICY_REPORT ${stableJson(report)}');
    },
  );

  test('golden traces record exact actions and authoritative final state', () {
    final traces = <Map<String, Object?>>[];
    for (final seed in [0, 1, 6]) {
      final initial = World.generate(seed);
      final offered = initial.validateAndCommit(initial.proposal()).world;
      final outcome = initial.splitExists ? 'concord' : 'restore';
      final route = reachableOutcomes(offered)[outcome]!;
      final trace = [...route, 'complete:$outcome:'];
      final finalState = follow(offered, trace);
      expect(follow(offered, trace).fingerprint, finalState.fingerprint);
      traces.add({
        'seed': seed,
        'outcome': outcome,
        'proposal': initial.proposal(),
        'actions': trace,
        'finalState': finalState.toJson(),
      });
    }
    stdout.writeln('WORLD_GOLDEN_REPORT ${stableJson({'traces': traces})}');
  });
}
