import 'dart:convert';

const int loomBoardSize = 9;

class LoomCell {
  const LoomCell(this.row, this.column);

  final int row;
  final int column;

  Map<String, int> toJson() => <String, int>{'row': row, 'column': column};

  factory LoomCell.fromJson(Object? value) {
    if (value is! Map<String, Object?>) {
      throw const FormatException('A loom cell must be an object.');
    }
    final row = value['row'];
    final column = value['column'];
    if (row is! int || column is! int) {
      throw const FormatException('A loom cell needs integer coordinates.');
    }
    return LoomCell(row, column);
  }

  @override
  bool operator ==(Object other) =>
      other is LoomCell && row == other.row && column == other.column;

  @override
  int get hashCode => Object.hash(row, column);
}

class LoomPiece {
  const LoomPiece(this.id, this.cells);

  final String id;
  final List<LoomCell> cells;

  int get width =>
      cells.map((cell) => cell.column).reduce((a, b) => a > b ? a : b) + 1;

  int get height =>
      cells.map((cell) => cell.row).reduce((a, b) => a > b ? a : b) + 1;
}

abstract final class LoomPieceCatalog {
  static const List<LoomPiece> pieces = <LoomPiece>[
    LoomPiece('knot', <LoomCell>[LoomCell(0, 0)]),
    LoomPiece('dash_2', <LoomCell>[LoomCell(0, 0), LoomCell(0, 1)]),
    LoomPiece('reed_2', <LoomCell>[LoomCell(0, 0), LoomCell(1, 0)]),
    LoomPiece('dash_3', <LoomCell>[
      LoomCell(0, 0),
      LoomCell(0, 1),
      LoomCell(0, 2),
    ]),
    LoomPiece('reed_3', <LoomCell>[
      LoomCell(0, 0),
      LoomCell(1, 0),
      LoomCell(2, 0),
    ]),
    LoomPiece('elbow_se', <LoomCell>[
      LoomCell(0, 0),
      LoomCell(1, 0),
      LoomCell(1, 1),
    ]),
    LoomPiece('elbow_sw', <LoomCell>[
      LoomCell(0, 1),
      LoomCell(1, 0),
      LoomCell(1, 1),
    ]),
    LoomPiece('elbow_ne', <LoomCell>[
      LoomCell(0, 0),
      LoomCell(0, 1),
      LoomCell(1, 0),
    ]),
    LoomPiece('elbow_nw', <LoomCell>[
      LoomCell(0, 0),
      LoomCell(0, 1),
      LoomCell(1, 1),
    ]),
    LoomPiece('patch', <LoomCell>[
      LoomCell(0, 0),
      LoomCell(0, 1),
      LoomCell(1, 0),
      LoomCell(1, 1),
    ]),
    LoomPiece('fork', <LoomCell>[
      LoomCell(0, 0),
      LoomCell(0, 1),
      LoomCell(0, 2),
      LoomCell(1, 1),
    ]),
    LoomPiece('step', <LoomCell>[
      LoomCell(0, 1),
      LoomCell(0, 2),
      LoomCell(1, 0),
      LoomCell(1, 1),
    ]),
    LoomPiece('tall_step', <LoomCell>[
      LoomCell(0, 0),
      LoomCell(1, 0),
      LoomCell(1, 1),
      LoomCell(2, 1),
    ]),
  ];

  static final Map<String, LoomPiece> _byId = <String, LoomPiece>{
    for (final piece in pieces) piece.id: piece,
  };

  static const List<String> generationBag = <String>[
    'knot',
    'knot',
    'dash_2',
    'reed_2',
    'dash_3',
    'reed_3',
    'elbow_se',
    'elbow_sw',
    'elbow_ne',
    'elbow_nw',
    'patch',
    'fork',
    'step',
    'tall_step',
  ];

  static LoomPiece byId(String id) {
    final piece = _byId[id];
    if (piece == null) {
      throw FormatException('Unknown loom piece: $id');
    }
    return piece;
  }
}

abstract interface class LoomRandomSource {
  int get state;

