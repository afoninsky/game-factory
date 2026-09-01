import 'dart:collection';

enum ForgeDirection { north, east, south, west }

extension ForgeDirectionGeometry on ForgeDirection {
  int get rowDelta => switch (this) {
    ForgeDirection.north => -1,
    ForgeDirection.east => 0,
    ForgeDirection.south => 1,
    ForgeDirection.west => 0,
  };

  int get columnDelta => switch (this) {
    ForgeDirection.north => 0,
    ForgeDirection.east => 1,
    ForgeDirection.south => 0,
    ForgeDirection.west => -1,
  };

  ForgeDirection get opposite =>
      ForgeDirection.values[(index + 2) % ForgeDirection.values.length];
}

class ForgeCell implements Comparable<ForgeCell> {
  const ForgeCell(this.row, this.column);

  final int row;
  final int column;

  ForgeCell step(ForgeDirection direction) =>
      ForgeCell(row + direction.rowDelta, column + direction.columnDelta);

  ForgeDirection directionTo(ForgeCell other) {
    for (final direction in ForgeDirection.values) {
      if (step(direction) == other) {
        return direction;
      }
    }
    throw ArgumentError('$this and $other are not adjacent.');
  }

  Map<String, int> toJson() => <String, int>{'r': row, 'c': column};

  factory ForgeCell.fromJson(Object? value) {
    if (value is! Map<String, Object?> ||
        value['r'] is! int ||
        value['c'] is! int) {
      throw const FormatException('A route cell needs integer coordinates.');
    }
    return ForgeCell(value['r']! as int, value['c']! as int);
  }

  @override
  int compareTo(ForgeCell other) {
    final rowOrder = row.compareTo(other.row);
    return rowOrder == 0 ? column.compareTo(other.column) : rowOrder;
  }

  @override
  bool operator ==(Object other) =>
      other is ForgeCell && row == other.row && column == other.column;

  @override
  int get hashCode => Object.hash(row, column);

  @override
  String toString() => '($row,$column)';
}

class ForgePassage implements Comparable<ForgePassage> {
  ForgePassage(ForgeCell first, ForgeCell second)
    : assert(
        (first.row - second.row).abs() + (first.column - second.column).abs() ==
            1,
      ),
      a = first.compareTo(second) <= 0 ? first : second,
      b = first.compareTo(second) <= 0 ? second : first;

  final ForgeCell a;
  final ForgeCell b;

  List<int> toJson() => <int>[a.row, a.column, b.row, b.column];

  factory ForgePassage.fromJson(Object? value) {
    if (value is! List<Object?> ||
        value.length != 4 ||
        value.any((coordinate) => coordinate is! int)) {
      throw const FormatException('A passage needs four integer coordinates.');
    }
    return ForgePassage(
      ForgeCell(value[0]! as int, value[1]! as int),
      ForgeCell(value[2]! as int, value[3]! as int),
    );
  }

  @override
  int compareTo(ForgePassage other) {
    final firstOrder = a.compareTo(other.a);
    return firstOrder == 0 ? b.compareTo(other.b) : firstOrder;
  }

  @override
  bool operator ==(Object other) =>
      other is ForgePassage && a == other.a && b == other.b;

  @override
  int get hashCode => Object.hash(a, b);
}

enum ForgePieceKind { straight, corner }

class ForgePiece {
  const ForgePiece(this.kind, this.rotation);

  final ForgePieceKind kind;
  final int rotation;

  int get normalizedRotation => rotation % rotationCount;

  int get rotationCount => kind == ForgePieceKind.straight ? 2 : 4;

  Set<ForgeDirection> get ports {
    final index = normalizedRotation;
    if (kind == ForgePieceKind.straight) {
      return index == 0
          ? <ForgeDirection>{ForgeDirection.east, ForgeDirection.west}
          : <ForgeDirection>{ForgeDirection.north, ForgeDirection.south};
    }
    return <ForgeDirection>{
      ForgeDirection.values[index],
      ForgeDirection.values[(index + 1) % ForgeDirection.values.length],
    };
  }

  ForgePiece rotated([int turns = 1]) =>
      ForgePiece(kind, (normalizedRotation + turns) % rotationCount);
}

