import 'one_flip_ahead_rules.dart';

enum PulseDifficulty { tutorial, easy, normal, hard }

typedef PulseCandidateGate = bool Function(
  PulseDifficulty difficulty,
  int seed,
  PulsePuzzle puzzle,
);

enum PulseSimplePolicy {
  noCommands,
  alwaysFirstSwitch,
  fixedPosition,
  targetBlind,
  timingBlind,
  commandSpam,
}

final class NodePoint {
  const NodePoint(this.x, this.y);

  final double x;
  final double y;

  @override
  bool operator ==(Object other) =>
      other is NodePoint && other.x == x && other.y == y;

  @override
  int get hashCode => Object.hash(x, y);
}

final class OneFlipAheadLevel {
  OneFlipAheadLevel({
    required this.requestedSeed,
    required this.seed,
    required this.difficulty,
    required this.title,
    required this.templateId,
    required this.templateName,
    required this.objective,
    required this.puzzle,
    required this.certifiedSolution,
    required Map<String, NodePoint> nodePositions,
    required Map<String, String> nodeLabels,
    required Map<String, String> pulseLabels,
    required this.collisionWitness,
  }) : nodePositions = Map<String, NodePoint>.unmodifiable(nodePositions),
       nodeLabels = Map<String, String>.unmodifiable(nodeLabels),
       pulseLabels = Map<String, String>.unmodifiable(pulseLabels);

  final int requestedSeed;
  final int seed;
  final PulseDifficulty difficulty;
  final String title;
  final String templateId;
  final String templateName;
  final String objective;
  final PulsePuzzle puzzle;
  final List<FlipCommand> certifiedSolution;
  final Map<String, NodePoint> nodePositions;
  final Map<String, String> nodeLabels;
  final Map<String, String> pulseLabels;
  final List<FlipCommand>? collisionWitness;

  bool get usedFallback => requestedSeed != seed;

  String get difficultyLabel => switch (difficulty) {
    PulseDifficulty.tutorial => 'Tutorial',
    PulseDifficulty.easy => 'Easy',
    PulseDifficulty.normal => 'Normal',
    PulseDifficulty.hard => 'Hard',
  };
}

final class OneFlipAheadPuzzleFactory {
  const OneFlipAheadPuzzleFactory({
    this.solver = const OneFlipAheadSolver(maxExploredPlans: 50000),
    this.candidateGate,
  });

  final OneFlipAheadSolver solver;
  final PulseCandidateGate? candidateGate;

  OneFlipAheadLevel generate(PulseDifficulty difficulty, int seed) {
    try {
      return _certify(difficulty, seed, requestedSeed: seed);
    } on ArgumentError {
      return _fallback(difficulty, seed);
    } on StateError {
      return _fallback(difficulty, seed);
    }
  }

  OneFlipAheadLevel _fallback(PulseDifficulty difficulty, int requestedSeed) {
    final fallbackSeed = switch (difficulty) {
      PulseDifficulty.tutorial => 101,
      PulseDifficulty.easy => 200,
      PulseDifficulty.normal => 300,
      PulseDifficulty.hard => 400,
    };
    if (requestedSeed == fallbackSeed) {
      throw StateError(
        'Known-good ${difficulty.name} seed $fallbackSeed was rejected',
      );
    }
    return _certify(difficulty, fallbackSeed, requestedSeed: requestedSeed);
  }

  OneFlipAheadLevel _certify(
    PulseDifficulty difficulty,
    int seed, {
    required int requestedSeed,
  }) {
    final draft = switch (difficulty) {
      PulseDifficulty.tutorial => _tutorial(seed),
      PulseDifficulty.easy => _easy(seed),
      PulseDifficulty.normal => _normal(seed),
      PulseDifficulty.hard => _hard(seed),
    };
    if (!(candidateGate?.call(difficulty, seed, draft.puzzle) ?? true)) {
      throw StateError('Seed $seed was rejected by a candidate filter');
    }
    final solution = solver.solve(draft.puzzle);
    if (solution.status != PulseSolveStatus.solved ||
        solution.minimumCommands == null ||
        solution.minimumCommands == 0) {
      throw StateError('Seed $seed did not produce a non-trivial solved board');
    }
    final certifiedPuzzle = draft.puzzle.withOptimalCommandCount(
      solution.minimumCommands!,
    );
    final level = OneFlipAheadLevel(
      requestedSeed: requestedSeed,
      seed: seed,
      difficulty: difficulty,
      title: draft.title,
      templateId: draft.templateId,
      templateName: draft.templateName,
      objective: draft.objective,
      puzzle: certifiedPuzzle,
      certifiedSolution: solution.commands,
      nodePositions: draft.nodePositions,
      nodeLabels: draft.nodeLabels,
      pulseLabels: draft.pulseLabels,
      collisionWitness: draft.collisionWitness,
    );
    const OneFlipAheadLevelValidator().validate(level);
    return level;
  }

