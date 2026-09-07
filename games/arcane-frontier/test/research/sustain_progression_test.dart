import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../../tool/sustain_research/progression.dart';

ResearchEvent evidence(
  ResearchKind kind,
  String group, {
  int turn = 1,
  String? id,
  String world = 'pilot',
  bool knows = true,
  bool informative = true,
  bool verified = true,
  bool training = false,
  bool holds = true,
  Set<String> applied = const {},
}) => ResearchEvent(
  worldId: world,
  eventId: id ?? '$turn-${kind.name}-$group',
  kind: kind,
  groupId: group,
  turn: turn,
  playerKnows: knows,
  informative: informative,
  verified: verified,
  training: training,
  outcomeHolds: holds,
  appliedLaws: applied,
);

void main() {
  group('causal research awards', () {
    test('later understanding recognizes a retained application without repeating it', () {
      var state = ProgressionState(
        worldId: 'pilot',
        schedule: frequentSchedule,
      );
      state = state
          .apply(
            evidence(
              ResearchKind.problemResolved,
              'unfinished-atlas',
              applied: {'force.landing'},
            ),
          )
          .state;
      expect(state.applied, isEmpty);
      final result = state.apply(
        evidence(ResearchKind.understood, 'force.landing', turn: 2),
      );
      expect(result.xpGained, 1);
      expect(result.feedback, contains('applied:force.landing'));
      expect(result.state.xp, 4);
    });

    test('later failed settlement does not erase a historically completed chronicle', () {
      var state = ProgressionState(worldId: 'pilot', schedule: currentSchedule);
      state = state
          .apply(
            evidence(
              ResearchKind.problemResolved,
              'whose-spring',
              knows: false,
            ),
          )
          .state;
      state = state
          .apply(
            evidence(
              ResearchKind.problemResolved,
              'whose-spring',
              turn: 2,
              holds: false,
            ),
          )
          .state;
      expect(state.xp, 0);
      state = state
          .apply(
            evidence(ResearchKind.problemEvidence, 'whose-spring', turn: 3),
          )
          .state;
      expect(state.xp, 3);
      expect(state.awards.values.single.turn, 3);
    });

    test(
      'first meaningful Seen gives immediate feedback with or without XP',
      () {
        for (final schedule in progressionSchedules) {
          final original = ProgressionState(
            worldId: 'pilot',
            schedule: schedule,
          );
          final result = original.apply(
            evidence(ResearchKind.seen, 'force.landing'),
          );
          expect(result.feedback, contains('seen:force.landing'));
          expect(result.xpGained, schedule.seenXp);
          expect(original.xp, 0);
          expect(original.knowledge, isEmpty);
        }
      },
    );

    test('understanding and applying are distinct feedback; application is not cast XP', () {
      var state = ProgressionState(
        worldId: 'pilot',
        schedule: frequentSchedule,
      );
      state = state
          .apply(evidence(ResearchKind.understood, 'force.landing'))
          .state;
      final result = state.apply(
        evidence(
          ResearchKind.problemResolved,
          'unfinished-atlas',
          turn: 2,
          applied: {'force.landing'},
        ),
      );
      expect(result.feedback, contains('applied:force.landing'));
      expect(result.xpGained, 3);
      expect(result.state.xp, 4);
      expect(result.state.applied, {'force.landing'});
    });

    test('unseen completion waits for verified outcome knowledge', () {
      var state = ProgressionState(worldId: 'pilot', schedule: currentSchedule);
      state = state
          .apply(
            evidence(
              ResearchKind.problemResolved,
              'whose-spring',
              knows: false,
            ),
          )
          .state;
      expect(state.xp, 0);
      state = state
          .apply(
            evidence(
              ResearchKind.problemEvidence,
              'whose-spring',
              turn: 2,
              verified: false,
            ),
          )
          .state;
      expect(state.xp, 0);
      state = state
          .apply(
            evidence(ResearchKind.problemEvidence, 'whose-spring', turn: 3),
          )
          .state;
      expect(state.xp, 3);
      expect(state.awards.values.single.turn, 3);
      expect(
        state.awards.values.single.eventId,
        '3-problemEvidence-whose-spring',
      );
    });

    test('reports alone do not manufacture completed physical outcomes', () {
      var state = ProgressionState(worldId: 'pilot', schedule: currentSchedule);
      state = state
          .apply(evidence(ResearchKind.problemEvidence, 'whose-spring'))
          .state;
      state = state
          .apply(
            evidence(
              ResearchKind.problemResolved,
              'whose-spring',
              turn: 2,
              holds: false,
            ),
          )
          .state;
      expect(state.xp, 0);
      expect(state.resolvedProblems, isEmpty);
    });

    test(
      '100 names, revisions, reloads and repeated outcomes cannot farm awards',
      () {
        for (final schedule in progressionSchedules) {
          var state = ProgressionState(worldId: 'pilot', schedule: schedule);
          for (var turn = 1; turn <= 100; turn++) {
            state = state
                .apply(
                  ResearchEvent(
                    worldId: 'pilot',
                    eventId: 'law-$turn',
                    kind: ResearchKind.understood,
                    groupId: 'force.landing',
                    turn: turn,
                    actorId: 'new-creature-$turn',
                    contentRevision: turn,
                  ),
                )
                .state;
            state = state
                .apply(
                  ResearchEvent(
                    worldId: 'pilot',
                    eventId: 'problem-$turn',
                    kind: ResearchKind.problemResolved,
                    groupId: 'whose-spring',
                    turn: turn,
                    resolution: turn.isEven ? 'combat' : 'negotiation',
                  ),
                )
                .state;
            state = ProgressionState.decode(
              state.encode(),
              expectedWorldId: 'pilot',
            );
          }
          expect(
            state.xp,
            schedule.seenXp + schedule.understoodXp + schedule.problemXp,
          );
          expect(state.awards.values.every((award) => award.turn == 1), isTrue);
        }
      },
    );

    test('empty, practice, fabricated groups and foreign-world evidence do not pay', () {
      for (final schedule in progressionSchedules) {
        var state = ProgressionState(worldId: 'pilot', schedule: schedule);
        state = state
            .apply(
              evidence(ResearchKind.seen, 'force.landing', informative: false),
            )
            .state;
        state = state
            .apply(
              evidence(
                ResearchKind.understood,
                'force.landing',
                turn: 2,
                training: true,
              ),
            )
            .state;
        expect(state.xp, 0);
        expect(state.knowledge, isEmpty);
        final saved = state.encode();
        for (final event in [
          evidence(ResearchKind.seen, 'brand-new-actor', turn: 3),
          evidence(ResearchKind.problemResolved, 'random-spawn-99', turn: 3),
          evidence(
            ResearchKind.understood,
            'force.landing',
            turn: 3,
            world: 'rerolled-seed',
          ),
        ]) {
          final result = state.apply(event);
          expect(result.accepted, isFalse);
          expect(result.state.encode(), saved);
        }
        expect(
          () =>
              ProgressionState.decode(saved, expectedWorldId: 'another-world'),
          throwsFormatException,
        );
        expect(
          ProgressionState(worldId: 'another-world', schedule: schedule).xp,
          0,
        );
      }
    });

    test('event identity collision rejects; schedule and saved amounts stay pinned', () {
      var state = ProgressionState(worldId: 'pilot', schedule: currentSchedule);
      final first = evidence(
        ResearchKind.understood,
        'force.landing',
        id: 'same-id',
      );
      state = state.apply(first).state;
      expect(state.apply(first).reason, 'replay');
      expect(
        state
            .apply(
              evidence(ResearchKind.understood, 'heat.body', id: 'same-id'),
            )
            .reason,
        'event-id-collision',
      );
      const revisedTable = ProgressionSchedule(
        'b1-current',
        [0, 2, 4],
        seenXp: 9,
        understoodXp: 8,
        version: 2,
      );
      expect(revisedTable.understoodXp, 8);
      final restored = ProgressionState.decode(
        state.encode(),
        expectedWorldId: 'pilot',
      );
      expect(restored.schedule.version, 1);
      expect(restored.awards.values.single.amount, 1);
      expect(
        restored
            .apply(evidence(ResearchKind.seen, 'force.landing', turn: 2))
            .xpGained,
        0,
      );
      final corrupted = jsonDecode(state.encode()) as Map<String, dynamic>;
      (corrupted['awards'] as List).first['amount'] = 99;
      expect(
        () => ProgressionState.decode(
          jsonEncode(corrupted),
          expectedWorldId: 'pilot',
        ),
        throwsFormatException,
      );
    });
  });

  group('declared content and exposure comparison', () {
    test(
      'combat and noncombat tapes have the same awards and level timing',
      () {
        final tapes = representativeTapes();
        for (final schedule in progressionSchedules) {
          final combat = replayTape(schedule, tapes[0]);
          final peaceful = replayTape(schedule, tapes[1]);
          expect(combat['finalXp'], peaceful['finalXp']);
          expect(combat['levelUpTurns'], peaceful['levelUpTurns']);
          expect(combat['firstFeedbackTurn'], 2);
          final reloaded = replayTape(
            schedule,
            tapes[0],
            reloadEachEvent: true,
          );
          expect(reloaded, combat);
        }
      },
    );

    test('exposed levels use guaranteed content, never optional or invented sources', () {
      for (final schedule in progressionSchedules) {
        final state = ProgressionState(worldId: 'pilot', schedule: schedule);
        final guaranteed = pilotContent.budget(schedule);
        expect(
          schedule.thresholds[state.exposedLevelCap - 1],
          lessThanOrEqualTo(guaranteed),
        );
        if (state.exposedLevelCap < schedule.thresholds.length) {
          expect(
            schedule.thresholds[state.exposedLevelCap],
            greaterThan(guaranteed),
          );
        }
        final optional = replayTape(schedule, representativeTapes()[2]);
        expect(optional['exposedLevelCap'], state.exposedLevelCap);
      }
      expect(pilotContent.budget(currentSchedule), 7);
      expect(pilotContent.budget(currentSchedule, guaranteed: false), 8);
    });
  });

  group('bounded character development', () {
    test('respec changes maxima without healing or recharging, and requires refuge', () {
      for (final capacityPerPoint in [1, 2]) {
        var sheet = CharacterSheet(
          level: 3,
          hp: 2,
          focus: 1,
          capacityPerPoint: capacityPerPoint,
        );
        for (var i = 0; i < 100; i++) {
          sheet = sheet.reallocate([
            DevelopmentChoice.vitality,
            DevelopmentChoice.vitality,
          ], atRefuge: true);
          sheet = sheet.reallocate([
            DevelopmentChoice.capacity,
            DevelopmentChoice.capacity,
          ], atRefuge: true);
        }
        expect([sheet.hp, sheet.focus], [2, 1]);
        expect(sheet.capacity, 12 + 2 * capacityPerPoint);
        expect(() => sheet.reallocate([], atRefuge: false), throwsStateError);
        expect(
          () => sheet.reallocate([
            DevelopmentChoice.capacity,
            DevelopmentChoice.capacity,
            DevelopmentChoice.capacity,
          ], atRefuge: true),
          throwsArgumentError,
        );
      }
    });

    test('capacity helps a cast window, HP a separate injury window; neither always wins', () {
      expect(resourceWindow(12, [6, 6, 1], 3)['success'], isFalse);
      expect(resourceWindow(13, [6, 6, 1], 3)['success'], isTrue);
      expect(resourceWindow(13, [2, 2, 2, 2, 2, 2, 2], 7)['success'], isFalse);
      expect(resourceWindow(14, [2, 2, 2, 2, 2, 2, 2], 7)['success'], isTrue);
      expect(injuryWindow(6, [2, 2, 2])['survived'], isFalse);
      expect(injuryWindow(7, [2, 2, 2])['survived'], isTrue);
      for (final capacity in [12, 13, 14]) {
        expect(resourceWindow(capacity, [3, 3], 2)['success'], isTrue);
      }
    });
  });

  test('emit predeclared progression comparison and limitations', () {
    stdout.writeln(
      'SUSTAIN_PROGRESSION_REPORT ${jsonEncode(progressionReport())}',
    );
  });
}