enum ForgeDifficulty { easy, medium, hard }

extension ForgeDifficultyRules on ForgeDifficulty {
  int get boardSize => switch (this) {
    ForgeDifficulty.easy => 5,
    ForgeDifficulty.medium => 6,
    ForgeDifficulty.hard => 7,
  };

  int get minimumPieces => switch (this) {
    ForgeDifficulty.easy => 4,
    ForgeDifficulty.medium => 6,
    ForgeDifficulty.hard => 8,
  };

  int get maximumPieces => switch (this) {
    ForgeDifficulty.easy => 7,
    ForgeDifficulty.medium => 9,
    ForgeDifficulty.hard => 12,
  };

  int get addedLoops => switch (this) {
    ForgeDifficulty.easy => 3,
    ForgeDifficulty.medium => 6,
    ForgeDifficulty.hard => 9,
  };

  int get decoyPieces => switch (this) {
    ForgeDifficulty.easy => 1,
    ForgeDifficulty.medium => 2,
    ForgeDifficulty.hard => 3,
  };

  int get maximumSolutions => switch (this) {
    ForgeDifficulty.easy => 2,
    ForgeDifficulty.medium => 3,
    ForgeDifficulty.hard => 4,
  };

  int get minimumDecisionJunctions => switch (this) {
    ForgeDifficulty.easy => 1,
    ForgeDifficulty.medium => 2,
    ForgeDifficulty.hard => 3,
  };

  String get label => switch (this) {
    ForgeDifficulty.easy => 'Easy',
    ForgeDifficulty.medium => 'Normal',
    ForgeDifficulty.hard => 'Hard',
  };
}

class RoutePuzzle {
  RoutePuzzle({
    required this.seed,
    required this.difficulty,
    required this.size,
    required Set<ForgePassage> passages,
    required this.source,
    required this.target,
    required List<ForgePieceKind> rack,
    required this.placementBudget,
    required List<ForgeCell> certifiedSolution,
  }) : passages = Set<ForgePassage>.unmodifiable(passages),
       rack = List<ForgePieceKind>.unmodifiable(rack),
       certifiedSolution = List<ForgeCell>.unmodifiable(certifiedSolution) {
    _validate();
  }

  static const int version = 1;

  final int seed;
  final ForgeDifficulty difficulty;
  final int size;
  final Set<ForgePassage> passages;
  final ForgeCell source;
  final ForgeCell target;
  final List<ForgePieceKind> rack;
  final int placementBudget;
  final List<ForgeCell> certifiedSolution;

  factory RoutePuzzle.tutorial() {
    const source = ForgeCell(1, 0);
    const center = ForgeCell(1, 1);
    const target = ForgeCell(1, 2);
    return RoutePuzzle(
      seed: 0,
      difficulty: ForgeDifficulty.easy,
      size: 3,
      passages: <ForgePassage>{
        ForgePassage(source, center),
        ForgePassage(center, target),
        ForgePassage(center, const ForgeCell(0, 1)),
      },
      source: source,
      target: target,
      rack: const <ForgePieceKind>[
        ForgePieceKind.straight,
        ForgePieceKind.corner,
      ],
      placementBudget: 1,
      certifiedSolution: const <ForgeCell>[source, center, target],
    );
  }

  bool contains(ForgeCell cell) =>
      cell.row >= 0 &&
      cell.row < size &&
      cell.column >= 0 &&
      cell.column < size;

  bool hasPassage(ForgeCell first, ForgeCell second) =>
      passages.contains(ForgePassage(first, second));

  bool canMove(ForgeCell cell, ForgeDirection direction) {
    final neighbor = cell.step(direction);
    return contains(neighbor) && hasPassage(cell, neighbor);
  }

  List<ForgeDirection> directionsFrom(ForgeCell cell) => ForgeDirection.values
      .where((direction) => canMove(cell, direction))
      .toList(growable: false);

  int degree(ForgeCell cell) => directionsFrom(cell).length;

  int get decisionJunctionCount => certifiedSolution
      .skip(1)
      .take(certifiedSolution.length - 2)
      .where((cell) => degree(cell) >= 3)
      .length;