  _LevelDraft _tutorial(int seed) {
    final puzzle = PulsePuzzle(
      nodes: const <PulseNode>[
        SourceNode('S', next: 'A'),
        SwitchNode(
          'A',
          left: 'LEFT',
          right: 'RIGHT',
          initialState: SwitchState.left,
        ),
        ExitNode('LEFT'),
        ExitNode('RIGHT'),
      ],
      pulses: const <PulseDefinition>[
        PulseDefinition(
          id: 'triangle-1',
          sourceId: 'S',
          launchBeat: 1,
          targetExitId: 'LEFT',
        ),
        PulseDefinition(
          id: 'circle-2',
          sourceId: 'S',
          launchBeat: 2,
          targetExitId: 'RIGHT',
        ),
      ],
      commandBudget: 2,
      horizon: 3,
    );
    return _LevelDraft(
      puzzle: puzzle,
      title: 'First Reversal',
      templateId: 'counter-club',
      templateName: 'Counter Club',
      objective: 'Send ▲1 LEFT, then ●2 RIGHT.',
      nodePositions: const <String, NodePoint>{
        'S': NodePoint(.08, .5),
        'A': NodePoint(.48, .5),
        'LEFT': NodePoint(.9, .25),
        'RIGHT': NodePoint(.9, .75),
      },
      nodeLabels: const <String, String>{
        'S': 'SOURCE',
        'A': 'A',
        'LEFT': 'LEFT · ▲1',
        'RIGHT': 'RIGHT · ●2',
      },
      pulseLabels: _pulseLabels,
    );
  }

  _LevelDraft _easy(int seed) {
    final template = seed.isEven
        ? _RouteTemplate.sunriseSplit
        : _RouteTemplate.boothSwitchback;
    final bStartsLeft = seed.isEven;
    final aStartsRight = seed.isOdd;
    final firstExit = bStartsLeft ? 'E2' : 'E1';
    final firstExitLabel = bStartsLeft ? 'LOW' : 'HIGH';
    final puzzle = PulsePuzzle(
      nodes: <PulseNode>[
        const SourceNode('S', next: 'A'),
        SwitchNode(
          'A',
          left: 'B',
          right: 'E3',
          initialState: aStartsRight ? SwitchState.right : SwitchState.left,
        ),
        SwitchNode(
          'B',
          left: 'E1',
          right: 'E2',
          initialState: bStartsLeft ? SwitchState.left : SwitchState.right,
        ),
        const ExitNode('E1'),
        const ExitNode('E2'),
        const ExitNode('E3'),
      ],
      pulses: <PulseDefinition>[
        PulseDefinition(
          id: 'triangle-1',
          sourceId: 'S',
          launchBeat: 1,
          targetExitId: firstExit,
        ),
        const PulseDefinition(
          id: 'circle-2',
          sourceId: 'S',
          launchBeat: 2,
          targetExitId: 'E3',
        ),
      ],
      commandBudget: 3,
      horizon: 3,
    );
    return _LevelDraft(
      puzzle: puzzle,
      title: template.title,
      templateId: template.id,
      templateName: template.name,
      objective: 'Send ▲1 $firstExitLabel and ●2 EAST.',
      nodePositions: template.positions,
      nodeLabels: <String, String>{
        'S': 'SOURCE',
        'A': 'A',
        'B': 'B',
        'E1': 'HIGH${firstExit == 'E1' ? ' · ▲1' : ''}',
        'E2': 'LOW${firstExit == 'E2' ? ' · ▲1' : ''}',
        'E3': 'EAST · ●2',
      },
      pulseLabels: _pulseLabels,
    );
  }