  int nextInt(int max);
}

class SeededLoomRandom implements LoomRandomSource {
  SeededLoomRandom(int seed) : _state = _normalize(seed);

  int _state;

  static int _normalize(int seed) {
    final normalized = seed & 0x7fffffff;
    return normalized == 0 ? 0x13579bdf : normalized;
  }

  @override
  int get state => _state;

  @override
  int nextInt(int max) {
    if (max <= 0) {
      throw ArgumentError.value(max, 'max', 'Must be greater than zero.');
    }
    var value = _state;
    value ^= (value << 13) & 0x7fffffff;
    value ^= value >> 17;
    value ^= (value << 5) & 0x7fffffff;
    _state = _normalize(value);
    return _state % max;
  }
}

class SignalLoomSnapshot {
  SignalLoomSnapshot({
    required List<List<bool>> board,
    required List<String?> hand,
    required this.score,
    required this.bestScore,
    required this.lineCombo,
    required this.contractChain,
    required this.contractHandsRemaining,
    required List<LoomCell> contractTargets,
    required this.contractRefreshedThisHand,
    required this.moves,
    required this.randomState,
  }) : board = _copyBoard(board),
       hand = List<String?>.unmodifiable(hand),
       contractTargets = List<LoomCell>.unmodifiable(contractTargets) {
    _validate();
  }

  static const int version = 1;

  final List<List<bool>> board;
  final List<String?> hand;
  final int score;
  final int bestScore;
  final int lineCombo;
  final int contractChain;
  final int contractHandsRemaining;
  final List<LoomCell> contractTargets;
  final bool contractRefreshedThisHand;
  final int moves;
  final int randomState;

  static List<List<bool>> _copyBoard(List<List<bool>> value) =>
      List<List<bool>>.unmodifiable(
        value.map((row) => List<bool>.unmodifiable(row)),
      );

  void _validate() {
    if (board.length != loomBoardSize ||
        board.any((row) => row.length != loomBoardSize)) {
      throw const FormatException('The loom board must be 9 by 9.');
    }
    if (hand.length != 3) {
      throw const FormatException('A loom hand must contain three slots.');
    }
    for (final pieceId in hand.whereType<String>()) {
      LoomPieceCatalog.byId(pieceId);
    }
    if (score < 0 ||
        bestScore < 0 ||
        lineCombo < 0 ||
        contractChain < 0 ||
        moves < 0) {
      throw const FormatException('Loom counters cannot be negative.');
    }
    if (contractHandsRemaining < 1 || contractHandsRemaining > 2) {
      throw const FormatException('Contract window must be one or two hands.');
    }
    if (contractTargets.length != 2 ||
        contractTargets[0] == contractTargets[1] ||
        contractTargets.any(
          (cell) =>
              cell.row < 0 ||
              cell.row >= loomBoardSize ||
              cell.column < 0 ||
              cell.column >= loomBoardSize,
        ) ||
        (contractTargets[0].row != contractTargets[1].row &&
            contractTargets[0].column != contractTargets[1].column)) {
      throw const FormatException(
        'Contract targets must be distinct, aligned board cells.',
      );
    }
  }

  Map<String, Object?> toJson() => <String, Object?>{
    'version': version,
    'board': board
        .map((row) => row.map((occupied) => occupied ? '1' : '0').join())
        .toList(),
    'hand': hand,
    'score': score,
    'bestScore': bestScore,
    'lineCombo': lineCombo,
    'contractChain': contractChain,
    'contractHandsRemaining': contractHandsRemaining,
    'contractTargets': contractTargets.map((cell) => cell.toJson()).toList(),
    'contractRefreshedThisHand': contractRefreshedThisHand,
    'moves': moves,
    'randomState': randomState,
  };

