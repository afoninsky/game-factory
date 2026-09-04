import 'package:flutter_test/flutter_test.dart';
import 'package:one_flip_ahead/game/one_flip_ahead_rules.dart';

void main() {
  const rules = OneFlipAheadRules();

  group('persistent flip timeline', () {
    test('executes flips before movement and preserves switch state', () {
      final result = rules.run(_sequencePuzzle(), const <FlipCommand>[
        FlipCommand(switchId: 'switch', beat: 3),
      ]);

      expect(result.succeeded, isTrue);
      expect(result.resultBeat, 4);
      expect(result.commandsUsed, 1);
      expect(result.commandsRemaining, 1);
      expect(result.optimalProgram, isTrue);
      expect(result.failure, isNull);
      expect(result.snapshotAt(3).flippedSwitchIds, <String>{'switch'});
      expect(result.snapshotAt(3).switchStates['switch'], SwitchState.right);
      expect(result.snapshotAt(4).switchStates['switch'], SwitchState.right);
      expect(result.snapshotAt(4).deliveredPulseIds, <String>{
        'p1',
        'p2',
        'p3',
      });
    });

    test('freezes on the first wrong exit with causal evidence', () {
      final result = rules.run(_sequencePuzzle(), const <FlipCommand>[]);

      expect(result.succeeded, isFalse);
      expect(result.resultBeat, 3);
      expect(result.failure?.kind, PulseFailureKind.wrongExit);
      expect(result.failure?.pulseIds, <String>['p2']);
      expect(result.failure?.nodeId, 'left-exit');
      expect(result.failure?.expectedExitId, 'right-exit');
      expect(result.snapshots, hasLength(3));
      expect(result.snapshotAt(3).failure, same(result.failure));
    });

    test('allows distinct simultaneous flips', () {
      final result = rules.run(
        _parallelPuzzle(sharedLeftExit: false),
        const <FlipCommand>[
          FlipCommand(switchId: 'switch-a', beat: 2),
          FlipCommand(switchId: 'switch-b', beat: 2),
        ],
      );

      expect(result.succeeded, isTrue);
      expect(result.resultBeat, 2);
      expect(result.snapshotAt(2).flippedSwitchIds, <String>{
        'switch-a',
        'switch-b',
      });
    });

    test('gives collision display priority over simultaneous wrong exits', () {
      final result = rules.run(
        _parallelPuzzle(sharedLeftExit: true),
        const <FlipCommand>[],
      );

      expect(result.succeeded, isFalse);
      expect(result.failure?.kind, PulseFailureKind.collision);
      expect(result.failure?.beat, 2);
      expect(result.failure?.nodeId, 'shared-exit');
      expect(result.failure?.pulseIds, <String>['a', 'b']);
      expect(result.failure?.expectedExitId, isNull);
    });

    test('removes delivered pulses before later beats', () {
      final result = rules.run(_reusedExitPuzzle(), const <FlipCommand>[]);

      expect(result.succeeded, isTrue);
      expect(result.resultBeat, 3);
      expect(result.snapshotAt(2).deliveredPulseIds, <String>{'first'});
      expect(result.snapshotAt(3).deliveredPulseIds, <String>{
        'first',
        'second',
      });
    });

    test('fails at the horizon with active or future pulses', () {
      final result = rules.run(_deadlinePuzzle(), const <FlipCommand>[]);

      expect(result.succeeded, isFalse);
      expect(result.failure?.kind, PulseFailureKind.deadline);
      expect(result.failure?.beat, 1);
      expect(result.failure?.pulseIds, <String>['late']);
      expect(result.snapshotAt(1).pulsePositions, <String, String>{
        'late': 'track',
      });
    });

    test('counts commands scheduled after an earlier success', () {
      final puzzle = _earlySuccessPuzzle();
      final result = rules.run(puzzle, const <FlipCommand>[
        FlipCommand(switchId: 'switch', beat: 2),
        FlipCommand(switchId: 'switch', beat: 4),
      ]);

      expect(result.succeeded, isTrue);
      expect(result.resultBeat, 2);
      expect(result.snapshots, hasLength(2));
      expect(result.commandsUsed, 2);
      expect(result.optimalProgram, isFalse);
    });

    test('replaying the same immutable plan reconstructs the same beats', () {
      const plan = <FlipCommand>[FlipCommand(switchId: 'switch', beat: 3)];
      final first = rules.run(_sequencePuzzle(), plan);
      final second = rules.run(_sequencePuzzle(), plan);

      expect(second.succeeded, first.succeeded);
      expect(second.resultBeat, first.resultBeat);
      for (var beat = 1; beat <= first.snapshots.length; beat += 1) {
        expect(
          second.snapshotAt(beat).switchStates,
          first.snapshotAt(beat).switchStates,
        );
        expect(
          second.snapshotAt(beat).pulsePositions,
          first.snapshotAt(beat).pulsePositions,
        );
        expect(
          second.snapshotAt(beat).deliveredPulseIds,
          first.snapshotAt(beat).deliveredPulseIds,
        );
      }
    });

    test('rejects illegal plans instead of silently changing them', () {
      final puzzle = _sequencePuzzle();

      expect(
        () => rules.run(puzzle, const <FlipCommand>[
          FlipCommand(switchId: 'switch', beat: 2),
          FlipCommand(switchId: 'switch', beat: 2),
        ]),
        throwsArgumentError,
      );
      expect(
        () => rules.run(puzzle, const <FlipCommand>[
          FlipCommand(switchId: 'switch', beat: 1),
          FlipCommand(switchId: 'switch', beat: 2),
          FlipCommand(switchId: 'switch', beat: 3),
        ]),
        throwsArgumentError,
      );
      expect(
        () => rules.run(puzzle, const <FlipCommand>[
          FlipCommand(switchId: 'missing', beat: 1),
        ]),
        throwsArgumentError,
      );
      expect(
        () => rules.run(puzzle, const <FlipCommand>[
          FlipCommand(switchId: 'switch', beat: 5),
        ]),
        throwsArgumentError,
      );
    });

    test('live play never hides direct input behind the solver budget', () {
      final result = rules.runLive(_sequencePuzzle(), const <FlipCommand>[
        FlipCommand(switchId: 'switch', beat: 1),
        FlipCommand(switchId: 'switch', beat: 2),
        FlipCommand(switchId: 'switch', beat: 3),
      ]);

      expect(result.commandsUsed, 3);
    });

    test('returns immutable scrub snapshots', () {
      final result = rules.run(_sequencePuzzle(), const <FlipCommand>[
        FlipCommand(switchId: 'switch', beat: 3),
      ]);

      expect(
        () => result.snapshotAt(1).pulsePositions['other'] = 'node',
        throwsUnsupportedError,
      );
      expect(
        () => result.snapshotAt(1).deliveredPulseIds.add('other'),
        throwsUnsupportedError,
      );
      expect(() => result.snapshotAt(0), throwsRangeError);
    });
  });

  group('puzzle validation', () {
    test('rejects unknown edges', () {
      expect(
        () => PulsePuzzle(
          nodes: const <PulseNode>[
            SourceNode('source', next: 'missing'),
            ExitNode('exit'),
          ],
          pulses: const <PulseDefinition>[
            PulseDefinition(
              id: 'pulse',
              sourceId: 'source',
              launchBeat: 1,
              targetExitId: 'exit',
            ),
          ],
          commandBudget: 0,
          horizon: 1,
        ),
        throwsArgumentError,
      );
    });

    test('rejects cyclic or arity-invalid graphs', () {
      expect(
        () => PulsePuzzle(
          nodes: const <PulseNode>[
            SourceNode('source', next: 'a'),
            TrackNode('a', next: 'b'),
            TrackNode('b', next: 'a'),
            ExitNode('exit'),
          ],
          pulses: const <PulseDefinition>[
            PulseDefinition(
              id: 'pulse',
              sourceId: 'source',
              launchBeat: 1,
              targetExitId: 'exit',
            ),
          ],
          commandBudget: 0,
          horizon: 3,
        ),
        throwsArgumentError,
      );
    });

    test('rejects duplicate source launches', () {
      expect(
        () => PulsePuzzle(
          nodes: const <PulseNode>[
            SourceNode('source', next: 'exit'),
            ExitNode('exit'),
          ],
          pulses: const <PulseDefinition>[
            PulseDefinition(
              id: 'one',
              sourceId: 'source',
              launchBeat: 1,
              targetExitId: 'exit',
            ),
            PulseDefinition(
              id: 'two',
              sourceId: 'source',
              launchBeat: 1,
              targetExitId: 'exit',
            ),
          ],
          commandBudget: 0,
          horizon: 1,
        ),
        throwsArgumentError,
      );
    });
  });

  group('bounded solver', () {
    test('finds the minimum command plan in deterministic order', () {
      const solver = OneFlipAheadSolver();
      final solved = solver.solve(_sequencePuzzle(optimalCommandCount: null));

      expect(solved.status, PulseSolveStatus.solved);
      expect(solved.minimumCommands, 1);
      expect(solved.commands, const <FlipCommand>[
        FlipCommand(switchId: 'switch', beat: 3),
      ]);
      expect(solved.exploredPlans, 4);
    });

    test('reports an unsolved finite search', () {
      const solver = OneFlipAheadSolver();
      final solved = solver.solve(_collisionPuzzle());

      expect(solved.status, PulseSolveStatus.unsolved);
      expect(solved.commands, isEmpty);
      expect(solved.minimumCommands, isNull);
      expect(solved.exploredPlans, 1);
    });

    test('reports the search limit without claiming unsolvability', () {
      const solver = OneFlipAheadSolver(maxExploredPlans: 1);
      final solved = solver.solve(_sequencePuzzle(optimalCommandCount: null));

      expect(solved.status, PulseSolveStatus.searchLimitReached);
      expect(solved.commands, isEmpty);
      expect(solved.exploredPlans, 1);
    });
  });
}

