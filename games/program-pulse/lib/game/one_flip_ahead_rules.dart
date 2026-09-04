enum SwitchState { left, right }

sealed class PulseNode {
  const PulseNode(this.id);

  final String id;
}

final class SourceNode extends PulseNode {
  const SourceNode(super.id, {required this.next});

  final String next;
}

final class TrackNode extends PulseNode {
  const TrackNode(super.id, {required this.next});

  final String next;
}

final class MergeNode extends PulseNode {
  const MergeNode(super.id, {required this.next});

  final String next;
}

final class SwitchNode extends PulseNode {
  const SwitchNode(
    super.id, {
    required this.left,
    required this.right,
    required this.initialState,
  });

  final String left;
  final String right;
  final SwitchState initialState;
}

final class ExitNode extends PulseNode {
  const ExitNode(super.id);
}

final class PulseDefinition {
  const PulseDefinition({
    required this.id,
    required this.sourceId,
    required this.launchBeat,
    required this.targetExitId,
  });

  final String id;
  final String sourceId;
  final int launchBeat;
  final String targetExitId;
}

final class FlipCommand {
  const FlipCommand({required this.switchId, required this.beat});

  final String switchId;
  final int beat;

  @override
  bool operator ==(Object other) {
    return other is FlipCommand &&
        other.switchId == switchId &&
        other.beat == beat;
  }

  @override
  int get hashCode => Object.hash(switchId, beat);
}

final class PulsePuzzle {
  factory PulsePuzzle({
    required Iterable<PulseNode> nodes,
    required Iterable<PulseDefinition> pulses,
    required int commandBudget,
    required int horizon,
    int? optimalCommandCount,
  }) {
    final indexedNodes = <String, PulseNode>{};
    for (final node in nodes) {
      if (node.id.isEmpty || indexedNodes.containsKey(node.id)) {
        throw ArgumentError.value(node.id, 'nodes', 'IDs must be unique');
      }
      indexedNodes[node.id] = node;
    }
    final sortedPulses = pulses.toList()
      ..sort((a, b) {
        final launchOrder = a.launchBeat.compareTo(b.launchBeat);
        return launchOrder != 0 ? launchOrder : a.id.compareTo(b.id);
      });
    final puzzle = PulsePuzzle._(
      nodes: Map<String, PulseNode>.unmodifiable(indexedNodes),
      pulses: List<PulseDefinition>.unmodifiable(sortedPulses),
      commandBudget: commandBudget,
      horizon: horizon,
      optimalCommandCount: optimalCommandCount,
    );
    puzzle._validate();
    return puzzle;
  }

  const PulsePuzzle._({
    required this.nodes,
    required this.pulses,
    required this.commandBudget,
    required this.horizon,
    required this.optimalCommandCount,
  });

  final Map<String, PulseNode> nodes;
  final List<PulseDefinition> pulses;
  final int commandBudget;
  final int horizon;
  final int? optimalCommandCount;

  Iterable<SwitchNode> get switches => nodes.values.whereType<SwitchNode>();

  PulsePuzzle withOptimalCommandCount(int count) {
    return PulsePuzzle(
      nodes: nodes.values,
      pulses: pulses,
      commandBudget: commandBudget,
      horizon: horizon,
      optimalCommandCount: count,
    );
  }

