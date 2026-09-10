import 'dart:math';

enum Direction {
  up(-1, 0, '↑'),
  right(0, 1, '→'),
  down(1, 0, '↓'),
  left(0, -1, '←');

  const Direction(this.dr, this.dc, this.arrow);
  final int dr;
  final int dc;
  final String arrow;
}

enum Destination {
  a,
  b,
  c;

  String get label => name.toUpperCase();

  String get marker => switch (this) {
    Destination.a => '●',
    Destination.b => '▲',
    Destination.c => '■',
  };

  String get markerName => switch (this) {
    Destination.a => 'circle',
    Destination.b => 'triangle',
    Destination.c => 'square',
  };

  String get accessibleLabel => '$label $markerName';
}

class Parcel {
  const Parcel(
    this.id,
    this.row,
    this.column,
    this.direction,
    this.destination,
  );
  final int id;
  final int row;
  final int column;
  final Direction direction;
  final Destination destination;
}

class DispatchPuzzle {
  DispatchPuzzle({
    required this.seed,
    required this.size,
    required List<Parcel> parcels,
    required List<Destination> orders,
  }) : parcels = List.unmodifiable(parcels),
       orders = List.unmodifiable(orders) {
    if (size < 2 ||
        size > 5 ||
        parcels.isEmpty ||
        parcels.length > 20 ||
        orders.length != parcels.length) {
      throw ArgumentError('Invalid puzzle size');
    }
    final cells = <int>{};
    for (var i = 0; i < parcels.length; i++) {
      final p = parcels[i];
      if (p.id != i ||
          p.row < 0 ||
          p.row >= size ||
          p.column < 0 ||
          p.column >= size ||
          !cells.add(p.row * size + p.column)) {
        throw ArgumentError('Invalid parcel identity or cell');
      }
    }
    for (final d in Destination.values) {
      if (parcels.where((p) => p.destination == d).length !=
          orders.where((o) => o == d).length) {
        throw ArgumentError('Orders must match the parcel inventory');
      }
    }
    blockers = List.generate(parcels.length, (i) {
      final p = parcels[i];
      var mask = 0;
      for (final other in parcels) {
        final dr = other.row - p.row;
        final dc = other.column - p.column;
        if ((p.direction.dr == 0 && dr == 0 && dc * p.direction.dc > 0) ||
            (p.direction.dc == 0 && dc == 0 && dr * p.direction.dr > 0)) {
          mask |= 1 << other.id;
        }
      }
      return mask;
    });
  }

  final int seed;
  final int size;
  final List<Parcel> parcels;
  final List<Destination> orders;
  late final List<int> blockers;
  int get fullMask => (1 << parcels.length) - 1;

  bool canRemove(int id, int removed) =>
      id >= 0 &&
      id < parcels.length &&
      removed & (1 << id) == 0 &&
      blockers[id] & ~removed == 0;
}

enum DispatchStatus { playing, jammed, cleared }

class DispatchState {
  const DispatchState({
    this.removed = 0,
    this.delivered = 0,
    this.tray = const [],
    this.peakHeld = 0,
  });
  final int removed;
  final int delivered;
  final List<int> tray;
  final int peakHeld;

  DispatchStatus status(DispatchPuzzle puzzle) =>
      delivered == puzzle.orders.length
      ? DispatchStatus.cleared
      : tray.length == 3
      ? DispatchStatus.jammed
      : DispatchStatus.playing;

  DispatchState? remove(DispatchPuzzle puzzle, int id) {
    if (status(puzzle) != DispatchStatus.playing ||
        !puzzle.canRemove(id, removed)) {
      return null;
    }
    final held = [...tray, id];
    var cursor = delivered;
    while (cursor < puzzle.orders.length) {
      final match = held.indexWhere(
        (p) => puzzle.parcels[p].destination == puzzle.orders[cursor],
      );
      if (match < 0) {
        break;
      }
      held.removeAt(match);
      cursor++;
    }
    return DispatchState(
      removed: removed | (1 << id),
      delivered: cursor,
      tray: List.unmodifiable(held),
      peakHeld: max(peakHeld, held.length),
    );
  }
}

/// Search the actual transition rules, independent of construction witnesses.
/// The remaining order and held destination counts are functions of removed
/// parcel identities, so failed states can be memoized by their removed mask.
List<int>? solve(
  DispatchPuzzle puzzle, {
  DispatchState start = const DispatchState(),
  int maxNodes = 100000,
}) {
  final failed = <int>{};
  var nodes = 0;
  List<int>? visit(DispatchState state) {
    if (++nodes > maxNodes) {
      return null;
    }
    if (state.status(puzzle) == DispatchStatus.cleared) {
      return [];
    }
    if (state.status(puzzle) == DispatchStatus.jammed ||
        failed.contains(state.removed)) {
      return null;
    }
    final ids = List.generate(puzzle.parcels.length, (i) => i)
      ..sort((a, b) {
        final next = puzzle.orders[state.delivered];
        final am = puzzle.parcels[a].destination == next ? 0 : 1;
        final bm = puzzle.parcels[b].destination == next ? 0 : 1;
        return am == bm ? a.compareTo(b) : am.compareTo(bm);
      });
    for (final id in ids) {
      final after = state.remove(puzzle, id);
      if (after == null) {
        continue;
      }
      final rest = visit(after);
      if (rest != null) {
        return [id, ...rest];
      }
    }
    failed.add(state.removed);
    return null;
  }

  return visit(start);
}

class DispatchGenerator {
  const DispatchGenerator();
  static const version = 1;