  Map<String, Object?> toJson() {
    final sortedPassages = passages.toList()..sort();
    return <String, Object?>{
      'version': version,
      'seed': seed,
      'difficulty': difficulty.name,
      'size': size,
      'passages': sortedPassages.map((passage) => passage.toJson()).toList(),
      'source': source.toJson(),
      'target': target.toJson(),
      'rack': rack.map((kind) => kind.name).toList(),
      'placementBudget': placementBudget,
      'certifiedSolution': certifiedSolution
          .map((cell) => cell.toJson())
          .toList(),
    };
  }

  factory RoutePuzzle.fromJson(Object? value) {
    if (value is! Map<String, Object?> || value['version'] != version) {
      throw const FormatException('Unsupported route puzzle.');
    }
    final passages = value['passages'];
    final rack = value['rack'];
    final solution = value['certifiedSolution'];
    if (passages is! List<Object?> ||
        rack is! List<Object?> ||
        solution is! List<Object?>) {
      throw const FormatException('Incomplete route puzzle.');
    }
    return RoutePuzzle(
      seed: _requiredInt(value, 'seed'),
      difficulty: ForgeDifficulty.values.byName(
        _requiredString(value, 'difficulty'),
      ),
      size: _requiredInt(value, 'size'),
      passages: passages.map(ForgePassage.fromJson).toSet(),
      source: ForgeCell.fromJson(value['source']),
      target: ForgeCell.fromJson(value['target']),
      rack: rack
          .map(
            (kind) => ForgePieceKind.values.byName(
              kind is String ? kind : throw const FormatException('Bad rack.'),
            ),
          )
          .toList(),
      placementBudget: _requiredInt(value, 'placementBudget'),
      certifiedSolution: solution.map(ForgeCell.fromJson).toList(),
    );
  }

  void _validate() {
    if (size < 3 ||
        !contains(source) ||
        !contains(target) ||
        source == target ||
        placementBudget < 1 ||
        rack.length < placementBudget ||
        certifiedSolution.length != placementBudget + 2 ||
        certifiedSolution.first != source ||
        certifiedSolution.last != target) {
      throw const FormatException('Invalid route puzzle dimensions.');
    }
    for (final passage in passages) {
      if (!contains(passage.a) || !contains(passage.b)) {
        throw const FormatException('A passage leaves the board.');
      }
    }
    for (var index = 1; index < certifiedSolution.length; index += 1) {
      if (!hasPassage(certifiedSolution[index - 1], certifiedSolution[index])) {
        throw const FormatException('Certified route crosses a barrier.');
      }
    }
  }
}

class RouteSolution {
  RouteSolution(List<ForgeCell> cells)
    : cells = List<ForgeCell>.unmodifiable(cells),
      pieces = List<ForgePieceKind>.unmodifiable(_piecesForPath(cells));

  final List<ForgeCell> cells;
  final List<ForgePieceKind> pieces;

  int get pieceCount => pieces.length;
}

abstract final class RouteForgeSolver {
  static List<RouteSolution> findSolutions(
    RoutePuzzle puzzle, {
    int limit = 64,
  }) {
    if (limit < 1) {
      throw ArgumentError.value(limit, 'limit', 'Must be positive.');
    }
    final availableStraight = puzzle.rack
        .where((kind) => kind == ForgePieceKind.straight)
        .length;
    final availableCorner = puzzle.rack.length - availableStraight;
    final solutions = <RouteSolution>[];
    final path = <ForgeCell>[puzzle.source];
    final visited = <ForgeCell>{puzzle.source};

    void visit(ForgeCell cell) {
      if (solutions.length >= limit) {
        return;
      }
      if (cell == puzzle.target) {
        final solution = RouteSolution(path);
        final straight = solution.pieces
            .where((kind) => kind == ForgePieceKind.straight)
            .length;
        final corner = solution.pieceCount - straight;
        if (solution.pieceCount <= puzzle.placementBudget &&
            straight <= availableStraight &&
            corner <= availableCorner) {
          solutions.add(solution);
        }
        return;
      }
      if (path.length - 1 >= puzzle.placementBudget + 1) {
        return;
      }
      for (final direction in puzzle.directionsFrom(cell)) {
        final next = cell.step(direction);
        if (visited.contains(next)) {
          continue;
        }
        visited.add(next);
        path.add(next);
        visit(next);
        path.removeLast();
        visited.remove(next);
        if (solutions.length >= limit) {
          return;
        }
      }
    }

    visit(puzzle.source);
    return solutions;
  }
}