  _LevelDraft _normal(int seed) => _sharedMerge(
    seed,
    hard: false,
    template: seed.isEven
        ? _RouteTemplate.breakfastBraid
        : _RouteTemplate.cornerMerge,
  );

  _LevelDraft _hard(int seed) => _sharedMerge(
    seed,
    hard: true,
    template: switch (seed % 3) {
      0 => _RouteTemplate.rushHourRail,
      1 => _RouteTemplate.lateShiftLoop,
      _ => _RouteTemplate.serviceDiamond,
    },
  );

  _LevelDraft _sharedMerge(
    int seed, {
    required bool hard,
    required _RouteTemplate template,
  }) {
    final bStartsLeft = seed.isEven;
    final initialExit = bStartsLeft ? 'E1' : 'E2';
    final oppositeExit = bStartsLeft ? 'E2' : 'E1';
    final reverseTargets = seed % 4 >= 2;
    final firstExit = reverseTargets ? oppositeExit : initialExit;
    final secondExit = reverseTargets && !hard ? initialExit : oppositeExit;
    final fourthExit = initialExit;
    String exitLabel(String exit) => exit == 'E1' ? 'NORTH' : 'SOUTH';
    final firstLabel = exitLabel(firstExit);
    final secondLabel = exitLabel(secondExit);
    final fourthLabel = exitLabel(fourthExit);
    final pulses = <PulseDefinition>[
      PulseDefinition(
        id: 'triangle-1',
        sourceId: 'S1',
        launchBeat: 1,
        targetExitId: firstExit,
      ),
      PulseDefinition(
        id: 'circle-2',
        sourceId: 'S2',
        launchBeat: 2,
        targetExitId: secondExit,
      ),
      const PulseDefinition(
        id: 'diamond-3',
        sourceId: 'S1',
        launchBeat: 2,
        targetExitId: 'E3',
      ),
      if (hard)
        PulseDefinition(
          id: 'square-4',
          sourceId: 'S1',
          launchBeat: 4,
          targetExitId: fourthExit,
        ),
    ];
    final puzzle = PulsePuzzle(
      nodes: <PulseNode>[
        const SourceNode('S1', next: 'A'),
        const SourceNode('S2', next: 'T'),
        SwitchNode('A', left: 'M', right: 'E3', initialState: SwitchState.left),
        const TrackNode('T', next: 'M'),
        const MergeNode('M', next: 'B'),
        SwitchNode(
          'B',
          left: 'E1',
          right: 'E2',
          initialState: bStartsLeft ? SwitchState.left : SwitchState.right,
        ),
        const ExitNode('E1'),
        const ExitNode('E2'),
        const ExitNode('E3'),
      ],
      pulses: pulses,
      commandBudget: hard ? 4 : 3,
      horizon: hard ? 7 : 5,
    );
    final bTargets = <(int, String)>[
      (4, firstExit),
      (5, secondExit),
      if (hard) (7, fourthExit),
    ];
    var bState = bStartsLeft ? SwitchState.left : SwitchState.right;
    final bCommands = <FlipCommand>[];
    for (final (beat, target) in bTargets) {
      final wanted = target == 'E1' ? SwitchState.left : SwitchState.right;
      if (wanted != bState) {
        bCommands.add(FlipCommand(switchId: 'B', beat: beat));
        bState = wanted;
      }
    }
    final collisionWitness = <FlipCommand>[
      ...bCommands,
      if (hard) ...const <FlipCommand>[FlipCommand(switchId: 'A', beat: 5)],
    ];
    return _LevelDraft(
      puzzle: puzzle,
      title: template.title,
      templateId: template.id,
      templateName: template.name,
      objective: hard
          ? 'Route ▲1 $firstLabel, ●2 $secondLabel, ◆3 EAST, then ■4 $fourthLabel.'
          : 'Route ▲1 $firstLabel, ●2 $secondLabel, and ◆3 EAST.',
      nodePositions: template.positions,
      nodeLabels: <String, String>{
        'S1': 'SOURCE 1',
        'S2': 'SOURCE 2',
        'A': 'A',
        'T': '',
        'M': 'MERGE',
        'B': 'B',
        'E1': 'NORTH · ${_targetSymbols(pulses, 'E1')}',
        'E2': 'SOUTH · ${_targetSymbols(pulses, 'E2')}',
        'E3': 'EAST · ◆3',
      },
      pulseLabels: _pulseLabels,
      collisionWitness: collisionWitness,
    );
  }
}

