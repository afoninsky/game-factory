import 'package:flutter_test/flutter_test.dart';
import 'package:one_flip_ahead/game/one_flip_ahead_puzzles.dart';
import 'package:one_flip_ahead/game/one_flip_ahead_rules.dart';
import 'package:one_flip_ahead/game/one_flip_ahead_session.dart';

void main() {
  test('tutorial teaches two moves before exposing direct rotation', () {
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
    expect(session.result, isNull);

    _completeStep(session);
    expect(session.visibleBeat, 2);
    expect(session.deliveredPulseIds, contains('triangle-1'));
    expect(session.decisionSwitchIds, <String>{'A'});
    expect(session.highlightedTargetExitIds, <String>{'RIGHT'});

    session.toggleTurntable('A');
    expect(session.hasCommand('A', 3), isTrue);
    expect(session.displayedSwitchStates['A'], SwitchState.right);
    _completeStep(session);

    expect(session.result?.succeeded, isTrue);
    expect(session.result?.optimalProgram, isTrue);
    expect(
      session.debugEvents.map((event) => event.type),
      containsAll(<String>[
        'movement_started',
        'movement_finished',
        'turn_added',
        'kitchen_completed',
      ]),
    );
  });

  test('wrong route rewinds to the causal turntable choice', () {
    final session = OneFlipAheadSession(initialSeed: 101);
    addTearDown(session.dispose);

    _completeStep(session);
    _completeStep(session);
    _completeStep(session);
    expect(session.result?.failure?.kind, PulseFailureKind.wrongExit);
    expect(session.visibleBeat, 3);

    session.rewindFailure();
    expect(session.result, isNull);
    expect(session.visibleBeat, 2);
    expect(session.decisionSwitchIds, <String>{'A'});
    expect(session.canAdvance, isTrue);
  });

  test('paused movement freezes direct input and resumes at the same beat', () {
    final session = OneFlipAheadSession(initialSeed: 101);
    addTearDown(session.dispose);

    expect(session.startStep(), isTrue);
    expect(session.visibleBeat, 1);
    session.pausePlayback();
    expect(session.isPlaybackPaused, isTrue);
    expect(session.startStep(), isFalse);
    expect(session.visibleBeat, 1);
    expect(session.resumePlayback(), isTrue);
    session.completeStep();

    expect(session.isPlaying, isFalse);
    expect(session.visibleBeat, 1);
    expect(session.result, isNull);
  });

  test('completed kitchens progress through increasing meal complexity', () {
    final source = _SequenceSeedSource(<int>[200, 300, 400, 401]);
    final session = OneFlipAheadSession(seedSource: source, initialSeed: 101);
    addTearDown(session.dispose);

    session.nextNetwork();
    expect(session.level.difficulty, PulseDifficulty.easy);
    expect(session.level.puzzle.pulses, hasLength(2));
    session.nextNetwork();
    expect(session.level.difficulty, PulseDifficulty.normal);
    expect(session.level.puzzle.pulses, hasLength(3));
    session.nextNetwork();
    expect(session.level.difficulty, PulseDifficulty.hard);
    expect(session.level.puzzle.pulses, hasLength(4));
    session.nextNetwork();
    expect(session.level.difficulty, PulseDifficulty.hard);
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
