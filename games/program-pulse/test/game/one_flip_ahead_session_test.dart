import 'package:flutter_test/flutter_test.dart';
import 'package:one_flip_ahead/game/one_flip_ahead_puzzles.dart';
import 'package:one_flip_ahead/game/one_flip_ahead_session.dart';

void main() {
  test('session preserves the plan through run, scrub, and edit', () {
    final session = OneFlipAheadSession(
      initialSeed: 101,
      now: () => DateTime.utc(2026, 9, 2, 12),
    );
    addTearDown(session.dispose);

    session.toggleCommand('A', 3);
    session.runPlan();
    expect(session.isPlaying, isTrue);
    expect(session.visibleBeat, 0);
    while (session.advancePlayback()) {}

    expect(session.result?.succeeded, isTrue);
    expect(session.result?.optimalProgram, isTrue);
    expect(session.visibleBeat, 3);
    session.scrubTo(1);
    expect(session.visibleBeat, 1);
    session.editPlan();
    expect(session.result, isNull);
    expect(session.hasCommand('A', 3), isTrue);
    expect(
      session.debugEvents.map((event) => event.type),
      containsAll(<String>[
        'command_added',
        'run_started',
        'run_finished',
        'scrubbed',
        'edit_plan',
      ]),
    );
  });

  test('command budget rejects spam without changing the plan', () {
    final session = OneFlipAheadSession(
      initialDifficulty: PulseDifficulty.easy,
      initialSeed: 22,
    );
    addTearDown(session.dispose);

    session.toggleCommand('A', 1);
    session.toggleCommand('A', 2);
    session.toggleCommand('A', 3);
    session.toggleCommand('B', 1);

    expect(session.commands, hasLength(3));
    expect(session.hasCommand('B', 1), isFalse);
    expect(session.debugEvents.last.type, 'command_rejected_budget');
  });

  test('next network leaves tutorial and consumes injected seed', () {
    final source = _SequenceSeedSource(<int>[700, 701]);
    final session = OneFlipAheadSession(seedSource: source, initialSeed: 101);
    addTearDown(session.dispose);

    session.nextNetwork();
    expect(session.level.difficulty, PulseDifficulty.easy);
    expect(session.level.seed, 700);
    session.nextNetwork();
    expect(session.level.seed, 701);
  });

  test('paused playback freezes and resumes at the same beat', () {
    final session = OneFlipAheadSession(initialSeed: 101);
    addTearDown(session.dispose);
    session.toggleCommand('A', 3);
    session.runPlan();
    session.advancePlayback();
    expect(session.visibleBeat, 1);

    session.pausePlayback();
    expect(session.isPlaybackPaused, isTrue);
    expect(session.advancePlayback(), isFalse);
    expect(session.visibleBeat, 1);
    session.chooseDifficulty(PulseDifficulty.normal);
    session.clearPlan();
    expect(session.level.difficulty, PulseDifficulty.tutorial);
    expect(session.result, isNotNull);
    expect(session.resumePlayback(), isTrue);
    while (session.advancePlayback()) {}

    expect(session.result?.succeeded, isTrue);
    expect(session.visibleBeat, 3);
  });
}

final class _SequenceSeedSource implements OneFlipAheadSeedSource {
  _SequenceSeedSource(this._values);

  final List<int> _values;
  int _index = 0;

  @override
  int nextSeed() => _values[_index++];
}