final class OneFlipAheadLevelValidator {
  const OneFlipAheadLevelValidator({this.rules = const OneFlipAheadRules()});

  final OneFlipAheadRules rules;

  void validate(OneFlipAheadLevel level) {
    final puzzle = level.puzzle;
    final idle = rules.run(puzzle, const <FlipCommand>[]);
    if (idle.succeeded) {
      throw StateError('Generated boards must reject the idle policy');
    }
    final certified = rules.run(puzzle, level.certifiedSolution);
    if (!certified.succeeded) {
      throw StateError('Certified plan failed deterministic replay');
    }
    if (puzzle.optimalCommandCount != level.certifiedSolution.length) {
      throw StateError('Certified plan does not match the proven minimum');
    }
    if (level.difficulty != PulseDifficulty.tutorial &&
        level.certifiedSolution.length < 2) {
      throw StateError('Non-tutorial boards need two decision placements');
    }

    final usedSwitches = level.certifiedSolution
        .map((command) => command.switchId)
        .toSet();
    final switchIds = puzzle.switches.map((node) => node.id).toSet();
    if (!usedSwitches.containsAll(switchIds)) {
      throw StateError('Every displayed switch must affect a minimum plan');
    }

    final switchDecisionStates = <String, Set<SwitchState>>{};
    final movedPulses = <String>{};
    for (final snapshot in certified.snapshots) {
      for (final move in snapshot.moves) {
        movedPulses.add(move.pulseId);
        if (puzzle.nodes[move.from] case SwitchNode(:final id)) {
          switchDecisionStates
              .putIfAbsent(id, () => <SwitchState>{})
              .add(snapshot.switchStates[id]!);
        }
      }
    }
    if (level.difficulty != PulseDifficulty.tutorial &&
        !switchDecisionStates.values.any((states) => states.length > 1)) {
      throw StateError('A shared switch must serve both persistent states');
    }
    if (movedPulses.length != puzzle.pulses.length ||
        certified.snapshots.last.deliveredPulseIds.length !=
            puzzle.pulses.length) {
      throw StateError('Every pulse must affect and finish the certified run');
    }
    if (certified.snapshots.any((snapshot) => snapshot.moves.isEmpty)) {
      throw StateError('Every displayed beat must contain a pulse decision');
    }

    final probeResults = <PulseRunResult>[idle];
    for (var index = 0; index < level.certifiedSolution.length; index += 1) {
      final reduced = level.certifiedSolution.toList()..removeAt(index);
      final result = rules.run(puzzle, reduced);
      if (result.succeeded) {
        throw StateError('Every minimum-plan command must be consequential');
      }
      probeResults.add(result);
    }
    final observedExits = <String>{
      for (final pulse in puzzle.pulses) pulse.targetExitId,
      for (final result in probeResults) ?result.failure?.nodeId,
    };
    final exitIds = puzzle.nodes.values
        .whereType<ExitNode>()
        .map((node) => node.id)
        .toSet();
    if (!observedExits.containsAll(exitIds)) {
      throw StateError(
        'Every displayed exit must be a target or proven hazard',
      );
    }

    if (puzzle.commandBudget > level.certifiedSolution.length &&
        !_hasLegalExtraCommand(level)) {
      throw StateError('Spare command capacity must affect grade or outcome');
    }
    final witness = level.collisionWitness;
    if (witness != null &&
        rules.run(puzzle, witness).failure?.kind !=
            PulseFailureKind.collision) {
      throw StateError('Collision-sensitive board lost its collision witness');
    }
  }