abstract final class RouteForgeGenerator {
  static RoutePuzzle generate({
    required int seed,
    required ForgeDifficulty difficulty,
  }) {
    final random = _ForgeRandom(seed);
    for (var mazeAttempt = 0; mazeAttempt < 180; mazeAttempt += 1) {
      final passages = _buildMaze(difficulty.boardSize, random);
      _addLoops(passages, difficulty.boardSize, difficulty.addedLoops, random);
      final cells = <ForgeCell>[
        for (var row = 0; row < difficulty.boardSize; row += 1)
          for (var column = 0; column < difficulty.boardSize; column += 1)
            ForgeCell(row, column),
      ];
      random.shuffle(cells);
      for (final source in cells.take(18)) {
        final targets = List<ForgeCell>.from(cells);
        random.shuffle(targets);
        for (final target in targets.take(18)) {
          if (source == target) {
            continue;
          }
          final paths =
              _enumeratePaths(
                passages: passages,
                size: difficulty.boardSize,
                source: source,
                target: target,
                maxPieces: difficulty.maximumPieces,
                limit: 240,
              ).where(
                (path) =>
                    path.pieceCount >= difficulty.minimumPieces &&
                    path.pieceCount <= difficulty.maximumPieces &&
                    _junctionCount(path.cells, passages) >=
                        difficulty.minimumDecisionJunctions,
              );
          for (final candidate in paths) {
            final rack = List<ForgePieceKind>.from(candidate.pieces);
            for (var decoy = 0; decoy < difficulty.decoyPieces; decoy += 1) {
              rack.add(
                ForgePieceKind.values[random.nextInt(
                  ForgePieceKind.values.length,
                )],
              );
            }
            random.shuffle(rack);
            final puzzle = RoutePuzzle(
              seed: seed,
              difficulty: difficulty,
              size: difficulty.boardSize,
              passages: passages,
              source: source,
              target: target,
              rack: rack,
              placementBudget: candidate.pieceCount,
              certifiedSolution: candidate.cells,
            );
            if (_passesSolverQuality(puzzle)) {
              return puzzle;
            }
          }
        }
      }
    }
    return _fallback(seed, difficulty);
  }

  static Set<ForgePassage> _buildMaze(int size, _ForgeRandom random) {
    final passages = <ForgePassage>{};
    final start = ForgeCell(random.nextInt(size), random.nextInt(size));
    final visited = <ForgeCell>{start};
    final stack = <ForgeCell>[start];
    while (stack.isNotEmpty) {
      final current = stack.last;
      final directions = List<ForgeDirection>.from(ForgeDirection.values);
      random.shuffle(directions);
      ForgeCell? next;
      for (final direction in directions) {
        final candidate = current.step(direction);
        if (_inside(candidate, size) && !visited.contains(candidate)) {
          next = candidate;
          break;
        }
      }
      if (next == null) {
        stack.removeLast();
      } else {
        passages.add(ForgePassage(current, next));
        visited.add(next);
        stack.add(next);
      }
    }
    return passages;
  }

  static void _addLoops(
    Set<ForgePassage> passages,
    int size,
    int count,
    _ForgeRandom random,
  ) {
    final candidates = <ForgePassage>[];
    for (var row = 0; row < size; row += 1) {
      for (var column = 0; column < size; column += 1) {
        final cell = ForgeCell(row, column);
        for (final direction in <ForgeDirection>[
          ForgeDirection.east,
          ForgeDirection.south,
        ]) {
          final neighbor = cell.step(direction);
          if (_inside(neighbor, size)) {
            final passage = ForgePassage(cell, neighbor);
            if (!passages.contains(passage)) {
              candidates.add(passage);
            }
          }
        }
      }
    }
    random.shuffle(candidates);
    passages.addAll(candidates.take(count));
  }

