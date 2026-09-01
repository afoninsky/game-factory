import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/services.dart';
import 'package:route_puzzle/game/route_forge.dart';
import 'package:route_puzzle/game/route_forge_session.dart';

import '../support/fakes.dart';

void main() {
  group('RouteForgeGenerator', () {
    test('reconstructs the same certified puzzle from the same seed', () {
      final first = RouteForgeGenerator.generate(
        seed: 731,
        difficulty: ForgeDifficulty.medium,
      );
      final second = RouteForgeGenerator.generate(
        seed: 731,
        difficulty: ForgeDifficulty.medium,
      );

      expect(first.toJson(), second.toJson());
      expect(first.seed, 731);
    });

    test('produces solver-verified quality across every difficulty', () {
      for (final difficulty in ForgeDifficulty.values) {
        for (final seed in <int>[3, 17, 41, 89]) {
          final puzzle = RouteForgeGenerator.generate(
            seed: seed,
            difficulty: difficulty,
          );
          final solutions = RouteForgeSolver.findSolutions(puzzle, limit: 16);

          expect(solutions, isNotEmpty, reason: '$difficulty seed $seed');
          expect(
            solutions.every(
              (solution) => solution.pieceCount == puzzle.placementBudget,
            ),
            isTrue,
            reason: '$difficulty seed $seed has a shortcut',
          );
          expect(
            solutions.length,
            lessThanOrEqualTo(difficulty.maximumSolutions),
          );
          expect(
            puzzle.decisionJunctionCount,
            greaterThanOrEqualTo(difficulty.minimumDecisionJunctions),
          );
          expect(puzzle.certifiedSolution.first, puzzle.source);
          expect(puzzle.certifiedSolution.last, puzzle.target);
        }
      }
    });
  });

  group('ForgePiece', () {
    test('rotates straight and corner ports predictably', () {
      const straight = ForgePiece(ForgePieceKind.straight, 0);
      const corner = ForgePiece(ForgePieceKind.corner, 0);

      expect(straight.ports, <ForgeDirection>{
        ForgeDirection.east,
        ForgeDirection.west,
      });
      expect(straight.rotated().ports, <ForgeDirection>{
        ForgeDirection.north,
        ForgeDirection.south,
      });
      expect(corner.ports, <ForgeDirection>{
        ForgeDirection.north,
        ForgeDirection.east,
      });
      expect(corner.rotated().ports, <ForgeDirection>{
        ForgeDirection.east,
        ForgeDirection.south,
      });
    });
  });

  test('difficulty labels are player-facing Easy, Normal, and Hard', () {
    expect(
      ForgeDifficulty.values.map((difficulty) => difficulty.label),
      <String>['Easy', 'Normal', 'Hard'],
    );
  });

  group('RouteForgeEngine', () {
    test('connects the tutorial knots with the scarce straight piece', () {
      final engine = RouteForgeEngine(RoutePuzzle.tutorial());

      engine.selectToken(0);
      final result = engine.placeSelected(const ForgeCell(1, 1));

      expect(result.accepted, isTrue);
      expect(result.solved, isTrue);
      expect(engine.isSolved, isTrue);
      expect(engine.winningPath, <ForgeCell>[
        const ForgeCell(1, 0),
        const ForgeCell(1, 1),
        const ForgeCell(1, 2),
      ]);
    });

    test(
      'a plausible wrong branch exhausts the budget and remains undoable',
      () {
        final engine = RouteForgeEngine(RoutePuzzle.tutorial());

        engine.selectToken(1);
        engine.rotateSelected(turns: 3);
        final wrong = engine.placeSelected(const ForgeCell(1, 1));

        expect(wrong.accepted, isTrue);
        expect(wrong.solved, isFalse);
        expect(engine.isBudgetExhausted, isTrue);

        expect(engine.undo(), isTrue);
        expect(engine.isBudgetExhausted, isFalse);
        expect(engine.placements, isEmpty);
      },
    );

    test('rejects a piece whose ports cross maze walls', () {
      final engine = RouteForgeEngine(RoutePuzzle.tutorial());

      engine.selectToken(0);
      final result = engine.placeSelected(const ForgeCell(0, 1));

      expect(result.accepted, isFalse);
      expect(result.failure, PlacementFailure.crossesBarrier);
      expect(engine.placements, isEmpty);
    });

    test('round-trips puzzle, placements, rack rotations, and corrections', () {
      final engine = RouteForgeEngine(RoutePuzzle.tutorial());
      engine.selectToken(1);
      engine.rotateSelected(turns: 3);
      engine.placeSelected(const ForgeCell(1, 1));
      engine.undo();
      engine.selectToken(0);

      final restored = RouteForgeEngine.fromSnapshot(engine.snapshot());

      expect(restored.snapshot().toJson(), engine.snapshot().toJson());
      expect(restored.corrections, 1);
      expect(restored.selectedToken, 0);
    });
  });

  group('RouteForgeSession', () {
    testWidgets('routes enabled haptics through the native game adapter', (
      tester,
    ) async {
      const channel = MethodChannel('games_factory/route_forge_feedback');
      MethodCall? observed;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, (
        call,
      ) async {
        observed = call;
        return null;
      });
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          channel,
          null,
        ),
      );

      SystemForgeFeedback().play(
        ForgeFeedbackEvent.placed,
        soundEnabled: false,
        hapticsEnabled: true,
      );
      await tester.pump();

      expect(observed?.method, 'play');
      expect(observed?.arguments, <String, Object>{
        'event': 'placed',
        'soundEnabled': false,
        'hapticsEnabled': true,
      });
    });

    test('restores the approved settings and current generated puzzle', () {
      final feedback = RecordingForgeFeedback();
      final session = RouteForgeSession.restore(
        seedSource: SequenceSeedSource(<int>[31, 47]),
        feedback: feedback,
      );
      session.beginTutorial();
      session.selectToken(0);
      session.placeSelected(const ForgeCell(1, 1));
      session.finishTutorial();
      session.setDifficulty(ForgeDifficulty.hard);
      session.setSoundEnabled(false);
      session.setHapticsEnabled(true);

      final restored = RouteForgeSession.restore(
        seedSource: SequenceSeedSource(<int>[99]),
        feedback: RecordingForgeFeedback(),
        encoded: session.encode(),
      );

      expect(restored.tutorialSeen, isTrue);
      expect(restored.soundEnabled, isFalse);
      expect(restored.hapticsEnabled, isTrue);
      expect(restored.difficulty, ForgeDifficulty.hard);
      expect(
        restored.engine.snapshot().toJson(),
        session.engine.snapshot().toJson(),
      );
    });

    test('migrates a version-one save without replaying onboarding', () {
      final session = RouteForgeSession.restore(
        seedSource: SequenceSeedSource(<int>[31]),
        feedback: const SilentForgeFeedback(),
      );
      session.beginTutorial();
      session.selectToken(0);
      session.placeSelected(const ForgeCell(1, 1));
      session.finishTutorial();
      final legacy = jsonDecode(session.encode()) as Map<String, Object?>
        ..['version'] = 1
        ..remove('tutorialIntroDismissed')
        ..remove('bestElapsedMilliseconds');

      final restored = RouteForgeSession.restore(
        seedSource: SequenceSeedSource(<int>[47]),
        feedback: const SilentForgeFeedback(),
        encoded: jsonEncode(legacy),
      );

      expect(restored.tutorialSeen, isTrue);
      expect(restored.tutorialIntroDismissed, isTrue);
      expect(restored.isPaused, isFalse);
      expect(
        restored.engine.snapshot().toJson(),
        session.engine.snapshot().toJson(),
      );
    });

    test('falls back safely when persisted state is corrupt', () {
      final restored = RouteForgeSession.restore(
        seedSource: SequenceSeedSource(<int>[31]),
        feedback: const SilentForgeFeedback(),
        encoded: '{not valid route state',
      );

      expect(restored.tutorialSeen, isFalse);
      expect(restored.tutorialIntroDismissed, isFalse);
      expect(restored.isPaused, isTrue);
      expect(restored.engine.puzzle.seed, 0);
    });

    test('tracks active puzzle time and freezes it while paused or solved', () {
      final clock = MutableForgeClock();
      final session = RouteForgeSession.restore(
        seedSource: SequenceSeedSource(<int>[31]),
        feedback: RecordingForgeFeedback(),
        clock: clock,
      );
      session.beginTutorial();
      clock.advance(const Duration(minutes: 1, seconds: 5));
      session.tick();

      expect(session.elapsedLabel, '01:05');

      session.pause();
      clock.advance(const Duration(seconds: 20));
      session.tick();
      expect(session.elapsedLabel, '01:05');

      session.resume();
      clock.advance(const Duration(seconds: 4));
      session.selectToken(0);
      session.placeSelected(const ForgeCell(1, 1));
      clock.advance(const Duration(seconds: 20));
      session.tick();

      expect(session.elapsedLabel, '01:09');
    });

    test('persists elapsed puzzle time and resets it for a new labyrinth', () {
      final clock = MutableForgeClock();
      final session = RouteForgeSession.restore(
        seedSource: SequenceSeedSource(<int>[43, 67]),
        feedback: RecordingForgeFeedback(),
        clock: clock,
      );
      session.beginTutorial();
      session.selectToken(0);
      session.placeSelected(const ForgeCell(1, 1));
      session.finishTutorial();
      clock.advance(const Duration(seconds: 12));

      final restored = RouteForgeSession.restore(
        seedSource: SequenceSeedSource(<int>[67]),
        feedback: RecordingForgeFeedback(),
        clock: clock,
        encoded: session.encode(),
      );

      expect(restored.elapsedLabel, '00:12');

      restored.restartPuzzle();

      expect(restored.elapsedLabel, '00:00');
      expect(restored.engine.puzzle.seed, 67);
    });

    test('keeps the fastest local solve for each difficulty', () {
      final clock = MutableForgeClock();
      final session = RouteForgeSession.restore(
        seedSource: SequenceSeedSource(<int>[31, 47, 59, 71]),
        feedback: const SilentForgeFeedback(),
        clock: clock,
      );
      session.beginTutorial();
      session.selectToken(0);
      session.placeSelected(const ForgeCell(1, 1));
      session.finishTutorial();

      clock.advance(const Duration(seconds: 20));
      _solveCertifiedRoute(session);
      expect(session.bestElapsedLabelFor(ForgeDifficulty.easy), '00:20');

      session.nextPuzzle();
      clock.advance(const Duration(seconds: 30));
      _solveCertifiedRoute(session);
      expect(session.bestElapsedLabelFor(ForgeDifficulty.easy), '00:20');

      session.setDifficulty(ForgeDifficulty.medium);
      clock.advance(const Duration(seconds: 12));
      _solveCertifiedRoute(session);
      expect(session.bestElapsedLabelFor(ForgeDifficulty.medium), '00:12');
      expect(session.bestElapsedLabelFor(ForgeDifficulty.hard), '—');

      final restored = RouteForgeSession.restore(
        seedSource: SequenceSeedSource(<int>[83]),
        feedback: const SilentForgeFeedback(),
        clock: clock,
        encoded: session.encode(),
      );
      expect(restored.bestElapsedLabelFor(ForgeDifficulty.easy), '00:20');
      expect(restored.bestElapsedLabelFor(ForgeDifficulty.medium), '00:12');
    });

    test('keeps a replacement difficulty paused behind settings', () {
      final clock = MutableForgeClock();
      final session = RouteForgeSession.restore(
        seedSource: SequenceSeedSource(<int>[31, 47]),
        feedback: const SilentForgeFeedback(),
        clock: clock,
      );
      session.beginTutorial();
      session.selectToken(0);
      session.placeSelected(const ForgeCell(1, 1));
      session.finishTutorial();
      session.pause();

      session.setDifficulty(ForgeDifficulty.hard);
      clock.advance(const Duration(seconds: 30));

      expect(session.difficulty, ForgeDifficulty.hard);
      expect(session.isPaused, isTrue);
      expect(session.elapsedLabel, '00:00');
      session.resume();
      clock.advance(const Duration(seconds: 3));
      expect(session.elapsedLabel, '00:03');
    });

    test('emits distinct feedback for placement and completion', () {
      final feedback = RecordingForgeFeedback();
      final session = RouteForgeSession.restore(
        seedSource: SequenceSeedSource(<int>[7]),
        feedback: feedback,
      )..beginTutorial();

      session.selectToken(0);
      session.placeSelected(const ForgeCell(1, 1));

      expect(feedback.events, <ForgeFeedbackEvent>[ForgeFeedbackEvent.solved]);
    });

    test('explains why a selected piece was rejected', () {
      final session = RouteForgeSession.restore(
        seedSource: SequenceSeedSource(<int>[7]),
        feedback: const SilentForgeFeedback(),
      )..beginTutorial();

      session.selectToken(0);
      final result = session.placeSelected(const ForgeCell(0, 1));

      expect(result.failure, PlacementFailure.crossesBarrier);
      expect(session.prompt, contains('points through a wall'));

      session.rotateSelected();
      expect(session.prompt, contains('tap a cell'));
    });

    test('completes and advances a generated route without restarting', () {
      final session = RouteForgeSession.restore(
        seedSource: SequenceSeedSource(<int>[43, 67]),
        feedback: RecordingForgeFeedback(),
      );
      session.beginTutorial();
      session.selectToken(0);
      session.placeSelected(const ForgeCell(1, 1));
      session.finishTutorial();
      final firstSeed = session.engine.puzzle.seed;

      _solveCertifiedRoute(session);

      expect(session.engine.isSolved, isTrue);
      expect(session.puzzlesSolved, 1);

      session.nextPuzzle();

      expect(session.engine.puzzle.seed, isNot(firstSeed));
      expect(session.engine.placements, isEmpty);
      expect(session.engine.isSolved, isFalse);
    });

    test(
      'restart discards the current puzzle and generates a new labyrinth',
      () {
        final session = RouteForgeSession.restore(
          seedSource: SequenceSeedSource(<int>[43, 67]),
          feedback: RecordingForgeFeedback(),
        );
        session.beginTutorial();
        session.selectToken(0);
        session.placeSelected(const ForgeCell(1, 1));
        session.finishTutorial();
        final firstSeed = session.engine.puzzle.seed;

        session.restartPuzzle();

        expect(session.engine.puzzle.seed, isNot(firstSeed));
        expect(session.engine.puzzle.seed, 67);
        expect(session.engine.placements, isEmpty);
      },
    );

    test(
      'soaks generated solve, replay, restore, and next-route transitions',
      () {
        final seedSource = SequenceSeedSource(
          List<int>.generate(256, (index) => 1009 + (index * 7919)),
        );
        var session = RouteForgeSession.restore(
          seedSource: seedSource,
          feedback: const SilentForgeFeedback(),
        );
        session.beginTutorial();
        session.selectToken(0);
        session.placeSelected(const ForgeCell(1, 1));
        session.finishTutorial();
        var expectedSolved = 0;

        for (final difficulty in ForgeDifficulty.values) {
          session.setDifficulty(difficulty);
          for (var route = 0; route < 30; route += 1) {
            _solveCertifiedRoute(session);
            expectedSolved += 1;
            expect(session.engine.isSolved, isTrue);
            expect(
              session.engine.placements.length,
              session.engine.puzzle.placementBudget,
            );

            if (route % 10 == 0) {
              final replayedSeed = session.engine.puzzle.seed;
              session.replayPuzzle();
              expect(session.engine.puzzle.seed, replayedSeed);
              expect(session.engine.placements, isEmpty);
              _solveCertifiedRoute(session);
              expectedSolved += 1;
            }

            session.nextPuzzle();
            expect(session.engine.isSolved, isFalse);
            expect(session.engine.placements, isEmpty);
            expect(session.engine.selectedToken, isNull);

            if (route % 15 == 14) {
              session = RouteForgeSession.restore(
                seedSource: seedSource,
                feedback: const SilentForgeFeedback(),
                encoded: session.encode(),
              );
            }
          }
        }

        expect(expectedSolved, 99);
        expect(session.puzzlesSolved, expectedSolved);
      },
      timeout: const Timeout(Duration(minutes: 2)),
    );
  });
}

void _solveCertifiedRoute(RouteForgeSession session) {
  final path = session.engine.puzzle.certifiedSolution;
  for (var index = 1; index < path.length - 1; index += 1) {
    final cell = path[index];
    final ports = <ForgeDirection>{
      cell.directionTo(path[index - 1]),
      cell.directionTo(path[index + 1]),
    };
    final kind = ports.first.opposite == ports.last
        ? ForgePieceKind.straight
        : ForgePieceKind.corner;
    final tokenIndex =
        List<int>.generate(
          session.engine.puzzle.rack.length,
          (token) => token,
        ).firstWhere(
          (token) =>
              !session.engine.isTokenUsed(token) &&
              session.engine.puzzle.rack[token] == kind,
        );
    session.selectToken(tokenIndex);
    while (!_samePorts(session.engine.pieceForToken(tokenIndex).ports, ports)) {
      session.rotateSelected();
    }
    expect(session.placeSelected(cell).accepted, isTrue);
  }
}

bool _samePorts(Set<ForgeDirection> first, Set<ForgeDirection> second) =>
    first.length == second.length && first.containsAll(second);
