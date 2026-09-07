import 'package:flutter_test/flutter_test.dart';
import 'package:one_flip_ahead/game/one_flip_ahead_mode.dart';
import 'package:one_flip_ahead/game/one_flip_ahead_puzzles.dart';
import 'package:one_flip_ahead/game/one_flip_ahead_rules.dart';
import 'package:one_flip_ahead/game/one_flip_ahead_session.dart';

void main() {
  test('a delivery before a deadline can only score once across retries', () {
    final session = OneFlipAheadSession(
      initialDifficulty: PulseDifficulty.easy,
      preferredDifficulty: PulseDifficulty.easy,
      initialSeed: 200,
    );
    addTearDown(session.dispose);
    _completeStep(session);
    _completeStep(session);
    for (var attempt = 0; attempt < 3; attempt += 1) {
      session.setTurntableState('B', SwitchState.right);
      _completeStep(session);
      expect(session.result?.failure?.kind, PulseFailureKind.deadline);
      expect(session.score, 100);
      expect(session.mealsDelivered, 1);
      expect(session.lastDeliveryCount, attempt == 0 ? 1 : 0);
      session.recoverFailure();
    }
    session.setTurntableState('A', SwitchState.right);
    session.setTurntableState('B', SwitchState.right);
    _completeStep(session);
    expect(session.result?.succeeded, isTrue);
    expect(session.mealsDelivered, 2);
    expect(session.lastDeliveryCount, 1);

    // A new kitchen reuses pulse IDs but supplies new scoring opportunities.
    session.restartShift(includeTutorial: true);
    _completeStep(session);
    _completeStep(session);
    expect(session.score, 100);
    expect(session.mealsDelivered, 1);
  });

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

  test('Arcade can prepare every turntable before a dish arrives', () {
    final session = OneFlipAheadSession(
      mode: OneFlipAheadMode.arcade,
      initialSeed: 101,
    );
    addTearDown(session.dispose);

    expect(session.decisionSwitchIds, isEmpty);
    expect(session.interactiveSwitchIds, <String>{'A'});

    session.toggleTurntable('A');

    expect(session.hasCommand('A', 1), isTrue);
    expect(session.displayedSwitchStates['A'], SwitchState.right);
  });

  test('Step keeps just-in-time turntable availability', () {
    final session = OneFlipAheadSession(
      mode: OneFlipAheadMode.step,
      initialSeed: 101,
    );
    addTearDown(session.dispose);

    expect(session.interactiveSwitchIds, isEmpty);
    session.toggleTurntable('A');
    expect(session.commands, isEmpty);
  });

  test('tutorial wrong route retries its beat without breaking a plate', () {
    final session = OneFlipAheadSession(initialSeed: 101);
    addTearDown(session.dispose);

    _completeStep(session);
    _completeStep(session);
    _completeStep(session);
    expect(session.result?.failure?.kind, PulseFailureKind.wrongExit);
    expect(session.visibleBeat, 3);
    expect(session.platesRemaining, 5);
    expect(session.streak, 0);

    session.recoverFailure();
    expect(session.result, isNull);
    expect(session.visibleBeat, 2);
    expect(session.decisionSwitchIds, <String>{'A'});
    expect(session.score, 100);
    expect(session.canAdvance, isTrue);
  });

  test('idle play reaches the one obvious game-over condition', () {
    final session = OneFlipAheadSession(
      initialDifficulty: PulseDifficulty.easy,
      preferredDifficulty: PulseDifficulty.easy,
      initialSeed: 200,
    );
    addTearDown(session.dispose);

    for (var strike = 0; strike < session.maximumPlates; strike += 1) {
      while (session.result == null) {
        _completeStep(session);
      }
      expect(session.result?.failure, isNotNull);
      if (!session.isGameOver) session.recoverFailure();
    }

    expect(session.isGameOver, isTrue);
    expect(session.platesRemaining, 0);
    expect(session.canAdvance, isFalse);
    expect(session.score, greaterThanOrEqualTo(0));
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

  test('efficiency rewards only accepted minimal actions and steps', () {
    expect(
      oneFlipAheadEfficiencyBonus(
        acceptedSteps: 5,
        minimumSteps: 5,
        switchChanges: 2,
        minimumSwitchChanges: 2,
      ),
      200,
    );
    expect(
      oneFlipAheadEfficiencyBonus(
        acceptedSteps: 7,
        minimumSteps: 5,
        switchChanges: 4,
        minimumSwitchChanges: 2,
      ),
      50,
    );
    expect(
      oneFlipAheadEfficiencyBonus(
        acceptedSteps: 99,
        minimumSteps: 5,
        switchChanges: 99,
        minimumSwitchChanges: 2,
      ),
      0,
    );
  });

  test('switch spam cannot score and reduces the completion bonus', () {
    final optimal = OneFlipAheadSession(
      initialDifficulty: PulseDifficulty.easy,
      preferredDifficulty: PulseDifficulty.easy,
      initialSeed: 200,
    );
    final spammed = OneFlipAheadSession(
      initialDifficulty: PulseDifficulty.easy,
      preferredDifficulty: PulseDifficulty.easy,
      initialSeed: 200,
    );
    addTearDown(optimal.dispose);
    addTearDown(spammed.dispose);

    _completeCertifiedKitchen(optimal, spam: false);
    _completeCertifiedKitchen(spammed, spam: true);

    expect(optimal.result?.succeeded, isTrue);
    expect(spammed.result?.succeeded, isTrue);
    expect(optimal.lastEfficiencyBonus, 200);
    expect(spammed.lastEfficiencyBonus, lessThan(200));
    expect(
      optimal.score - optimal.lastEfficiencyBonus,
      spammed.score - spammed.lastEfficiencyBonus,
    );
    expect(
      spammed.switchChangesThisKitchen,
      greaterThan(optimal.switchChangesThisKitchen),
    );
  });

  test(
    'Arcade uses fixed delivery points and a silent clean-kitchen bonus',
    () {
      final session = OneFlipAheadSession(
        mode: OneFlipAheadMode.arcade,
        initialDifficulty: PulseDifficulty.easy,
        preferredDifficulty: PulseDifficulty.easy,
        initialSeed: 200,
      );
      addTearDown(session.dispose);

      _completeCertifiedKitchen(session, spam: false);

      expect(session.result?.succeeded, isTrue);
      expect(session.mealsDelivered, 2);
      expect(session.score, 400);
      expect(session.lastEfficiencyBonus, 0);
    },
  );

  test('a broken plate removes the Arcade clean-kitchen bonus', () {
    final session = OneFlipAheadSession(
      mode: OneFlipAheadMode.arcade,
      initialDifficulty: PulseDifficulty.easy,
      preferredDifficulty: PulseDifficulty.easy,
      initialSeed: 200,
    );
    addTearDown(session.dispose);

    while (session.result == null) {
      _completeStep(session);
    }
    expect(session.result?.failure, isNotNull);
    session.recoverFailure();

    _completeCertifiedKitchen(session, spam: false);

    expect(session.result?.succeeded, isTrue);
    expect(session.score, 200);
    expect(session.lastEfficiencyBonus, 0);
  });

  test('Step retains streak delivery points and efficiency bonus', () {
    final session = OneFlipAheadSession(
      mode: OneFlipAheadMode.step,
      initialDifficulty: PulseDifficulty.easy,
      preferredDifficulty: PulseDifficulty.easy,
      initialSeed: 200,
    );
    addTearDown(session.dispose);

    _completeCertifiedKitchen(session, spam: false);

    expect(session.score, 425);
    expect(session.lastEfficiencyBonus, 200);
  });
}

void _completeStep(OneFlipAheadSession session) {
  expect(session.startStep(), isTrue);
  session.completeStep();
}

void _completeCertifiedKitchen(
  OneFlipAheadSession session, {
  required bool spam,
}) {
  final certified = const OneFlipAheadRules().run(
    session.level.puzzle,
    session.level.certifiedSolution,
  );
  while (session.result == null) {
    final wantedStates = certified.snapshotAt(session.nextBeat).switchStates;
    for (final switchId in session.decisionSwitchIds) {
      final wanted = wantedStates[switchId]!;
      final current = session.displayedSwitchStates[switchId]!;
      final toggles = spam
          ? (current == wanted ? 2 : 3)
          : (current == wanted ? 0 : 1);
      for (var index = 0; index < toggles; index += 1) {
        final scoreBefore = session.score;
        session.toggleTurntable(switchId);
        expect(session.score, scoreBefore);
      }
    }
    _completeStep(session);
  }
}

final class _SequenceSeedSource implements OneFlipAheadSeedSource {
  _SequenceSeedSource(this._values);

  final List<int> _values;
  int _index = 0;

  @override
  int nextSeed() => _values[_index++];
}
