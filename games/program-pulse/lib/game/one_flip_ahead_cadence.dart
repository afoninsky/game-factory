import 'dart:math' as math;

import 'one_flip_ahead_puzzles.dart';

/// Beat-aligned timing for one service step.
final class OneFlipAheadCadence {
  const OneFlipAheadCadence({required this.decision, required this.movement});

  final Duration decision;
  final Duration movement;

  Duration get failureReturn => const Duration(milliseconds: 1500);
  Duration get successHold => const Duration(milliseconds: 1000);
  Duration get recoveryDecision => decision + const Duration(milliseconds: 500);

  static OneFlipAheadCadence forDifficulty(
    PulseDifficulty difficulty, {
    Duration? overrideCycle,
    double speedFactor = 1,
  }) {
    if (overrideCycle case final cycle?) {
      final total = math.max(20, cycle.inMilliseconds);
      final movement = math.max(8, (total * .35).round());
      return OneFlipAheadCadence(
        decision: Duration(milliseconds: total - movement),
        movement: Duration(milliseconds: movement),
      );
    }
    final cadence = switch (difficulty) {
      PulseDifficulty.tutorial => const OneFlipAheadCadence(
        decision: Duration(seconds: 6),
        movement: Duration(seconds: 1),
      ),
      PulseDifficulty.easy => const OneFlipAheadCadence(
        decision: Duration(seconds: 4),
        movement: Duration(seconds: 1),
      ),
      PulseDifficulty.normal => const OneFlipAheadCadence(
        decision: Duration(milliseconds: 2500),
        movement: Duration(seconds: 1),
      ),
      PulseDifficulty.hard => const OneFlipAheadCadence(
        decision: Duration(milliseconds: 1500),
        movement: Duration(seconds: 1),
      ),
    };
    final boundedFactor = speedFactor.clamp(.72, 1).toDouble();
    return OneFlipAheadCadence(
      decision: _scaled(cadence.decision, boundedFactor),
      movement: _scaled(cadence.movement, boundedFactor),
    );
  }
}

double oneFlipAheadArcadeSpeedFactor(int deliveredDishes) {
  if (deliveredDishes <= 0) return 1;
  return math.max(.72, math.pow(.995, deliveredDishes).toDouble());
}

Duration _scaled(Duration duration, double factor) => Duration(
  microseconds: math.max(1, (duration.inMicroseconds * factor).round()),
);
