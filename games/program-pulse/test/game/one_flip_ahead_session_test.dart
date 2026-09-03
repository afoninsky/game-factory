import 'package:flutter_test/flutter_test.dart';
import 'package:one_flip_ahead/game/one_flip_ahead_puzzles.dart';
import 'package:one_flip_ahead/game/one_flip_ahead_rules.dart';
import 'package:one_flip_ahead/game/one_flip_ahead_session.dart';

void main() {
  test('tutorial teaches movement before exposing a timed rotation', () {
    final session = OneFlipAheadSession(
      initialSeed: 101,
      now: () => DateTime.utc(2026, 9, 2, 12),
    );
    addTearDown(session.dispose);

    expect(session.visibleBeat, 0);
    expect(session.decisionSwitchIds, isEmpty);
    _completeStep(session);
    expect(session.visibleBeat, 1);
    expect(session.decisionSwitchIds, isEmpty);

    _completeStep(session);
    expect(session.visibleBeat, 2);
    expect(session.deliveredPulseIds, contains('triangle-1'));
    expect(session.decisionSwitchIds, <String>{'A'});
    expect(session.score, 100);
    expect(session.streak, 1);

    session.toggleTurntable('A');
    expect(session.hasCommand('A', 3), isTrue);
    expect(session.displayedSwitchStates['A'], SwitchState.right);
    _completeStep(session);

    expect(session.result?.succeeded, isTrue);
    expect(session.result?.optimalProgram, isTrue);
    expect(session.score, 225);
    expect(session.mealsDelivered, 2);
  });

  test('wrong route breaks one plate and retries only its decision beat', () {
    final session = OneFlipAheadSession(initialSeed: 101);
    addTearDown(session.dispose);

    _completeStep(session);
    _completeStep(session);
    _completeStep(session);
    expect(session.result?.failure?.kind, PulseFailureKind.wrongExit);
    expect(session.visibleBeat, 3);
    expect(session.platesRemaining, 4);
    expect(session.streak, 0);

    session.recoverFailure();
    expect(session.result, isNull);
    expect(session.visibleBeat, 2);
    expect(session.decisionSwitchIds, <String>{'A'});
    expect(session.score, 100);
    expect(session.canAdvance, isTrue);
  });

  test('idle play reaches the one obvious game-over condition', () {
    final session = OneFlipAheadSession(initialSeed: 101);
    addTearDown(session.dispose);

    _completeStep(session);
    _completeStep(session);
    for (var strike = 0; strike < session.maximumPlates; strike += 1) {
      _completeStep(session);
      if (!session.isGameOver) session.recoverFailure();
    }

    expect(session.isGameOver, isTrue);
    expect(session.platesRemaining, 0);
    expect(session.canAdvance, isFalse);
    expect(session.score, 100);
  });

  test('paused movement freezes direct input and resumes at the same beat', () {
    final session = OneFlipAheadSession(initialSeed: 101);
    addTearDown(session.dispose);

    expect(session.startStep(), isTrue);
    expect(session.visibleBeat, 1);
    session.pausePlayback();
    expect(session.isPlaybackPaused, isTrue);
    expect(session.startStep(), isFalse);
    expect(session.resumePlayback(), isTrue);
    session.completeStep();

    expect(session.isPlaying, isFalse);
    expect(session.visibleBeat, 1);
    expect(session.result, isNull);
  });

  test('selected difficulty persists after the tutorial kitchen', () {
    final source = _SequenceSeedSource(<int>[300, 301]);
    final session = OneFlipAheadSession(
      seedSource: source,
      initialSeed: 101,
      preferredDifficulty: PulseDifficulty.normal,
    );
    addTearDown(session.dispose);

    session.nextNetwork();
    expect(session.level.difficulty, PulseDifficulty.normal);
    expect(session.maximumPlates, 3);
    session.nextNetwork();
    expect(session.level.difficulty, PulseDifficulty.normal);
  });
}

void _completeStep(OneFlipAheadSession session) {
  expect(session.startStep(), isTrue);
  session.completeStep();
}

final class _SequenceSeedSource implements OneFlipAheadSeedSource {
  _SequenceSeedSource(this._values);

  final List<int> _values;
  int _index = 0;

  @override
  int nextSeed() => _values[_index++];
}
