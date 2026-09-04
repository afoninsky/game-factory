import 'dart:math' as math;

enum ShardswayPhase { ready, playing, gameOver }

enum ShardswayEventType { shardCaught, shardsBanked, recoveryReady, coreHit }

final class ShardswayEvent {
  const ShardswayEvent({
    required this.type,
    this.count = 0,
    this.scoreDelta = 0,
  });

  final ShardswayEventType type;
  final int count;
  final int scoreDelta;
}

final class ShardswayShard {
  const ShardswayShard({
    required this.id,
    required this.angle,
    required this.radius,
    required this.speed,
  });

  final int id;
  final double angle;
  final double radius;
  final double speed;

  ShardswayShard copyWith({double? radius}) => ShardswayShard(
    id: id,
    angle: angle,
    radius: radius ?? this.radius,
    speed: speed,
  );
}

final class CapturedShard {
  const CapturedShard({required this.id, required this.angle});

  final int id;
  final double angle;
}

final class ShardswayConfig {
  const ShardswayConfig({
    this.coreRadius = .105,
    this.spawnRadius = 1.04,
    this.initialHaloRadius = .14,
    this.minimumCatchRadius = .27,
    this.maximumHaloRadius = .91,
    this.haloGrowthPerSecond = .5,
    this.recoverySeconds = .44,
    this.initialSpawnDelay = .82,
    this.baseSpawnInterval = 1.48,
    this.minimumSpawnInterval = .7,
    this.baseShardSpeed = .19,
    this.maximumShardSpeed = .34,
    this.capacity = 4,
  });

  final double coreRadius;
  final double spawnRadius;
  final double initialHaloRadius;
  final double minimumCatchRadius;
  final double maximumHaloRadius;
  final double haloGrowthPerSecond;
  final double recoverySeconds;
  final double initialSpawnDelay;
  final double baseSpawnInterval;
  final double minimumSpawnInterval;
  final double baseShardSpeed;
  final double maximumShardSpeed;
  final int capacity;
}

/// Deterministic game truth. Rendering, frame cadence, and platform feedback
/// are deliberately kept outside this model.
final class ShardswaySession {
  ShardswaySession({required int seed, this.config = const ShardswayConfig()})
    : _random = math.Random(seed);

  final ShardswayConfig config;
  final math.Random _random;
  final List<ShardswayShard> _shards = <ShardswayShard>[];
  final List<CapturedShard> _captured = <CapturedShard>[];
  final List<ShardswayEvent> _events = <ShardswayEvent>[];

  ShardswayPhase phase = ShardswayPhase.ready;
  double elapsed = 0;
  double haloRadius = 0;
  double recoveryRemaining = 0;
  int score = 0;
  int largestBank = 0;
  int banks = 0;
  int bankSerial = 0;
  int wave = 0;
  int _nextShardId = 0;
  double _nextSpawnAt = 0;
  bool haloActive = false;

  List<ShardswayShard> get shards => List<ShardswayShard>.unmodifiable(_shards);

  List<CapturedShard> get captured =>
      List<CapturedShard>.unmodifiable(_captured);

  int get capturedCount => _captured.length;

  bool get canPress =>
      phase == ShardswayPhase.playing && !haloActive && recoveryRemaining <= 0;

  double get recoveryProgress => config.recoverySeconds == 0
      ? 1
      : (1 - recoveryRemaining / config.recoverySeconds).clamp(0, 1);

  double get difficulty => 1 + elapsed / 22;

  double get nearestShardRadius => _shards.isEmpty
      ? double.infinity
      : _shards.map((shard) => shard.radius).reduce(math.min);

  void start() {
    phase = ShardswayPhase.playing;
    elapsed = 0;
    haloRadius = 0;
    recoveryRemaining = 0;
    score = 0;
    largestBank = 0;
    banks = 0;
    bankSerial = 0;
    wave = 0;
    _nextShardId = 0;
    _nextSpawnAt = config.initialSpawnDelay;
    haloActive = false;
    _shards.clear();
    _captured.clear();
    _events.clear();
  }