  static RoutePuzzle _fallback(int seed, ForgeDifficulty difficulty) {
    final size = difficulty.boardSize;
    final budget = difficulty.maximumPieces;
    final snake = <ForgeCell>[
      for (var row = 0; row < size; row += 1)
        if (row.isEven)
          for (var column = 0; column < size; column += 1)
            ForgeCell(row, column)
        else
          for (var column = size - 1; column >= 0; column -= 1)
            ForgeCell(row, column),
    ];
    final solutionCells = snake.take(budget + 2).toList();
    final passages = <ForgePassage>{
      for (var index = 1; index < solutionCells.length; index += 1)
        ForgePassage(solutionCells[index - 1], solutionCells[index]),
    };
    var branches = 0;
    final branchCells = <ForgeCell>{};
    for (final cell in solutionCells.skip(1).take(budget)) {
      if (branches >= difficulty.minimumDecisionJunctions) {
        break;
      }
      for (final direction in ForgeDirection.values) {
        final neighbor = cell.step(direction);
        if (_inside(neighbor, size) &&
            !solutionCells.contains(neighbor) &&
            branchCells.add(neighbor)) {
          passages.add(ForgePassage(cell, neighbor));
          branches += 1;
          break;
        }
      }
    }
    final solution = RouteSolution(solutionCells);
    final rack = <ForgePieceKind>[
      ...solution.pieces,
      for (var index = 0; index < difficulty.decoyPieces; index += 1)
        ForgePieceKind.values[(seed + index).abs() % 2],
    ];
    final puzzle = RoutePuzzle(
      seed: seed,
      difficulty: difficulty,
      size: size,
      passages: passages,
      source: solutionCells.first,
      target: solutionCells.last,
      rack: rack,
      placementBudget: budget,
      certifiedSolution: solutionCells,
    );
    if (!_passesSolverQuality(puzzle)) {
      throw StateError('The deterministic fallback failed solver validation.');
    }
    return puzzle;
  }

  static bool _passesSolverQuality(RoutePuzzle puzzle) {
    final difficulty = puzzle.difficulty;
    final solutions = RouteForgeSolver.findSolutions(
      puzzle,
      limit: difficulty.maximumSolutions + 1,
    );
    return solutions.isNotEmpty &&
        solutions.length <= difficulty.maximumSolutions &&
        solutions.every(
          (solution) => solution.pieceCount == puzzle.placementBudget,
        ) &&
        puzzle.decisionJunctionCount >= difficulty.minimumDecisionJunctions;
  }
}

enum PlacementFailure {
  none,
  noSelectedPiece,
  unavailablePiece,
  occupied,
  terminal,
  outsideBoard,
  budgetSpent,
  crossesBarrier,
  connectorConflict,
}

class PlacementResult {
  const PlacementResult({
    required this.accepted,
    required this.solved,
    required this.budgetExhausted,
    this.failure = PlacementFailure.none,
  });

  final bool accepted;
  final bool solved;
  final bool budgetExhausted;
  final PlacementFailure failure;
}

class ForgePlacement {
  const ForgePlacement({
    required this.tokenIndex,
    required this.cell,
    required this.piece,
  });

  final int tokenIndex;
  final ForgeCell cell;
  final ForgePiece piece;

  Map<String, Object?> toJson() => <String, Object?>{
    'tokenIndex': tokenIndex,
    'cell': cell.toJson(),
    'rotation': piece.normalizedRotation,
  };

  factory ForgePlacement.fromJson(Object? value, RoutePuzzle puzzle) {
    if (value is! Map<String, Object?> ||
        value['tokenIndex'] is! int ||
        value['rotation'] is! int) {
      throw const FormatException('Invalid route placement.');
    }
    final tokenIndex = value['tokenIndex']! as int;
    if (tokenIndex < 0 || tokenIndex >= puzzle.rack.length) {
      throw const FormatException('Route placement uses an unknown token.');
    }
    return ForgePlacement(
      tokenIndex: tokenIndex,
      cell: ForgeCell.fromJson(value['cell']),
      piece: ForgePiece(puzzle.rack[tokenIndex], value['rotation']! as int),
    );
  }
}

class RouteForgeSnapshot {
  RouteForgeSnapshot({
    required this.puzzle,
    required List<ForgePlacement> placements,
    required List<int> tokenRotations,
    required this.selectedToken,
    required this.corrections,
    required this.rejectedMoves,
  }) : placements = List<ForgePlacement>.unmodifiable(placements),
       tokenRotations = List<int>.unmodifiable(tokenRotations);

