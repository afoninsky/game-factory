import 'one_flip_ahead_rules.dart';

enum PulseDifficulty { tutorial, easy, normal, hard }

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
    required this.seed,
    required this.difficulty,
    required this.title,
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

  final int seed;
  final PulseDifficulty difficulty;
  final String title;
  final String objective;
  final PulsePuzzle puzzle;
  final List<FlipCommand> certifiedSolution;
  final Map<String, NodePoint> nodePositions;
  final Map<String, String> nodeLabels;
  final Map<String, String> pulseLabels;
  final List<FlipCommand>? collisionWitness;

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
  });

  final OneFlipAheadSolver solver;

  OneFlipAheadLevel generate(PulseDifficulty difficulty, int seed) {
    final draft = switch (difficulty) {
      PulseDifficulty.tutorial => _tutorial(seed),
      PulseDifficulty.easy => _easy(seed),
      PulseDifficulty.normal => _normal(seed),
      PulseDifficulty.hard => _hard(seed),
    };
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
      seed: seed,
      difficulty: difficulty,
      title: draft.title,
      objective: draft.objective,
      puzzle: certifiedPuzzle,
      certifiedSolution: solution.commands,
      nodePositions: draft.nodePositions,
      nodeLabels: draft.nodeLabels,
      pulseLabels: draft.pulseLabels,
      collisionWitness: draft.collisionWitness,
    );
    _validate(level);
    return level;
  }

  void _validate(OneFlipAheadLevel level) {
    const rules = OneFlipAheadRules();
    if (rules.run(level.puzzle, const <FlipCommand>[]).succeeded) {
      throw StateError('Generated boards must reject the idle policy');
    }
    if (!rules.run(level.puzzle, level.certifiedSolution).succeeded) {
      throw StateError('Certified plan failed deterministic replay');
    }
    final usedSwitches = level.certifiedSolution
        .map((command) => command.switchId)
        .toSet();
    if (usedSwitches.length != level.puzzle.switches.length) {
      throw StateError('Every displayed switch must affect the certified plan');
    }
    final witness = level.collisionWitness;
    if (witness != null &&
        rules.run(level.puzzle, witness).failure?.kind !=
            PulseFailureKind.collision) {
      throw StateError('Collision-sensitive board lost its collision witness');
    }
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
    final bStartsLeft = seed.isEven;
    final firstExit = bStartsLeft ? 'E2' : 'E1';
    final firstExitLabel = bStartsLeft ? 'LOW' : 'HIGH';
    final puzzle = PulsePuzzle(
      nodes: <PulseNode>[
        const SourceNode('S', next: 'A'),
        SwitchNode('A', left: 'B', right: 'E3', initialState: SwitchState.left),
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
      title: 'Crossed Intent',
      objective: 'Send ▲1 $firstExitLabel and ●2 EAST.',
      nodePositions: const <String, NodePoint>{
        'S': NodePoint(.06, .52),
        'A': NodePoint(.3, .52),
        'B': NodePoint(.58, .34),
        'E1': NodePoint(.9, .16),
        'E2': NodePoint(.9, .43),
        'E3': NodePoint(.75, .78),
      },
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

  _LevelDraft _normal(int seed) => _sharedMerge(seed, hard: false);

  _LevelDraft _hard(int seed) => _sharedMerge(seed, hard: true);

  _LevelDraft _sharedMerge(int seed, {required bool hard}) {
    final bStartsLeft = seed.isEven;
    final firstExit = bStartsLeft ? 'E1' : 'E2';
    final secondExit = bStartsLeft ? 'E2' : 'E1';
    final firstLabel = bStartsLeft ? 'NORTH' : 'SOUTH';
    final secondLabel = bStartsLeft ? 'SOUTH' : 'NORTH';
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
          targetExitId: firstExit,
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
    final bFlipBeat = 5;
    final collisionWitness = <FlipCommand>[
      FlipCommand(switchId: 'B', beat: bFlipBeat),
      if (hard) ...const <FlipCommand>[
        FlipCommand(switchId: 'A', beat: 5),
        FlipCommand(switchId: 'B', beat: 7),
      ],
    ];
    return _LevelDraft(
      puzzle: puzzle,
      title: hard ? 'Double Reversal' : 'Collision Window',
      objective: hard
          ? 'Route ▲1 $firstLabel, ●2 $secondLabel, ◆3 EAST, then ■4 $firstLabel.'
          : 'Route ▲1 $firstLabel, ●2 $secondLabel, and ◆3 EAST.',
      nodePositions: const <String, NodePoint>{
        'S1': NodePoint(.05, .24),
        'S2': NodePoint(.05, .76),
        'A': NodePoint(.27, .24),
        'T': NodePoint(.27, .76),
        'M': NodePoint(.49, .5),
        'B': NodePoint(.68, .5),
        'E1': NodePoint(.93, .3),
        'E2': NodePoint(.93, .67),
        'E3': NodePoint(.55, .08),
      },
      nodeLabels: <String, String>{
        'S1': 'SOURCE 1',
        'S2': 'SOURCE 2',
        'A': 'A',
        'T': '',
        'M': 'MERGE',
        'B': 'B',
        'E1':
            'NORTH${firstExit == 'E1' ? ' · ▲1${hard ? ' ■4' : ''}' : ' · ●2'}',
        'E2':
            'SOUTH${firstExit == 'E2' ? ' · ▲1${hard ? ' ■4' : ''}' : ' · ●2'}',
        'E3': 'EAST · ◆3',
      },
      pulseLabels: _pulseLabels,
      collisionWitness: collisionWitness,
    );
  }
}

const Map<String, String> _pulseLabels = <String, String>{
  'triangle-1': '▲1',
  'circle-2': '●2',
  'diamond-3': '◆3',
  'square-4': '■4',
};

final class _LevelDraft {
  const _LevelDraft({
    required this.puzzle,
    required this.title,
    required this.objective,
    required this.nodePositions,
    required this.nodeLabels,
    required this.pulseLabels,
    this.collisionWitness,
  });

  final PulsePuzzle puzzle;
  final String title;
  final String objective;
  final Map<String, NodePoint> nodePositions;
  final Map<String, String> nodeLabels;
  final Map<String, String> pulseLabels;
  final List<FlipCommand>? collisionWitness;
}
