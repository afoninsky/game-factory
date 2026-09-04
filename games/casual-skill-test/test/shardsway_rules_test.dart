import 'package:casual_skill_test/game/shardsway_rules.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('idle play reaches game over without scoring', () {
    final session = ShardswaySession(seed: 7)..start();

    _advanceFor(session, 8);

    expect(session.phase, ShardswayPhase.gameOver);
    expect(session.score, 0);
    expect(session.banks, 0);
  });

  test('holding forever cannot score and eventually exposes the core', () {
    final session = ShardswaySession(seed: 11)..start();

    expect(session.press(), isTrue);
    _advanceFor(session, 20);

    expect(session.phase, ShardswayPhase.gameOver);
    expect(session.score, 0);
    expect(session.capturedCount, lessThanOrEqualTo(session.config.capacity));
  });

  test('rapid empty pulses do not produce points', () {
    final session = ShardswaySession(seed: 17)..start();

    for (var i = 0; i < 80 && session.phase == ShardswayPhase.playing; i++) {
      if (session.canPress) {
        session.press();
      }
      _advanceFor(session, .04);
      session.release();
    }

    expect(session.score, 0);
    expect(session.banks, 0);
  });

  test('a caught shard banks once and only on release', () {
    final session = ShardswaySession(
      seed: 23,
      config: const ShardswayConfig(
        initialSpawnDelay: .1,
        baseSpawnInterval: 10,
        minimumSpawnInterval: 10,
        baseShardSpeed: .5,
        maximumShardSpeed: .5,
      ),
    )..start();

    session.press();
    while (session.capturedCount == 0 &&
        session.phase == ShardswayPhase.playing) {
      session.advance(.02);
    }

    expect(session.score, 0);
    expect(session.capturedCount, 1);
    expect(session.release(), isTrue);
    expect(session.score, 10);
    expect(session.banks, 1);
    expect(session.release(), isFalse);
    expect(session.score, 10);
  });

  test('cancelling an interrupted hold returns to a pressable state', () {
    final session = ShardswaySession(seed: 29)..start();

    expect(session.press(), isTrue);
    session.advance(.2);
    expect(session.haloActive, isTrue);

    expect(session.cancelHold(), isTrue);
    expect(session.haloActive, isFalse);
    expect(session.haloRadius, 0);
    expect(session.capturedCount, 0);
    expect(session.canPress, isTrue);
    expect(session.cancelHold(), isFalse);
  });

  test('deliberate capture and release outperforms degenerate policies', () {
    final session = ShardswaySession(seed: 31)..start();

    while (session.elapsed < 18 && session.phase == ShardswayPhase.playing) {
      if (session.canPress) {
        session.press();
      }
      session.advance(.02);
      if (session.capturedCount >= 2 ||
          (session.capturedCount == 1 && session.nearestShardRadius < .34)) {
        session.release();
      }
    }

    expect(session.phase, ShardswayPhase.playing);
    expect(session.score, greaterThanOrEqualTo(120));
    expect(session.largestBank, greaterThanOrEqualTo(2));
  });

  test('the same seed and inputs produce the same game state', () {
    final first = ShardswaySession(seed: 101)..start();
    final second = ShardswaySession(seed: 101)..start();

    for (var frame = 0; frame < 250; frame++) {
      if (frame == 8 || frame == 112) {
        first.press();
        second.press();
      }
      if (frame == 96 || frame == 196) {
        first.release();
        second.release();
      }
      first.advance(.016);
      second.advance(.016);
    }

    expect(first.phase, second.phase);
    expect(first.score, second.score);
    expect(first.haloRadius, second.haloRadius);
    expect(first.recoveryRemaining, second.recoveryRemaining);
    expect(first.wave, second.wave);
    expect(first.shards.length, second.shards.length);
    for (var i = 0; i < first.shards.length; i++) {
      expect(first.shards[i].angle, second.shards[i].angle);
      expect(first.shards[i].radius, second.shards[i].radius);
      expect(first.shards[i].speed, second.shards[i].speed);
    }
  });

  test('persisted best score accepts only non-negative integers', () {
    expect(sanitizeBestScore(42), 42);
    expect(sanitizeBestScore(-1), 0);
    expect(sanitizeBestScore(3.5), 0);
    expect(sanitizeBestScore('42'), 0);
    expect(sanitizeBestScore(null), 0);
  });
}

void _advanceFor(ShardswaySession session, double seconds) {
  var remaining = seconds;
  while (remaining > 0 && session.phase == ShardswayPhase.playing) {
    final step = remaining < .02 ? remaining : .02;
    session.advance(step);
    remaining -= step;
  }
}