PulsePuzzle _sequencePuzzle({int? optimalCommandCount = 1}) {
  return PulsePuzzle(
    nodes: const <PulseNode>[
      SourceNode('source', next: 'switch'),
      SwitchNode(
        'switch',
        left: 'left-exit',
        right: 'right-exit',
        initialState: SwitchState.left,
      ),
      ExitNode('left-exit'),
      ExitNode('right-exit'),
    ],
    pulses: const <PulseDefinition>[
      PulseDefinition(
        id: 'p1',
        sourceId: 'source',
        launchBeat: 1,
        targetExitId: 'left-exit',
      ),
      PulseDefinition(
        id: 'p2',
        sourceId: 'source',
        launchBeat: 2,
        targetExitId: 'right-exit',
      ),
      PulseDefinition(
        id: 'p3',
        sourceId: 'source',
        launchBeat: 3,
        targetExitId: 'right-exit',
      ),
    ],
    commandBudget: 2,
    horizon: 4,
    optimalCommandCount: optimalCommandCount,
  );
}

PulsePuzzle _parallelPuzzle({required bool sharedLeftExit}) {
  final leftA = sharedLeftExit ? 'shared-exit' : 'left-a';
  final leftB = sharedLeftExit ? 'shared-exit' : 'left-b';
  return PulsePuzzle(
    nodes: <PulseNode>[
      const SourceNode('source-a', next: 'switch-a'),
      const SourceNode('source-b', next: 'switch-b'),
      SwitchNode(
        'switch-a',
        left: leftA,
        right: 'target-a',
        initialState: SwitchState.left,
      ),
      SwitchNode(
        'switch-b',
        left: leftB,
        right: 'target-b',
        initialState: SwitchState.left,
      ),
      if (sharedLeftExit)
        const ExitNode('shared-exit')
      else ...const <PulseNode>[ExitNode('left-a'), ExitNode('left-b')],
      const ExitNode('target-a'),
      const ExitNode('target-b'),
    ],
    pulses: const <PulseDefinition>[
      PulseDefinition(
        id: 'a',
        sourceId: 'source-a',
        launchBeat: 1,
        targetExitId: 'target-a',
      ),
      PulseDefinition(
        id: 'b',
        sourceId: 'source-b',
        launchBeat: 1,
        targetExitId: 'target-b',
      ),
    ],
    commandBudget: 2,
    horizon: 2,
    optimalCommandCount: 2,
  );
}