  factory SignalLoomSnapshot.fromJson(Object? value) {
    if (value is! Map<String, Object?> || value['version'] != version) {
      throw const FormatException('Unsupported loom snapshot.');
    }
    final rawBoard = value['board'];
    final rawHand = value['hand'];
    final rawTargets = value['contractTargets'];
    if (rawBoard is! List<Object?> ||
        rawHand is! List<Object?> ||
        rawTargets is! List<Object?>) {
      throw const FormatException('Incomplete loom snapshot.');
    }
    final board = rawBoard.map((encodedRow) {
      if (encodedRow is! String ||
          encodedRow.length != loomBoardSize ||
          !RegExp(r'^[01]+$').hasMatch(encodedRow)) {
        throw const FormatException('Invalid encoded loom row.');
      }
      return encodedRow.split('').map((character) => character == '1').toList();
    }).toList();
    final hand = rawHand.map((pieceId) {
      if (pieceId != null && pieceId is! String) {
        throw const FormatException('Invalid loom hand slot.');
      }
      return pieceId as String?;
    }).toList();
    return SignalLoomSnapshot(
      board: board,
      hand: hand,
      score: _readInt(value, 'score'),
      bestScore: _readInt(value, 'bestScore'),
      lineCombo: _readInt(value, 'lineCombo'),
      contractChain: _readInt(value, 'contractChain'),
      contractHandsRemaining: _readInt(value, 'contractHandsRemaining'),
      contractTargets: rawTargets.map(LoomCell.fromJson).toList(),
      contractRefreshedThisHand:
          value['contractRefreshedThisHand'] as bool? ?? false,
      moves: _readInt(value, 'moves'),
      randomState: _readInt(value, 'randomState'),
    );
  }

  static int _readInt(Map<String, Object?> value, String key) {
    final result = value[key];
    if (result is! int) {
      throw FormatException('Missing integer: $key');
    }
    return result;
  }
}

class SavedSignalLoomSession {
  const SavedSignalLoomSession({
    required this.run,
    required this.tutorialSeen,
    required this.soundEnabled,
    required this.hapticsEnabled,
    this.guideVersion = 0,
  });

  static const int version = 1;
  static const int currentGuideVersion = 2;

  final SignalLoomSnapshot run;
  final bool tutorialSeen;
  final bool soundEnabled;
  final bool hapticsEnabled;
  final int guideVersion;

  String encode() => jsonEncode(<String, Object?>{
    'version': version,
    'run': run.toJson(),
    'tutorialSeen': tutorialSeen,
    'soundEnabled': soundEnabled,
    'hapticsEnabled': hapticsEnabled,
    'guideVersion': guideVersion,
  });

  static SavedSignalLoomSession? tryDecode(String? encoded) {
    if (encoded == null || encoded.isEmpty) {
      return null;
    }
    try {
      final value = jsonDecode(encoded);
      if (value is! Map<String, Object?> || value['version'] != version) {
        return null;
      }
      return SavedSignalLoomSession(
        run: SignalLoomSnapshot.fromJson(value['run']),
        tutorialSeen: value['tutorialSeen'] as bool? ?? false,
        soundEnabled: value['soundEnabled'] as bool? ?? true,
        hapticsEnabled: value['hapticsEnabled'] as bool? ?? true,
        guideVersion: value['guideVersion'] as int? ?? 0,
      );
    } on FormatException {
      return null;
    } on TypeError {
      return null;
    }
  }
}

class PlacementResult {
  const PlacementResult({
    required this.placed,
    this.clearedRows = const <int>[],
    this.clearedColumns = const <int>[],
    this.contractCompleted = false,
    this.contractExpired = false,
    this.scoreAdded = 0,
    this.gameOver = false,
  });

  final bool placed;
  final List<int> clearedRows;
  final List<int> clearedColumns;
  final bool contractCompleted;
  final bool contractExpired;
  final int scoreAdded;
  final bool gameOver;

  bool get clearedLine => clearedRows.isNotEmpty || clearedColumns.isNotEmpty;
}

class SignalLoomEngine {
  SignalLoomEngine._({
    required this._board,
    required this._hand,
    required this._score,
    required this._bestScore,
    required this._lineCombo,
    required this._contractChain,
    required this._contractHandsRemaining,
    required this._contractTargets,
    required this._contractRefreshedThisHand,
    required this._moves,
    required this._random,
  }) {
    _refreshGameOver();
  }