  bool press() {
    if (!canPress) return false;
    haloActive = true;
    haloRadius = config.initialHaloRadius;
    return true;
  }

  bool release() {
    if (phase != ShardswayPhase.playing || !haloActive) return false;
    final count = _captured.length;
    if (count > 0) {
      final delta = 10 * count * count;
      score += delta;
      banks += 1;
      bankSerial += 1;
      largestBank = math.max(largestBank, count);
      _events.add(
        ShardswayEvent(
          type: ShardswayEventType.shardsBanked,
          count: count,
          scoreDelta: delta,
        ),
      );
    }
    _captured.clear();
    haloActive = false;
    haloRadius = 0;
    recoveryRemaining = config.recoverySeconds;
    return true;
  }

  bool cancelHold() {
    if (phase != ShardswayPhase.playing || !haloActive) return false;
    _captured.clear();
    haloActive = false;
    haloRadius = 0;
    return true;
  }

  void advance(double seconds) {
    if (phase != ShardswayPhase.playing || seconds <= 0) return;
    var remaining = seconds.clamp(0.0, .25).toDouble();
    while (remaining > 0 && phase == ShardswayPhase.playing) {
      final step = math.min(remaining, 1 / 120);
      _advanceStep(step);
      remaining -= step;
    }
  }

  List<ShardswayEvent> drainEvents() {
    final drained = List<ShardswayEvent>.of(_events);
    _events.clear();
    return drained;
  }

  void _advanceStep(double step) {
    elapsed += step;
    final wasRecovering = recoveryRemaining > 0;
    recoveryRemaining = math.max(0, recoveryRemaining - step);
    if (wasRecovering && recoveryRemaining == 0) {
      _events.add(const ShardswayEvent(type: ShardswayEventType.recoveryReady));
    }

    final previousHaloRadius = haloRadius;
    if (haloActive) {
      haloRadius = math.min(
        config.maximumHaloRadius,
        haloRadius + config.haloGrowthPerSecond * step,
      );
    }

    while (elapsed >= _nextSpawnAt) {
      _spawnWave();
      final interval = math.max(
        config.minimumSpawnInterval,
        config.baseSpawnInterval / math.sqrt(difficulty),
      );
      _nextSpawnAt += interval;
    }

    for (var index = _shards.length - 1; index >= 0; index -= 1) {
      final shard = _shards[index];
      final previousRadius = shard.radius;
      final nextRadius = previousRadius - shard.speed * step;
      final crossedHalo =
          haloActive &&
          haloRadius >= config.minimumCatchRadius &&
          _captured.length < config.capacity &&
          previousRadius > previousHaloRadius &&
          nextRadius <= haloRadius;
      if (crossedHalo) {
        _captured.add(CapturedShard(id: shard.id, angle: shard.angle));
        _shards.removeAt(index);
        _events.add(
          const ShardswayEvent(type: ShardswayEventType.shardCaught, count: 1),
        );
        continue;
      }
      if (nextRadius <= config.coreRadius) {
        _shards[index] = shard.copyWith(radius: config.coreRadius);
        phase = ShardswayPhase.gameOver;
        haloActive = false;
        haloRadius = 0;
        _captured.clear();
        _events.add(const ShardswayEvent(type: ShardswayEventType.coreHit));
        return;
      }
      _shards[index] = shard.copyWith(radius: nextRadius);
    }
  }

  void _spawnWave() {
    wave += 1;
    final count = switch (wave) {
      3 || 7 => 2,
      11 => 3,
      _ => 1,
    };
    final baseAngle = _random.nextDouble() * math.pi * 2;
    final speed = math.min(
      config.maximumShardSpeed,
      config.baseShardSpeed * math.sqrt(difficulty),
    );
    for (var index = 0; index < count; index += 1) {
      final centeredIndex = index - (count - 1) / 2;
      _shards.add(
        ShardswayShard(
          id: _nextShardId++,
          angle: baseAngle + centeredIndex * .24,
          radius: config.spawnRadius + index * .012,
          speed: speed,
        ),
      );
    }
  }
}

int sanitizeBestScore(Object? value) {
  if (value is! int || value < 0 || value > 1000000000) return 0;
  return value;
}