  bool _hasLegalExtraCommand(OneFlipAheadLevel level) {
    final puzzle = level.puzzle;
    for (var beat = 1; beat <= puzzle.horizon; beat += 1) {
      for (final switchNode in puzzle.switches) {
        final command = FlipCommand(switchId: switchNode.id, beat: beat);
        if (level.certifiedSolution.contains(command)) {
          continue;
        }
        final expanded = <FlipCommand>[...level.certifiedSolution, command];
        final result = rules.run(puzzle, expanded);
        if (result.commandsRemaining !=
            puzzle.commandBudget - level.certifiedSolution.length) {
          return true;
        }
      }
    }
    return false;
  }
}

final class OneFlipAheadPolicyAudit {
  const OneFlipAheadPolicyAudit({this.rules = const OneFlipAheadRules()});

  final OneFlipAheadRules rules;

  void validateSuite(Iterable<OneFlipAheadLevel> levels) {
    final suite = levels.toList(growable: false);
    if (suite.isEmpty) {
      throw ArgumentError.value(levels, 'levels', 'Suite cannot be empty');
    }
    for (final policy in PulseSimplePolicy.values) {
      final loses = suite.any(
        (level) => !rules.run(level.puzzle, planFor(policy, level)).succeeded,
      );
      if (!loses) {
        throw StateError('${policy.name} dominates the validity suite');
      }
    }
  }

  List<FlipCommand> planFor(PulseSimplePolicy policy, OneFlipAheadLevel level) {
    final puzzle = level.puzzle;
    final switches = puzzle.switches.toList()
      ..sort((a, b) => a.id.compareTo(b.id));
    return switch (policy) {
      PulseSimplePolicy.noCommands => const <FlipCommand>[],
      PulseSimplePolicy.alwaysFirstSwitch => <FlipCommand>[
        for (
          var beat = 1;
          beat <= puzzle.horizon && beat <= puzzle.commandBudget;
          beat += 1
        )
          FlipCommand(switchId: switches.first.id, beat: beat),
      ],
      PulseSimplePolicy.fixedPosition => <FlipCommand>[
        for (final switchNode in switches)
          FlipCommand(switchId: switchNode.id, beat: 1),
      ],
      PulseSimplePolicy.targetBlind => <FlipCommand>[
        for (final switchNode in switches)
          FlipCommand(switchId: switchNode.id, beat: puzzle.horizon),
      ],
      PulseSimplePolicy.timingBlind => _timingBlind(level),
      PulseSimplePolicy.commandSpam => <FlipCommand>[
        for (var beat = 1; beat <= puzzle.horizon; beat += 1)
          for (final switchNode in switches)
            if ((beat - 1) * switches.length + switches.indexOf(switchNode) <
                puzzle.commandBudget)
              FlipCommand(switchId: switchNode.id, beat: beat),
      ],
    };
  }

  List<FlipCommand> _timingBlind(OneFlipAheadLevel level) {
    final nextBeat = <String, int>{};
    return <FlipCommand>[
      for (final command in level.certifiedSolution)
        FlipCommand(
          switchId: command.switchId,
          beat: nextBeat.update(
            command.switchId,
            (beat) => beat + 1,
            ifAbsent: () => 1,
          ),
        ),
    ];
  }
}

const Map<String, String> _pulseLabels = <String, String>{
  'triangle-1': '▲1',
  'circle-2': '●2',
  'diamond-3': '◆3',
  'square-4': '■4',
};

String _targetSymbols(List<PulseDefinition> pulses, String exitId) => pulses
    .where((pulse) => pulse.targetExitId == exitId)
    .map((pulse) => _pulseLabels[pulse.id]!)
    .join(' ');

final class _LevelDraft {
  const _LevelDraft({
    required this.puzzle,
    required this.title,
    required this.templateId,
    required this.templateName,
    required this.objective,
    required this.nodePositions,
    required this.nodeLabels,
    required this.pulseLabels,
    this.collisionWitness,
  });

  final PulsePuzzle puzzle;
  final String title;
  final String templateId;
  final String templateName;
  final String objective;
  final Map<String, NodePoint> nodePositions;
  final Map<String, String> nodeLabels;
  final Map<String, String> pulseLabels;
  final List<FlipCommand>? collisionWitness;
}