  static const int version = 1;

  final RoutePuzzle puzzle;
  final List<ForgePlacement> placements;
  final List<int> tokenRotations;
  final int? selectedToken;
  final int corrections;
  final int rejectedMoves;

  Map<String, Object?> toJson() => <String, Object?>{
    'version': version,
    'puzzle': puzzle.toJson(),
    'placements': placements.map((placement) => placement.toJson()).toList(),
    'tokenRotations': tokenRotations,
    'selectedToken': selectedToken,
    'corrections': corrections,
    'rejectedMoves': rejectedMoves,
  };

  factory RouteForgeSnapshot.fromJson(Object? value) {
    if (value is! Map<String, Object?> || value['version'] != version) {
      throw const FormatException('Unsupported route snapshot.');
    }
    final puzzle = RoutePuzzle.fromJson(value['puzzle']);
    final placements = value['placements'];
    final rotations = value['tokenRotations'];
    if (placements is! List<Object?> || rotations is! List<Object?>) {
      throw const FormatException('Incomplete route snapshot.');
    }
    return RouteForgeSnapshot(
      puzzle: puzzle,
      placements: placements
          .map((placement) => ForgePlacement.fromJson(placement, puzzle))
          .toList(),
      tokenRotations: rotations
          .map(
            (rotation) => rotation is int
                ? rotation
                : throw const FormatException('Invalid token rotation.'),
          )
          .toList(),
      selectedToken: value['selectedToken'] as int?,
      corrections: _requiredInt(value, 'corrections'),
      rejectedMoves: _requiredInt(value, 'rejectedMoves'),
    );
  }
}

class RouteForgeEngine {
  RouteForgeEngine(this.puzzle)
    : _tokenRotations = List<int>.filled(puzzle.rack.length, 0);

  RouteForgeEngine._(
    this.puzzle,
    this._tokenRotations,
    this._selectedToken,
    this._corrections,
    this._rejectedMoves,
  );

  final RoutePuzzle puzzle;
  final Map<ForgeCell, ForgePlacement> _placements =
      <ForgeCell, ForgePlacement>{};
  final List<ForgePlacement> _history = <ForgePlacement>[];
  final List<int> _tokenRotations;
  int? _selectedToken;
  int _corrections = 0;
  int _rejectedMoves = 0;

  factory RouteForgeEngine.fromSnapshot(RouteForgeSnapshot snapshot) {
    if (snapshot.tokenRotations.length != snapshot.puzzle.rack.length ||
        snapshot.corrections < 0 ||
        snapshot.rejectedMoves < 0) {
      throw const FormatException('Invalid route engine counters.');
    }
    final engine = RouteForgeEngine._(
      snapshot.puzzle,
      List<int>.from(snapshot.tokenRotations),
      snapshot.selectedToken,
      snapshot.corrections,
      snapshot.rejectedMoves,
    );
    for (final placement in snapshot.placements) {
      if (engine._placements.containsKey(placement.cell) ||
          engine.isTokenUsed(placement.tokenIndex) ||
          placement.piece.normalizedRotation !=
              engine._tokenRotations[placement.tokenIndex] ||
          engine._placementFailure(placement.tokenIndex, placement.cell) !=
              PlacementFailure.none) {
        throw const FormatException('Invalid saved route placement.');
      }
      engine._placements[placement.cell] = placement;
      engine._history.add(placement);
    }
    if (engine._selectedToken case final selected?) {
      if (selected < 0 ||
          selected >= engine.puzzle.rack.length ||
          engine.isTokenUsed(selected)) {
        throw const FormatException('Invalid selected route token.');
      }
    }
    return engine;
  }

  UnmodifiableMapView<ForgeCell, ForgePlacement> get placements =>
      UnmodifiableMapView<ForgeCell, ForgePlacement>(_placements);
  List<int> get tokenRotations => List<int>.unmodifiable(_tokenRotations);
  int? get selectedToken => _selectedToken;
  int get corrections => _corrections;
  int get rejectedMoves => _rejectedMoves;
  int get piecesRemaining => puzzle.placementBudget - _placements.length;
  bool get isSolved => winningPath.isNotEmpty;
  bool get isBudgetExhausted => piecesRemaining == 0 && !isSolved;