  DispatchPuzzle forShift(int shift) {
    if (shift == 0) {
      return introduction;
    }
    if (shift < 0 || shift > 1000000) {
      throw ArgumentError('Invalid shift');
    }
    // A versioned seed makes a saved shift reproducible on Dart VM and web.
    return generate(
      9173 + shift * 7919,
      size: shift < 4 ? 4 : 5,
      count: shift < 4 ? 12 : 16,
    );
  }

  DispatchPuzzle generate(int seed, {int size = 4, int count = 12}) {
    if (size < 3 ||
        size > 5 ||
        count < 6 ||
        count > 18 ||
        count > size * size) {
      throw ArgumentError('Unsupported generation bounds');
    }
    final rng = _SeededRandom(seed);
    DispatchPuzzle? fallback;
    for (var attempt = 0; attempt < 48; attempt++) {
      final cells = List.generate(size * size, (i) => i);
      rng.shuffle(cells);
      final selected = cells.take(count).toList()..sort();
      final remaining = selected.toSet();
      final path = <int>[];
      final directions = <int, Direction>{};
      while (remaining.isNotEmpty) {
        final options = <(int, Direction)>[];
        for (final cell in remaining) {
          for (final dir in Direction.values) {
            var r = cell ~/ size + dir.dr;
            var c = cell % size + dir.dc;
            var clear = true;
            while (r >= 0 && r < size && c >= 0 && c < size) {
              if (remaining.contains(r * size + c)) {
                clear = false;
                break;
              }
              r += dir.dr;
              c += dir.dc;
            }
            if (clear) {
              options.add((cell, dir));
            }
          }
        }
        final (cell, dir) = options[rng.nextInt(options.length)];
        directions[cell] = dir;
        path.add(selected.indexOf(cell));
        remaining.remove(cell);
      }
      final parcels = [
        for (var i = 0; i < selected.length; i++)
          Parcel(
            i,
            selected[i] ~/ size,
            selected[i] % size,
            directions[selected[i]]!,
            Destination.values[rng.nextInt(3)],
          ),
      ];
      final buffer = <int>[];
      final order = <Destination>[];
      for (final id in path) {
        buffer.add(id);
        if (buffer.length == 3 || rng.nextInt(3) == 0) {
          order.add(
            parcels[buffer.removeAt(rng.nextInt(buffer.length))].destination,
          );
        }
      }
      while (buffer.isNotEmpty) {
        order.add(
          parcels[buffer.removeAt(rng.nextInt(buffer.length))].destination,
        );
      }
      final puzzle = DispatchPuzzle(
        seed: seed,
        size: size,
        parcels: parcels,
        orders: order,
      );
      if (solve(puzzle) == null) {
        continue;
      }
      fallback = puzzle;
      // Require actual buffering and a punishable careless order on normal boards.
      if (!_greedyClears(puzzle, matchFirst: false) &&
          puzzle.parcels.where((p) => puzzle.canRemove(p.id, 0)).length >= 3 &&
          !_withoutHolding(puzzle)) {
        return puzzle;
      }
    }
    // Still independently verified; bounded generation never publishes an
    // unsolvable board or traps the app in an unbounded retry loop.
    return fallback ?? introduction;
  }

  static bool _withoutHolding(DispatchPuzzle puzzle) {
    final seen = <int>{};
    bool visit(DispatchState state) {
      if (state.delivered == puzzle.orders.length) {
        return true;
      }
      if (!seen.add(state.removed)) {
        return false;
      }
      for (final p in puzzle.parcels) {
        final after = state.remove(puzzle, p.id);
        if (after != null && after.tray.isEmpty && visit(after)) {
          return true;
        }
      }
      return false;
    }

    return visit(const DispatchState());
  }

  static bool _greedyClears(DispatchPuzzle puzzle, {required bool matchFirst}) {
    var state = const DispatchState();
    while (state.status(puzzle) == DispatchStatus.playing) {
      final ids = puzzle.parcels
          .where((p) => puzzle.canRemove(p.id, state.removed))
          .toList();
      if (ids.isEmpty) {
        return false;
      }
      final match = ids.where(
        (p) => p.destination == puzzle.orders[state.delivered],
      );
      final id = matchFirst && match.isNotEmpty ? match.first.id : ids.first.id;
      state = state.remove(puzzle, id)!;
    }
    return state.status(puzzle) == DispatchStatus.cleared;
  }

  static final introduction = DispatchPuzzle(
    seed: 0,
    size: 3,
    parcels: const [
      Parcel(0, 0, 0, Direction.left, Destination.a),
      Parcel(1, 0, 1, Direction.up, Destination.c),
      Parcel(2, 0, 2, Direction.right, Destination.b),
      Parcel(3, 1, 0, Direction.up, Destination.b),
      Parcel(4, 1, 1, Direction.up, Destination.a),
      Parcel(5, 1, 2, Direction.down, Destination.c),
      Parcel(6, 2, 0, Direction.up, Destination.a),
      Parcel(7, 2, 2, Direction.right, Destination.b),
    ],
    orders: const [
      Destination.a,
      Destination.a,
      Destination.c,
      Destination.b,
      Destination.b,
      Destination.c,
      Destination.a,
      Destination.b,
    ],
  );
}

/// Explicit 32-bit arithmetic has identical streams in JS and native Dart.
class _SeededRandom {
  _SeededRandom(int seed) : state = seed & 0xffffffff;
  int state;
  int nextInt(int bound) {
    state = (1664525 * state + 1013904223) & 0xffffffff;
    return (state >>> 8) % bound;
  }

  void shuffle<T>(List<T> items) {
    for (var i = items.length - 1; i > 0; i--) {
      final j = nextInt(i + 1);
      final value = items[i];
      items[i] = items[j];
      items[j] = value;
    }
  }
}