  void _validate() {
    if (nodes.isEmpty) {
      throw ArgumentError.value(nodes, 'nodes', 'A puzzle needs nodes');
    }
    if (pulses.isEmpty) {
      throw ArgumentError.value(pulses, 'pulses', 'A puzzle needs pulses');
    }
    if (commandBudget < 0) {
      throw ArgumentError.value(commandBudget, 'commandBudget');
    }
    if (horizon < 1) {
      throw ArgumentError.value(horizon, 'horizon');
    }
    if (optimalCommandCount case final count?) {
      if (count < 0 || count > commandBudget) {
        throw ArgumentError.value(count, 'optimalCommandCount');
      }
    }

    final incoming = <String, int>{for (final id in nodes.keys) id: 0};
    for (final node in nodes.values) {
      for (final target in _outgoing(node)) {
        if (!nodes.containsKey(target)) {
          throw ArgumentError('Node ${node.id} targets unknown node $target');
        }
        incoming[target] = incoming[target]! + 1;
      }
    }

    for (final node in nodes.values) {
      final count = incoming[node.id]!;
      switch (node) {
        case SourceNode():
          if (count != 0) {
            throw ArgumentError('Source ${node.id} must have no input');
          }
        case TrackNode():
          if (count != 1) {
            throw ArgumentError('Track ${node.id} must have one input');
          }
        case MergeNode():
          if (count != 2) {
            throw ArgumentError('Merge ${node.id} must have two inputs');
          }
        case SwitchNode():
          if (count != 1 || node.left == node.right) {
            throw ArgumentError(
              'Switch ${node.id} needs one input and distinct outputs',
            );
          }
        case ExitNode():
          if (count < 1) {
            throw ArgumentError('Exit ${node.id} must have an input');
          }
      }
    }

    _validateAcyclic();
    _validateReachability();
    _validatePulses();
  }

  void _validateAcyclic() {
    final states = <String, int>{};

    void visit(String id) {
      switch (states[id]) {
        case 1:
          throw ArgumentError('The routing graph must be acyclic');
        case 2:
          return;
      }
      states[id] = 1;
      for (final target in _outgoing(nodes[id]!)) {
        visit(target);
      }
      states[id] = 2;
    }

    for (final id in nodes.keys) {
      visit(id);
    }
  }

  void _validateReachability() {
    final pending = nodes.values
        .whereType<SourceNode>()
        .map((node) => node.id)
        .toList();
    if (pending.isEmpty) {
      throw ArgumentError('A puzzle needs at least one source');
    }
    final reached = <String>{};
    while (pending.isNotEmpty) {
      final id = pending.removeLast();
      if (!reached.add(id)) {
        continue;
      }
      pending.addAll(_outgoing(nodes[id]!));
    }
    if (reached.length != nodes.length) {
      throw ArgumentError('Every node must be reachable from a source');
    }
  }

  void _validatePulses() {
    final pulseIds = <String>{};
    final launches = <String>{};
    final usedSources = <String>{};
    for (final pulse in pulses) {
      if (pulse.id.isEmpty || !pulseIds.add(pulse.id)) {
        throw ArgumentError.value(pulse.id, 'pulses', 'IDs must be unique');
      }
      if (nodes[pulse.sourceId] is! SourceNode) {
        throw ArgumentError('${pulse.id} needs a valid source');
      }
      if (nodes[pulse.targetExitId] is! ExitNode) {
        throw ArgumentError('${pulse.id} needs a valid target exit');
      }
      if (pulse.launchBeat < 1 || pulse.launchBeat > horizon) {
        throw ArgumentError('${pulse.id} launches outside the horizon');
      }
      if (!launches.add('${pulse.sourceId}:${pulse.launchBeat}')) {
        throw ArgumentError('A source can launch only one pulse per beat');
      }
      usedSources.add(pulse.sourceId);
    }
    final sourceIds = nodes.values
        .whereType<SourceNode>()
        .map((node) => node.id)
        .toSet();
    if (!usedSources.containsAll(sourceIds)) {
      throw ArgumentError('Every source must launch at least one pulse');
    }
  }
}

enum PulseFailureKind { collision, wrongExit, deadline }

final class PulseFailure {
  const PulseFailure({
    required this.kind,
    required this.beat,
    required this.pulseIds,
    this.nodeId,
    this.expectedExitId,
  });

  final PulseFailureKind kind;
  final int beat;
  final List<String> pulseIds;
  final String? nodeId;
  final String? expectedExitId;
}

final class PulseMove {
  const PulseMove({
    required this.pulseId,
    required this.from,
    required this.to,
  });

  final String pulseId;
  final String from;
  final String to;
}

final class BeatSnapshot {
  BeatSnapshot({
    required this.beat,
    required Iterable<String> flippedSwitchIds,
    required Map<String, SwitchState> switchStates,
    required Map<String, String> pulsePositions,
    required Iterable<String> deliveredPulseIds,
    required Iterable<PulseMove> moves,
    required this.failure,
  }) : flippedSwitchIds = Set<String>.unmodifiable(flippedSwitchIds),
       switchStates = Map<String, SwitchState>.unmodifiable(switchStates),
       pulsePositions = Map<String, String>.unmodifiable(pulsePositions),
       deliveredPulseIds = Set<String>.unmodifiable(deliveredPulseIds),
       moves = List<PulseMove>.unmodifiable(moves);