PulsePuzzle _collisionPuzzle() {
  return PulsePuzzle(
    nodes: const <PulseNode>[
      SourceNode('source-a', next: 'merge'),
      SourceNode('source-b', next: 'merge'),
      MergeNode('merge', next: 'exit'),
      ExitNode('exit'),
    ],
    pulses: const <PulseDefinition>[
      PulseDefinition(
        id: 'a',
        sourceId: 'source-a',
        launchBeat: 1,
        targetExitId: 'exit',
      ),
      PulseDefinition(
        id: 'b',
        sourceId: 'source-b',
        launchBeat: 1,
        targetExitId: 'exit',
      ),
    ],
    commandBudget: 0,
    horizon: 2,
    optimalCommandCount: 0,
  );
}

PulsePuzzle _reusedExitPuzzle() {
  return PulsePuzzle(
    nodes: const <PulseNode>[
      SourceNode('source', next: 'switch'),
      SwitchNode(
        'switch',
        left: 'left-exit',
        right: 'right-exit',
        initialState: SwitchState.left,
      ),
      ExitNode('left-exit'),
      ExitNode('right-exit'),
    ],
    pulses: const <PulseDefinition>[
      PulseDefinition(
        id: 'first',
        sourceId: 'source',
        launchBeat: 1,
        targetExitId: 'left-exit',
      ),
      PulseDefinition(
        id: 'second',
        sourceId: 'source',
        launchBeat: 2,
        targetExitId: 'left-exit',
      ),
    ],
    commandBudget: 1,
    horizon: 3,
    optimalCommandCount: 0,
  );
}

PulsePuzzle _deadlinePuzzle() {
  return PulsePuzzle(
    nodes: const <PulseNode>[
      SourceNode('source', next: 'track'),
      TrackNode('track', next: 'exit'),
      ExitNode('exit'),
    ],
    pulses: const <PulseDefinition>[
      PulseDefinition(
        id: 'late',
        sourceId: 'source',
        launchBeat: 1,
        targetExitId: 'exit',
      ),
    ],
    commandBudget: 0,
    horizon: 1,
    optimalCommandCount: 0,
  );
}

PulsePuzzle _earlySuccessPuzzle() {
  return PulsePuzzle(
    nodes: const <PulseNode>[
      SourceNode('source', next: 'switch'),
      SwitchNode(
        'switch',
        left: 'left-exit',
        right: 'right-exit',
        initialState: SwitchState.left,
      ),
      ExitNode('left-exit'),
      ExitNode('right-exit'),
    ],
    pulses: const <PulseDefinition>[
      PulseDefinition(
        id: 'pulse',
        sourceId: 'source',
        launchBeat: 1,
        targetExitId: 'right-exit',
      ),
    ],
    commandBudget: 2,
    horizon: 4,
    optimalCommandCount: 1,
  );
}
