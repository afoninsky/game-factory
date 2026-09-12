import 'package:flutter_test/flutter_test.dart';
import 'package:fuse_garden/game/garden_rules.dart';
import 'package:fuse_garden/game/garden_session.dart';

void main() {
  test('elapsed time advances in exact two-second steps', () {
    final session = GardenSession(seed: 41);

    session.elapse(const Duration(milliseconds: 1999));
    expect(session.state.step, 0);
    session.elapse(const Duration(milliseconds: 1));
    expect(session.state.step, 1);
  });

  test('inactive sessions do not consume elapsed time', () {
    final session = GardenSession(seed: 41)..setActive(false);

    session.elapse(growthStepDuration * 2);
    expect(session.burn(const GardenPosition(2, 2)), isFalse);
    expect(session.state.step, 0);
    expect(session.state.score, 0);
    expect(session.elapsed, Duration.zero);
  });

  test('outlook is cached until the garden state changes', () {
    final session = GardenSession(seed: 41);
    final first = session.outlook;

    expect(identical(session.outlook, first), isTrue);
    session.elapse(const Duration(milliseconds: 500));
    expect(identical(session.outlook, first), isTrue);
    expect(session.secondsUntilGrowth, 1.5);

    session.elapse(const Duration(milliseconds: 1500));
    expect(identical(session.outlook, first), isFalse);
  });

  test('countdown listeners update at readable tenths, not render frames', () {
    final session = GardenSession(seed: 41);
    var notifications = 0;
    session.addListener(() => notifications++);

    session.elapse(const Duration(milliseconds: 33));
    session.elapse(const Duration(milliseconds: 33));
    session.elapse(const Duration(milliseconds: 34));

    expect(notifications, 1);
    expect(session.secondsUntilGrowth, 1.9);
  });

  test('restart uses a new deterministic seed and retains session best', () {
    final session = GardenSession(seed: 41);
    session.burn(const GardenPosition(2, 2));
    final firstScore = session.state.score;

    session.restart();

    expect(session.state.seed, 42);
    expect(session.state.score, 0);
    expect(session.localBest, firstScore);
  });

  test('snapshot restores the exact atomic state and stays paused', () {
    final original = GardenSession(seed: 73);
    expect(original.burn(const GardenPosition(2, 2)), isTrue);
    original.elapse(const Duration(milliseconds: 650));
    final encoded = original.snapshot();
    final restored = GardenSession(seed: 1);

    expect(restored.restore(encoded), isTrue);
    expect(restored.active, isFalse);
    expect(restored.elapsed, original.elapsed);
    expect(restored.state.seed, original.state.seed);
    expect(restored.state.cells, orderedEquals(original.state.cells));
    expect(
      restored.state.flowerKinds,
      orderedEquals(original.state.flowerKinds),
    );
    expect(restored.state.forecast?.source, original.state.forecast?.source);
    expect(restored.state.forecast?.target, original.state.forecast?.target);
    expect(restored.state.burnUsedThisStep, isTrue);

    original.elapse(const Duration(milliseconds: 1350));
    restored.setActive(true);
    restored.elapse(const Duration(milliseconds: 1350));
    expect(restored.state.cells, orderedEquals(original.state.cells));
    expect(restored.state.forecast?.source, original.state.forecast?.source);
    expect(restored.state.forecast?.target, original.state.forecast?.target);
  });

  test('corrupt snapshot leaves the fresh garden untouched', () {
    final session = GardenSession(seed: 41);
    final before = session.state;

    expect(session.restore('{"schemaVersion":1,"seed":"broken"}'), isFalse);
    expect(identical(session.state, before), isTrue);
  });
}