  factory SignalLoomEngine.newGame({required int seed, int bestScore = 0}) {
    final random = SeededLoomRandom(seed);
    final engine = SignalLoomEngine._(
      board: List<List<bool>>.generate(
        loomBoardSize,
        (_) => List<bool>.filled(loomBoardSize, false),
      ),
      hand: <LoomPiece?>[null, null, null],
      score: 0,
      bestScore: bestScore,
      lineCombo: 0,
      contractChain: 0,
      contractHandsRemaining: 2,
      contractTargets: const <LoomCell>[LoomCell(0, 0), LoomCell(0, 1)],
      contractRefreshedThisHand: false,
      moves: 0,
      random: random,
    );
    engine
      .._generateHand()
      .._generateContract()
      .._refreshGameOver();
    return engine;
  }

  factory SignalLoomEngine.fromSnapshot(SignalLoomSnapshot snapshot) {
    return SignalLoomEngine._(
      board: snapshot.board.map((row) => row.toList()).toList(),
      hand: snapshot.hand
          .map(
            (pieceId) =>
                pieceId == null ? null : LoomPieceCatalog.byId(pieceId),
          )
          .toList(),
      score: snapshot.score,
      bestScore: snapshot.bestScore,
      lineCombo: snapshot.lineCombo,
      contractChain: snapshot.contractChain,
      contractHandsRemaining: snapshot.contractHandsRemaining,
      contractTargets: snapshot.contractTargets.toList(),
      contractRefreshedThisHand: snapshot.contractRefreshedThisHand,
      moves: snapshot.moves,
      random: SeededLoomRandom(snapshot.randomState),
    );
  }

  final List<List<bool>> _board;
  List<LoomPiece?> _hand;
  int _score;
  int _bestScore;
  int _lineCombo;
  int _contractChain;
  int _contractHandsRemaining;
  List<LoomCell> _contractTargets;
  bool _contractRefreshedThisHand;
  int _moves;
  final SeededLoomRandom _random;
  bool _gameOver = false;

  int get score => _score;
  int get bestScore => _bestScore;
  int get lineCombo => _lineCombo;
  int get contractChain => _contractChain;
  int get contractHandsRemaining => _contractHandsRemaining;
  int get moves => _moves;
  bool get gameOver => _gameOver;
  List<LoomPiece?> get hand => List<LoomPiece?>.unmodifiable(_hand);
  List<LoomCell> get contractTargets =>
      List<LoomCell>.unmodifiable(_contractTargets);

  bool isOccupied(int row, int column) => _board[row][column];

  bool canPlace(int pieceIndex, int row, int column) {
    if (_gameOver || pieceIndex < 0 || pieceIndex >= _hand.length) {
      return false;
    }
    final piece = _hand[pieceIndex];
    return piece != null && _fits(piece, row, column);
  }