  final int beat;
  final Set<String> flippedSwitchIds;
  final Map<String, SwitchState> switchStates;
  final Map<String, String> pulsePositions;
  final Set<String> deliveredPulseIds;
  final List<PulseMove> moves;
  final PulseFailure? failure;
}

final class PulseRunResult {
  PulseRunResult({
    required this.succeeded,
    required this.resultBeat,
    required this.commandsUsed,
    required this.commandsRemaining,
    required this.optimalProgram,
    required Iterable<BeatSnapshot> snapshots,
    required this.failure,
  }) : snapshots = List<BeatSnapshot>.unmodifiable(snapshots);

  final bool succeeded;
  final int resultBeat;
  final int commandsUsed;
  final int commandsRemaining;
  final bool? optimalProgram;
  final List<BeatSnapshot> snapshots;
  final PulseFailure? failure;

  BeatSnapshot snapshotAt(int beat) {
    if (beat < 1 || beat > snapshots.length) {
      throw RangeError.range(beat, 1, snapshots.length, 'beat');
    }
    return snapshots[beat - 1];
  }
}

final class OneFlipAheadRules {
  const OneFlipAheadRules();

  PulseRunResult run(PulsePuzzle puzzle, Iterable<FlipCommand> commands) {
    return _run(puzzle, commands, enforceCommandBudget: true);
  }

  /// Runs the same deterministic rules for both live presentation modes.
  ///
  /// The puzzle command budget remains solver and efficiency metadata. Live
  /// play accepts one final orientation per switch and beat so an invisible
  /// depleted planning budget can never reject a direct touch.
  PulseRunResult runLive(PulsePuzzle puzzle, Iterable<FlipCommand> commands) {
    return _run(puzzle, commands, enforceCommandBudget: false);
  }

  PulseRunResult _run(
    PulsePuzzle puzzle,
    Iterable<FlipCommand> commands, {
    required bool enforceCommandBudget,
  }) {
    final plan = List<FlipCommand>.unmodifiable(commands);
    _validatePlan(puzzle, plan, enforceCommandBudget: enforceCommandBudget);
    final byBeat = <int, List<FlipCommand>>{};
    for (final command in plan) {
      byBeat.putIfAbsent(command.beat, () => <FlipCommand>[]).add(command);
    }
    for (final commands in byBeat.values) {
      commands.sort((a, b) => a.switchId.compareTo(b.switchId));
    }

    final switchStates = <String, SwitchState>{
      for (final node in puzzle.switches) node.id: node.initialState,
    };
    final active = <String, String>{};
    final delivered = <String>{};
    final snapshots = <BeatSnapshot>[];

    for (var beat = 1; beat <= puzzle.horizon; beat += 1) {
      final flips = byBeat[beat] ?? const <FlipCommand>[];
      for (final command in flips) {
        switchStates[command.switchId] =
            switchStates[command.switchId] == SwitchState.left
            ? SwitchState.right
            : SwitchState.left;
      }
      for (final pulse in puzzle.pulses.where(
        (pulse) => pulse.launchBeat == beat,
      )) {
        active[pulse.id] = pulse.sourceId;
      }

      final moves = <PulseMove>[];
      for (final pulseId in active.keys.toList()..sort()) {
        final from = active[pulseId]!;
        moves.add(
          PulseMove(
            pulseId: pulseId,
            from: from,
            to: _nextNode(puzzle.nodes[from]!, switchStates),
          ),
        );
      }
      final movedPositions = <String, String>{
        for (final move in moves) move.pulseId: move.to,
      };

      final collision = _collisionFailure(beat, movedPositions);
      final wrongExit = collision == null
          ? _wrongExitFailure(beat, puzzle, movedPositions)
          : null;
      final movementFailure = collision ?? wrongExit;
      if (movementFailure != null) {
        snapshots.add(
          BeatSnapshot(
            beat: beat,
            flippedSwitchIds: flips.map((command) => command.switchId),
            switchStates: switchStates,
            pulsePositions: movedPositions,
            deliveredPulseIds: delivered,
            moves: moves,
            failure: movementFailure,
          ),
        );
        return _result(
          puzzle: puzzle,
          plan: plan,
          snapshots: snapshots,
          succeeded: false,
          resultBeat: beat,
          failure: movementFailure,
        );
      }

      active
        ..clear()
        ..addAll(movedPositions);
      for (final pulse in puzzle.pulses) {
        if (puzzle.nodes[active[pulse.id]] is ExitNode) {
          delivered.add(pulse.id);
          active.remove(pulse.id);
        }
      }

      PulseFailure? deadline;
      if (beat == puzzle.horizon && delivered.length != puzzle.pulses.length) {
        final undelivered =
            puzzle.pulses
                .map((pulse) => pulse.id)
                .where((id) => !delivered.contains(id))
                .toList()
              ..sort();
        deadline = PulseFailure(
          kind: PulseFailureKind.deadline,
          beat: beat,
          pulseIds: List<String>.unmodifiable(undelivered),
        );
      }

      snapshots.add(
        BeatSnapshot(
          beat: beat,
          flippedSwitchIds: flips.map((command) => command.switchId),
          switchStates: switchStates,
          pulsePositions: active,
          deliveredPulseIds: delivered,
          moves: moves,
          failure: deadline,
        ),
      );
      if (delivered.length == puzzle.pulses.length) {
        return _result(
          puzzle: puzzle,
          plan: plan,
          snapshots: snapshots,
          succeeded: true,
          resultBeat: beat,
        );
      }
      if (deadline != null) {
        return _result(
          puzzle: puzzle,
          plan: plan,
          snapshots: snapshots,
          succeeded: false,
          resultBeat: beat,
          failure: deadline,
        );
      }
    }
    throw StateError('A finite run must produce a result');
  }