final class _RouteTemplate {
  const _RouteTemplate({
    required this.id,
    required this.name,
    required this.title,
    required this.positions,
  });

  final String id;
  final String name;
  final String title;
  final Map<String, NodePoint> positions;

  static const sunriseSplit = _RouteTemplate(
    id: 'sunrise-split',
    name: 'Sunrise Split',
    title: 'Sunrise Split',
    positions: <String, NodePoint>{
      'S': NodePoint(.05, .52),
      'A': NodePoint(.29, .52),
      'B': NodePoint(.57, .31),
      'E1': NodePoint(.92, .13),
      'E2': NodePoint(.92, .42),
      'E3': NodePoint(.76, .79),
    },
  );

  static const boothSwitchback = _RouteTemplate(
    id: 'booth-switchback',
    name: 'Booth Switchback',
    title: 'Booth Switchback',
    positions: <String, NodePoint>{
      'S': NodePoint(.05, .48),
      'A': NodePoint(.3, .48),
      'B': NodePoint(.58, .69),
      'E1': NodePoint(.92, .58),
      'E2': NodePoint(.92, .86),
      'E3': NodePoint(.76, .18),
    },
  );

  static const breakfastBraid = _RouteTemplate(
    id: 'breakfast-braid',
    name: 'Breakfast Braid',
    title: 'Breakfast Braid',
    positions: <String, NodePoint>{
      'S1': NodePoint(.04, .22),
      'S2': NodePoint(.04, .77),
      'A': NodePoint(.25, .22),
      'T': NodePoint(.27, .77),
      'M': NodePoint(.48, .5),
      'B': NodePoint(.69, .5),
      'E1': NodePoint(.94, .28),
      'E2': NodePoint(.94, .7),
      'E3': NodePoint(.54, .08),
    },
  );

  static const cornerMerge = _RouteTemplate(
    id: 'corner-merge',
    name: 'Corner Merge',
    title: 'Corner Merge',
    positions: <String, NodePoint>{
      'S1': NodePoint(.04, .16),
      'S2': NodePoint(.04, .66),
      'A': NodePoint(.26, .28),
      'T': NodePoint(.27, .78),
      'M': NodePoint(.48, .64),
      'B': NodePoint(.7, .46),
      'E1': NodePoint(.94, .17),
      'E2': NodePoint(.94, .75),
      'E3': NodePoint(.55, .1),
    },
  );

  static const rushHourRail = _RouteTemplate(
    id: 'rush-hour-rail',
    name: 'Rush Hour Rail',
    title: 'Rush Hour Rail',
    positions: <String, NodePoint>{
      'S1': NodePoint(.04, .34),
      'S2': NodePoint(.04, .79),
      'A': NodePoint(.27, .34),
      'T': NodePoint(.3, .76),
      'M': NodePoint(.5, .58),
      'B': NodePoint(.7, .58),
      'E1': NodePoint(.94, .3),
      'E2': NodePoint(.94, .78),
      'E3': NodePoint(.54, .08),
    },
  );

  static const lateShiftLoop = _RouteTemplate(
    id: 'late-shift-loop',
    name: 'Late Shift Loop',
    title: 'Late Shift Loop',
    positions: <String, NodePoint>{
      'S1': NodePoint(.04, .14),
      'S2': NodePoint(.04, .7),
      'A': NodePoint(.29, .2),
      'T': NodePoint(.3, .72),
      'M': NodePoint(.5, .48),
      'B': NodePoint(.7, .38),
      'E1': NodePoint(.94, .13),
      'E2': NodePoint(.94, .63),
      'E3': NodePoint(.57, .08),
    },
  );

  static const serviceDiamond = _RouteTemplate(
    id: 'service-diamond',
    name: 'Service Diamond',
    title: 'Service Diamond',
    positions: <String, NodePoint>{
      'S1': NodePoint(.04, .25),
      'S2': NodePoint(.04, .77),
      'A': NodePoint(.26, .37),
      'T': NodePoint(.28, .69),
      'M': NodePoint(.48, .53),
      'B': NodePoint(.69, .53),
      'E1': NodePoint(.94, .22),
      'E2': NodePoint(.94, .8),
      'E3': NodePoint(.52, .08),
    },
  );
}
