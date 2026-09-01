import 'dart:convert';

import 'package:endless_blocks/game/signal_loom.dart';
import 'package:endless_blocks/game/signal_loom_session.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fakes.dart';

void main() {
  group('SignalLoomEngine', () {
    test('uses the injected seed deterministically', () {
      final first = SignalLoomEngine.newGame(seed: 42);
      final second = SignalLoomEngine.newGame(seed: 42);

      expect(
        first.hand.map((piece) => piece?.id),
        second.hand.map((piece) => piece?.id),
      );
      expect(first.contractTargets, second.contractTargets);
      expect(first.snapshot().randomState, second.snapshot().randomState);
    });

    test('places a piece and rejects overlap', () {
      final engine = SignalLoomEngine.newGame(seed: 12);
      final piece = engine.hand[0]!;

      final result = engine.placePiece(0, 0, 0);

      expect(result.placed, isTrue);
      expect(engine.moves, 1);
      expect(engine.score, piece.cells.length * 5);
      for (final cell in piece.cells) {
        expect(engine.isOccupied(cell.row, cell.column), isTrue);
      }
      expect(engine.placePiece(1, 0, 0).placed, isFalse);
    });

    test('clearing through both knots completes a contract', () {
      final board = _emptyBoard();
      for (var column = 0; column < loomBoardSize - 1; column += 1) {
        board[0][column] = true;
      }
      final engine = SignalLoomEngine.fromSnapshot(
        _snapshot(
          board: board,
          hand: const <String?>['knot', null, null],
          contractTargets: const <LoomCell>[LoomCell(0, 0), LoomCell(0, 8)],
        ),
      );

      final result = engine.placePiece(0, 0, 8);

      expect(result.placed, isTrue);
      expect(result.clearedRows, <int>[0]);
      expect(result.contractCompleted, isTrue);
      expect(result.contractExpired, isFalse);
      expect(engine.contractChain, 1);
      expect(engine.contractHandsRemaining, 2);
      expect(
        List<bool>.generate(
          loomBoardSize,
          (column) => engine.isOccupied(0, column),
        ),
        everyElement(isFalse),
      );
    });

    test('an expired two-hand contract resets only its chain', () {
      final engine = SignalLoomEngine.fromSnapshot(
        _snapshot(
          hand: const <String?>['knot', 'knot', 'knot'],
          contractChain: 3,
          contractHandsRemaining: 1,
          contractTargets: const <LoomCell>[LoomCell(8, 0), LoomCell(8, 8)],
        ),
      );

      expect(engine.placePiece(0, 0, 0).contractExpired, isFalse);
      expect(engine.placePiece(1, 1, 1).contractExpired, isFalse);
      final result = engine.placePiece(2, 2, 2);

      expect(result.contractExpired, isTrue);
      expect(engine.contractChain, 0);
      expect(engine.contractHandsRemaining, 2);
      expect(engine.score, 15);
      expect(engine.hand, everyElement(isNotNull));
    });

    test('detects when no remaining piece has a valid placement', () {
      final board = List<List<bool>>.generate(
        loomBoardSize,
        (row) => List<bool>.generate(
          loomBoardSize,
          (column) => (row + column).isEven,
        ),
      );

      final engine = SignalLoomEngine.fromSnapshot(
        _snapshot(
          board: board,
          hand: const <String?>['patch', 'patch', 'patch'],
        ),
      );

      expect(engine.gameOver, isTrue);
      expect(engine.placePiece(0, 0, 0).placed, isFalse);
    });

    test('round-trips every gameplay field through the save codec', () {
      final engine = SignalLoomEngine.newGame(seed: 91);
      engine.placePiece(0, 0, 0);
      final encoded = SavedSignalLoomSession(
        run: engine.snapshot(),
        tutorialSeen: true,
        soundEnabled: false,
        hapticsEnabled: true,
      ).encode();

      final restored = SavedSignalLoomSession.tryDecode(encoded);

      expect(restored, isNotNull);
      expect(restored!.run.toJson(), engine.snapshot().toJson());
      expect(restored.tutorialSeen, isTrue);
      expect(restored.soundEnabled, isFalse);
      expect(restored.hapticsEnabled, isTrue);
    });

    test('rejects corrupt save data without throwing', () {
      expect(SavedSignalLoomSession.tryDecode('not-json'), isNull);
      expect(
        SavedSignalLoomSession.tryDecode(
          '{"version":1,"run":{"version":1,"board":[]}}',
        ),
        isNull,
      );
    });
  });

  test('session restores gameplay and settings after a process restart', () {
    final first =
        SignalLoomSession.restore(
            seedSource: FixedSeedSource(55),
            feedback: const SilentLoomFeedback(),
          )
          ..markTutorialSeen()
          ..setSoundEnabled(false)
          ..selectPiece(0);
    first.placeSelected(0, 0);

    final restored = SignalLoomSession.restore(
      seedSource: FixedSeedSource(99),
      feedback: const SilentLoomFeedback(),
      encoded: first.encode(),
    );

    expect(restored.tutorialSeen, isTrue);
    expect(restored.soundEnabled, isFalse);
    expect(restored.engine.moves, 1);
    expect(restored.engine.score, first.engine.score);
    expect(
      restored.engine.snapshot().toJson(),
      first.engine.snapshot().toJson(),
    );
  });

  test('session gives a visible retry cue after a rejected placement', () {
    final session =
        SignalLoomSession.restore(
            seedSource: FixedSeedSource(55),
            feedback: const SilentLoomFeedback(),
          )
          ..markTutorialSeen()
          ..selectPiece(0);

    final rejected = session.placeSelected(-1, -1);

    expect(rejected.placed, isFalse);
    expect(session.placementRejected, isTrue);
    expect(session.selectedPieceIndex, 0);

    final accepted = session.placeSelected(4, 4);

    expect(accepted.placed, isTrue);
    expect(session.placementRejected, isFalse);
    expect(session.selectedPieceIndex, isNull);
  });

  test('an older save preserves its run but shows the upgraded guide once', () {
    final first =
        SignalLoomSession.restore(
            seedSource: FixedSeedSource(55),
            feedback: const SilentLoomFeedback(),
          )
          ..markTutorialSeen()
          ..setSoundEnabled(false)
          ..selectPiece(0);
    first.placeSelected(0, 0);
    final oldPayload = Map<String, Object?>.from(
      jsonDecode(first.encode()) as Map<String, Object?>,
    )..remove('guideVersion');

    final restored = SignalLoomSession.restore(
      seedSource: FixedSeedSource(99),
      feedback: const SilentLoomFeedback(),
      encoded: jsonEncode(oldPayload),
    );

    expect(restored.tutorialSeen, isFalse);
    expect(restored.soundEnabled, isFalse);
    expect(restored.engine.moves, 1);
    expect(restored.engine.score, first.engine.score);
  });
}

List<List<bool>> _emptyBoard() => List<List<bool>>.generate(
  loomBoardSize,
  (_) => List<bool>.filled(loomBoardSize, false),
);

SignalLoomSnapshot _snapshot({
  List<List<bool>>? board,
  List<String?> hand = const <String?>['knot', 'dash_2', 'reed_2'],
  int score = 0,
  int bestScore = 0,
  int lineCombo = 0,
  int contractChain = 0,
  int contractHandsRemaining = 2,
  List<LoomCell> contractTargets = const <LoomCell>[
    LoomCell(4, 1),
    LoomCell(4, 7),
  ],
  bool contractRefreshedThisHand = false,
  int moves = 0,
  int randomState = 7,
}) {
  return SignalLoomSnapshot(
    board: board ?? _emptyBoard(),
    hand: hand,
    score: score,
    bestScore: bestScore,
    lineCombo: lineCombo,
    contractChain: contractChain,
    contractHandsRemaining: contractHandsRemaining,
    contractTargets: contractTargets,
    contractRefreshedThisHand: contractRefreshedThisHand,
    moves: moves,
    randomState: randomState,
  );
}