  void _validatePlan(
    PulsePuzzle puzzle,
    List<FlipCommand> commands, {
    required bool enforceCommandBudget,
  }) {
    if (enforceCommandBudget && commands.length > puzzle.commandBudget) {
      throw ArgumentError('Plan exceeds the command budget');
    }
    final placements = <String>{};
    for (final command in commands) {
      if (puzzle.nodes[command.switchId] is! SwitchNode) {
        throw ArgumentError('Unknown switch ${command.switchId}');
      }
      if (command.beat < 1 || command.beat > puzzle.horizon) {
        throw ArgumentError('Command beat is outside the horizon');
      }
      if (!placements.add('${command.beat}:${command.switchId}')) {
        throw ArgumentError('A switch can flip only once per beat');
      }
    }
  }

  String _nextNode(PulseNode node, Map<String, SwitchState> states) {
    return switch (node) {
      SourceNode(:final next) => next,
      TrackNode(:final next) => next,
      MergeNode(:final next) => next,
      SwitchNode(:final id, :final left, :final right) =>
        states[id] == SwitchState.left ? left : right,
      ExitNode() => throw StateError('Delivered pulses cannot move'),
    };
  }

  PulseFailure? _collisionFailure(int beat, Map<String, String> positions) {
    final occupants = <String, List<String>>{};
    for (final entry in positions.entries) {
      occupants.putIfAbsent(entry.value, () => <String>[]).add(entry.key);
    }
    final collisionNodes =
        occupants.keys.where((id) => occupants[id]!.length > 1).toList()
          ..sort();
    if (collisionNodes.isEmpty) {
      return null;
    }
    final nodeId = collisionNodes.first;
    final pulseIds = occupants[nodeId]!..sort();
    return PulseFailure(
      kind: PulseFailureKind.collision,
      beat: beat,
      pulseIds: List<String>.unmodifiable(pulseIds),
      nodeId: nodeId,
    );
  }