  ForgePiece pieceForToken(int tokenIndex) =>
      ForgePiece(puzzle.rack[tokenIndex], _tokenRotations[tokenIndex]);

  bool isTokenUsed(int tokenIndex) =>
      _placements.values.any((placement) => placement.tokenIndex == tokenIndex);

  bool selectToken(int? tokenIndex) {
    if (tokenIndex != null &&
        (tokenIndex < 0 ||
            tokenIndex >= puzzle.rack.length ||
            isTokenUsed(tokenIndex))) {
      return false;
    }
    _selectedToken = tokenIndex;
    return true;
  }

  bool rotateSelected({int turns = 1}) {
    final selected = _selectedToken;
    if (selected == null || isTokenUsed(selected)) {
      return false;
    }
    final piece = pieceForToken(selected).rotated(turns);
    _tokenRotations[selected] = piece.normalizedRotation;
    return true;
  }

  PlacementFailure canPlaceSelected(ForgeCell cell) {
    final selected = _selectedToken;
    return selected == null
        ? PlacementFailure.noSelectedPiece
        : _placementFailure(selected, cell);
  }

  PlacementResult placeSelected(ForgeCell cell) {
    final selected = _selectedToken;
    final failure = canPlaceSelected(cell);
    if (selected == null || failure != PlacementFailure.none) {
      _rejectedMoves += 1;
      return PlacementResult(
        accepted: false,
        solved: isSolved,
        budgetExhausted: isBudgetExhausted,
        failure: failure,
      );
    }
    final placement = ForgePlacement(
      tokenIndex: selected,
      cell: cell,
      piece: pieceForToken(selected),
    );
    _placements[cell] = placement;
    _history.add(placement);
    _selectedToken = null;
    return PlacementResult(
      accepted: true,
      solved: isSolved,
      budgetExhausted: isBudgetExhausted,
    );
  }

  bool undo() {
    if (_history.isEmpty) {
      return false;
    }
    final placement = _history.removeLast();
    _placements.remove(placement.cell);
    _selectedToken = placement.tokenIndex;
    _corrections += 1;
    return true;
  }

  void restart() {
    _placements.clear();
    _history.clear();
    _tokenRotations.fillRange(0, _tokenRotations.length, 0);
    _selectedToken = null;
    _corrections = 0;
    _rejectedMoves = 0;
  }

  List<ForgeCell> get winningPath {
    final queue = Queue<List<ForgeCell>>()..add(<ForgeCell>[puzzle.source]);
    final visited = <ForgeCell>{puzzle.source};
    while (queue.isNotEmpty) {
      final path = queue.removeFirst();
      final current = path.last;
      for (final direction in puzzle.directionsFrom(current)) {
        final next = current.step(direction);
        if (visited.contains(next)) {
          continue;
        }
        if (current == puzzle.source) {
          final nextPiece = _placements[next];
          if (next == puzzle.target) {
            return <ForgeCell>[puzzle.source, puzzle.target];
          }
          if (nextPiece == null ||
              !nextPiece.piece.ports.contains(direction.opposite)) {
            continue;
          }
        } else {
          final currentPiece = _placements[current];
          if (currentPiece == null ||
              !currentPiece.piece.ports.contains(direction)) {
            continue;
          }
          if (next != puzzle.target) {
            final nextPiece = _placements[next];
            if (nextPiece == null ||
                !nextPiece.piece.ports.contains(direction.opposite)) {
              continue;
            }
          }
        }
        final nextPath = <ForgeCell>[...path, next];
        if (next == puzzle.target) {
          return nextPath;
        }
        visited.add(next);
        queue.add(nextPath);
      }
    }
    return const <ForgeCell>[];
  }

  RouteForgeSnapshot snapshot() => RouteForgeSnapshot(
    puzzle: puzzle,
    placements: _history,
    tokenRotations: _tokenRotations,
    selectedToken: _selectedToken,
    corrections: _corrections,
    rejectedMoves: _rejectedMoves,
  );