  PlacementResult placePiece(int pieceIndex, int row, int column) {
    if (!canPlace(pieceIndex, row, column)) {
      return PlacementResult(placed: false, gameOver: _gameOver);
    }
    final piece = _hand[pieceIndex]!;
    for (final cell in piece.cells) {
      _board[row + cell.row][column + cell.column] = true;
    }
    _hand[pieceIndex] = null;
    _moves += 1;

    final clearedRows = <int>[
      for (var rowIndex = 0; rowIndex < loomBoardSize; rowIndex += 1)
        if (_board[rowIndex].every((occupied) => occupied)) rowIndex,
    ];
    final clearedColumns = <int>[
      for (var columnIndex = 0; columnIndex < loomBoardSize; columnIndex += 1)
        if (_board.every((boardRow) => boardRow[columnIndex])) columnIndex,
    ];
    final clearedLineCount = clearedRows.length + clearedColumns.length;
    final completedContract = _contractTargets.every(
      (target) =>
          clearedRows.contains(target.row) ||
          clearedColumns.contains(target.column),
    );

    var scoreAdded = piece.cells.length * 5;
    if (clearedLineCount > 0) {
      _lineCombo += 1;
      scoreAdded +=
          (clearedLineCount * 90) +
          ((clearedLineCount - 1) * 60) +
          ((_lineCombo - 1) * 25);
      for (var boardRow = 0; boardRow < loomBoardSize; boardRow += 1) {
        for (
          var boardColumn = 0;
          boardColumn < loomBoardSize;
          boardColumn += 1
        ) {
          if (clearedRows.contains(boardRow) ||
              clearedColumns.contains(boardColumn)) {
            _board[boardRow][boardColumn] = false;
          }
        }
      }
    } else {
      _lineCombo = 0;
    }

    if (completedContract) {
      _contractChain += 1;
      scoreAdded += 200 + (_contractChain * 80);
      _generateContract();
      _contractRefreshedThisHand = true;
    }

    var contractExpired = false;
    if (_hand.every((piece) => piece == null)) {
      if (!_contractRefreshedThisHand) {
        _contractHandsRemaining -= 1;
        if (_contractHandsRemaining == 0) {
          _contractChain = 0;
          _generateContract();
          contractExpired = true;
        }
      }
      _contractRefreshedThisHand = false;
      _generateHand();
    }

    _score += scoreAdded;
    if (_score > _bestScore) {
      _bestScore = _score;
    }
    _refreshGameOver();
    return PlacementResult(
      placed: true,
      clearedRows: List<int>.unmodifiable(clearedRows),
      clearedColumns: List<int>.unmodifiable(clearedColumns),
      contractCompleted: completedContract,
      contractExpired: contractExpired,
      scoreAdded: scoreAdded,
      gameOver: _gameOver,
    );
  }

  SignalLoomSnapshot snapshot() => SignalLoomSnapshot(
    board: _board,
    hand: _hand.map((piece) => piece?.id).toList(),
    score: _score,
    bestScore: _bestScore,
    lineCombo: _lineCombo,
    contractChain: _contractChain,
    contractHandsRemaining: _contractHandsRemaining,
    contractTargets: _contractTargets,
    contractRefreshedThisHand: _contractRefreshedThisHand,
    moves: _moves,
    randomState: _random.state,
  );

  bool _fits(LoomPiece piece, int row, int column) {
    for (final cell in piece.cells) {
      final targetRow = row + cell.row;
      final targetColumn = column + cell.column;
      if (targetRow < 0 ||
          targetRow >= loomBoardSize ||
          targetColumn < 0 ||
          targetColumn >= loomBoardSize ||
          _board[targetRow][targetColumn]) {
        return false;
      }
    }
    return true;
  }

  bool _hasPlacement(LoomPiece piece) {
    for (var row = 0; row <= loomBoardSize - piece.height; row += 1) {
      for (var column = 0; column <= loomBoardSize - piece.width; column += 1) {
        if (_fits(piece, row, column)) {
          return true;
        }
      }
    }
    return false;
  }

  void _refreshGameOver() {
    final remainingPieces = _hand.whereType<LoomPiece>().toList();
    _gameOver =
        remainingPieces.isNotEmpty &&
        remainingPieces.every((piece) => !_hasPlacement(piece));
  }

  void _generateHand() {
    _hand = List<LoomPiece?>.generate(3, (_) {
      final id =
          LoomPieceCatalog.generationBag[_random.nextInt(
            LoomPieceCatalog.generationBag.length,
          )];
      return LoomPieceCatalog.byId(id);
    });
  }

  void _generateContract() {
    final usesRow = _random.nextInt(2) == 0;
    final fixed = _random.nextInt(loomBoardSize);
    final first = _random.nextInt(loomBoardSize);
    var second = _random.nextInt(loomBoardSize - 1);
    if (second >= first) {
      second += 1;
    }
    _contractTargets = usesRow
        ? <LoomCell>[LoomCell(fixed, first), LoomCell(fixed, second)]
        : <LoomCell>[LoomCell(first, fixed), LoomCell(second, fixed)];
    _contractHandsRemaining = 2;
  }
}