  PulseFailure? _wrongExitFailure(
    int beat,
    PulsePuzzle puzzle,
    Map<String, String> positions,
  ) {
    final pulseById = <String, PulseDefinition>{
      for (final pulse in puzzle.pulses) pulse.id: pulse,
    };
    for (final pulseId in positions.keys.toList()..sort()) {
      final nodeId = positions[pulseId]!;
      if (puzzle.nodes[nodeId] is ExitNode &&
          pulseById[pulseId]!.targetExitId != nodeId) {
        return PulseFailure(
          kind: PulseFailureKind.wrongExit,
          beat: beat,
          pulseIds: List<String>.unmodifiable(<String>[pulseId]),
          nodeId: nodeId,
          expectedExitId: pulseById[pulseId]!.targetExitId,
        );
      }
    }
    return null;
  }

  PulseRunResult _result({
    required PulsePuzzle puzzle,
    required List<FlipCommand> plan,
    required List<BeatSnapshot> snapshots,
    required bool succeeded,
    required int resultBeat,
    PulseFailure? failure,
  }) {
    final minimum = puzzle.optimalCommandCount;
    return PulseRunResult(
      succeeded: succeeded,
      resultBeat: resultBeat,
      commandsUsed: plan.length,
      commandsRemaining: puzzle.commandBudget - plan.length,
      optimalProgram: succeeded && minimum != null
          ? plan.length == minimum
          : null,
      snapshots: snapshots,
      failure: failure,
    );
  }
}

enum PulseSolveStatus { solved, unsolved, searchLimitReached }

final class PulseSolveResult {
  PulseSolveResult({
    required this.status,
    required Iterable<FlipCommand> commands,
    required this.exploredPlans,
  }) : commands = List<FlipCommand>.unmodifiable(commands);

  final PulseSolveStatus status;
  final List<FlipCommand> commands;
  final int exploredPlans;

  int? get minimumCommands =>
      status == PulseSolveStatus.solved ? commands.length : null;
}

final class OneFlipAheadSolver {
  const OneFlipAheadSolver({this.maxExploredPlans = 100000});

  final int maxExploredPlans;

  PulseSolveResult solve(PulsePuzzle puzzle) {
    if (maxExploredPlans < 1) {
      throw ArgumentError.value(maxExploredPlans, 'maxExploredPlans');
    }
    final placements = <FlipCommand>[
      for (var beat = 1; beat <= puzzle.horizon; beat += 1)
        for (final switchNode
            in puzzle.switches.toList()..sort((a, b) => a.id.compareTo(b.id)))
          FlipCommand(switchId: switchNode.id, beat: beat),
    ];
    const rules = OneFlipAheadRules();
    var explored = 0;
    var limitReached = false;
    List<FlipCommand>? solution;

    bool inspect(List<FlipCommand> commands) {
      if (explored >= maxExploredPlans) {
        limitReached = true;
        return true;
      }
      explored += 1;
      final result = rules.run(puzzle, commands);
      if (result.succeeded) {
        solution = List<FlipCommand>.of(commands);
        return true;
      }
      return false;
    }

    bool search(int start, int remaining, List<FlipCommand> selected) {
      if (remaining == 0) {
        return inspect(selected);
      }
      for (
        var index = start;
        index <= placements.length - remaining;
        index += 1
      ) {
        selected.add(placements[index]);
        if (search(index + 1, remaining - 1, selected)) {
          return true;
        }
        selected.removeLast();
      }
      return false;
    }

    for (
      var commandCount = 0;
      commandCount <= puzzle.commandBudget;
      commandCount += 1
    ) {
      if (search(0, commandCount, <FlipCommand>[])) {
        break;
      }
    }
    if (solution != null) {
      return PulseSolveResult(
        status: PulseSolveStatus.solved,
        commands: solution!,
        exploredPlans: explored,
      );
    }
    return PulseSolveResult(
      status: limitReached
          ? PulseSolveStatus.searchLimitReached
          : PulseSolveStatus.unsolved,
      commands: const <FlipCommand>[],
      exploredPlans: explored,
    );
  }
}

Iterable<String> _outgoing(PulseNode node) sync* {
  switch (node) {
    case SourceNode(:final next) ||
        TrackNode(:final next) ||
        MergeNode(:final next):
      yield next;
    case SwitchNode(:final left, :final right):
      yield left;
      yield right;
    case ExitNode():
      return;
  }
}