  PlacementFailure _placementFailure(int tokenIndex, ForgeCell cell) {
    if (!puzzle.contains(cell)) {
      return PlacementFailure.outsideBoard;
    }
    if (isTokenUsed(tokenIndex)) {
      return PlacementFailure.unavailablePiece;
    }
    if (_placements.containsKey(cell)) {
      return PlacementFailure.occupied;
    }
    if (cell == puzzle.source || cell == puzzle.target) {
      return PlacementFailure.terminal;
    }
    if (_placements.length >= puzzle.placementBudget) {
      return PlacementFailure.budgetSpent;
    }
    final piece = pieceForToken(tokenIndex);
    for (final port in piece.ports) {
      if (!puzzle.canMove(cell, port)) {
        return PlacementFailure.crossesBarrier;
      }
    }
    for (final direction in puzzle.directionsFrom(cell)) {
      final neighbor = cell.step(direction);
      final neighborPiece = _placements[neighbor]?.piece;
      if (neighborPiece == null) {
        continue;
      }
      final connectsForward = piece.ports.contains(direction);
      final connectsBack = neighborPiece.ports.contains(direction.opposite);
      if (connectsForward != connectsBack) {
        return PlacementFailure.connectorConflict;
      }
    }
    return PlacementFailure.none;
  }
}

List<ForgePieceKind> _piecesForPath(List<ForgeCell> cells) {
  if (cells.length < 3) {
    return const <ForgePieceKind>[];
  }
  return <ForgePieceKind>[
    for (var index = 1; index < cells.length - 1; index += 1)
      cells[index].directionTo(cells[index - 1]).opposite ==
              cells[index].directionTo(cells[index + 1])
          ? ForgePieceKind.straight
          : ForgePieceKind.corner,
  ];
}

List<RouteSolution> _enumeratePaths({
  required Set<ForgePassage> passages,
  required int size,
  required ForgeCell source,
  required ForgeCell target,
  required int maxPieces,
  required int limit,
}) {
  final results = <RouteSolution>[];
  final path = <ForgeCell>[source];
  final visited = <ForgeCell>{source};

  void visit(ForgeCell current) {
    if (results.length >= limit) {
      return;
    }
    if (current == target) {
      results.add(RouteSolution(path));
      return;
    }
    if (path.length - 1 >= maxPieces + 1) {
      return;
    }
    for (final direction in ForgeDirection.values) {
      final next = current.step(direction);
      if (_inside(next, size) &&
          passages.contains(ForgePassage(current, next)) &&
          visited.add(next)) {
        path.add(next);
        visit(next);
        path.removeLast();
        visited.remove(next);
      }
    }
  }

  visit(source);
  return results;
}

int _junctionCount(List<ForgeCell> path, Set<ForgePassage> passages) => path
    .skip(1)
    .take(path.length - 2)
    .where(
      (cell) =>
          passages
              .where((passage) => passage.a == cell || passage.b == cell)
              .length >=
          3,
    )
    .length;

bool _inside(ForgeCell cell, int size) =>
    cell.row >= 0 && cell.row < size && cell.column >= 0 && cell.column < size;

int _requiredInt(Map<String, Object?> value, String key) {
  final result = value[key];
  if (result is! int) {
    throw FormatException('Missing integer: $key');
  }
  return result;
}

String _requiredString(Map<String, Object?> value, String key) {
  final result = value[key];
  if (result is! String) {
    throw FormatException('Missing string: $key');
  }
  return result;
}

class _ForgeRandom {
  _ForgeRandom(int seed) : _state = _normalize(seed);

  int _state;

  static int _normalize(int seed) {
    final normalized = seed & 0x7fffffff;
    return normalized == 0 ? 0x4f1bbcdc : normalized;
  }

  int nextInt(int max) {
    if (max <= 0) {
      throw ArgumentError.value(max, 'max', 'Must be positive.');
    }
    var value = _state;
    value ^= (value << 13) & 0x7fffffff;
    value ^= value >> 17;
    value ^= (value << 5) & 0x7fffffff;
    _state = _normalize(value);
    return _state % max;
  }

  void shuffle<T>(List<T> values) {
    for (var index = values.length - 1; index > 0; index -= 1) {
      final swapIndex = nextInt(index + 1);
      final value = values[index];
      values[index] = values[swapIndex];
      values[swapIndex] = value;
    }
  }
}
