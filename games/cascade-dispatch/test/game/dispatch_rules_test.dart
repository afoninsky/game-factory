import 'dart:convert';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:cascade_dispatch/game/dispatch_rules.dart';

DispatchPuzzle freeParcels(
  List<Destination> destinations,
  List<Destination> orders,
) => DispatchPuzzle(
  seed: 9,
  size: 4,
  parcels: [
    for (var i = 0; i < destinations.length; i++)
      Parcel(i, i, 0, Direction.left, destinations[i]),
  ],
  orders: orders,
);

void main() {
  group('atomic dispatch rules', () {
    test('blockers include distant parcels and only the arrow ray', () {
      final puzzle = DispatchPuzzle(
        seed: 1,
        size: 4,
        parcels: const [
          Parcel(0, 2, 0, Direction.up, Destination.a),
          Parcel(1, 0, 0, Direction.left, Destination.b),
          Parcel(2, 2, 2, Direction.down, Destination.c),
        ],
        orders: Destination.values,
      );
      expect(puzzle.canRemove(0, 0), isFalse);
      expect(puzzle.canRemove(0, 1 << 1), isTrue);
      expect(puzzle.canRemove(2, 0), isTrue);
      expect(const DispatchState().remove(puzzle, 0), isNull);
      expect(puzzle.canRemove(-1, 0), isFalse);
    });
    test(
      'third transient parcel can trigger a complete cascade before jam',
      () {
        final p = freeParcels(Destination.values, Destination.values);
        var state = const DispatchState();
        state = state.remove(p, 1)!;
        state = state.remove(p, 2)!;
        expect(state.tray, [1, 2]);
        expect(state.delivered, 0);
        state = state.remove(p, 0)!;
        expect(state.status(p), DispatchStatus.cleared);
        expect(state.delivered, 3);
        expect(state.tray, isEmpty);
        expect(state.peakHeld, 2);
        expect(state.remove(p, 0), isNull);
      },
    );
    test(
      'three still-waiting parcels jam and input cannot escape the result',
      () {
        final p = freeParcels(
          [Destination.a, Destination.b, Destination.b, Destination.c],
          [Destination.a, Destination.b, Destination.b, Destination.c],
        );
        var state = const DispatchState();
        for (final id in [1, 2, 3]) {
          state = state.remove(p, id)!;
        }
        expect(state.status(p), DispatchStatus.jammed);
        expect(state.remove(p, 0), isNull);
        expect(solve(p, start: state), isNull);
      },
    );
    test('repeated parcel identity cannot deliver twice', () {
      final p = DispatchGenerator.introduction;
      final state = const DispatchState().remove(p, 0)!;
      expect(state.delivered, 1);
      expect(state.remove(p, 0), isNull);
      expect(state.removed, 1);
    });
    test('inventory mismatch and duplicate cells are rejected', () {
      expect(
        () => freeParcels([Destination.a], [Destination.b]),
        throwsArgumentError,
      );
      expect(
        () => DispatchPuzzle(
          seed: 1,
          size: 2,
          parcels: const [
            Parcel(0, 0, 0, Direction.up, Destination.a),
            Parcel(1, 0, 0, Direction.left, Destination.a),
          ],
          orders: const [Destination.a, Destination.a],
        ),
        throwsArgumentError,
      );
    });
  });

  group('generated replay supply', () {
    test('approved Shift 5 fixture keeps the reference density', () {
      final puzzle = const DispatchGenerator().forShift(4);

      expect(puzzle.size, 5);
      expect(puzzle.parcels, hasLength(16));
      expect(puzzle.orders, hasLength(16));
      expect(puzzle.size * puzzle.size - puzzle.parcels.length, 9);
    });

    test(
      'the first shift requires holding and supports the taught cascade',
      () {
        final p = DispatchGenerator.introduction;
        var state = const DispatchState().remove(p, 0)!;
        expect(
          p.parcels.where(
            (parcel) =>
                parcel.destination == Destination.a &&
                p.canRemove(parcel.id, state.removed),
          ),
          isEmpty,
        );
        state = state.remove(p, 1)!;
        expect(state.tray, [1]);
        state = state.remove(p, 4)!;
        expect(state.delivered, 3);
        expect(state.tray, isEmpty);
        expect(solve(p, start: state), isNotNull);
      },
    );
    test('48 shifts independently solve; careless policies lose on matching seeds', () {
      final generator = const DispatchGenerator();
      var randomClears = 0;
      var greedyClears = 0;
      var firstClears = 0;
      var dangerousChoices = 0;
      Map<String, Object?>? firstTrace;
      final fingerprints = <String>{};
      final watch = Stopwatch()..start();
      for (var shift = 1; shift <= 48; shift++) {
        final p = generator.forShift(shift);
        final path = solve(p);
        expect(path, isNotNull, reason: 'shift $shift');
        // An independently expressed ray/order oracle validates the solution.
        final present = p.parcels.map((p) => p.id).toSet();
        final held = <Destination>[];
        var cursor = 0;
        for (final id in path!) {
          final parcel = p.parcels[id];
          var r = parcel.row + parcel.direction.dr;
          var c = parcel.column + parcel.direction.dc;
          while (r >= 0 && r < p.size && c >= 0 && c < p.size) {
            expect(
              p.parcels.where(
                (p) => present.contains(p.id) && p.row == r && p.column == c,
              ),
              isEmpty,
            );
            r += parcel.direction.dr;
            c += parcel.direction.dc;
          }
          expect(present.remove(id), isTrue);
          held.add(parcel.destination);
          while (cursor < p.orders.length && held.contains(p.orders[cursor])) {
            held.remove(p.orders[cursor++]);
          }
          expect(held.length, lessThan(3));
        }
        expect(cursor, p.orders.length);
        expect(present, isEmpty);
        final signature =
            '${p.parcels.map((p) => '${p.row}${p.column}${p.direction.name}${p.destination.name}').join('|')}:${p.orders}';
        fingerprints.add(signature);
        final regenerated = generator.forShift(shift);
        expect(regenerated.orders, p.orders);
        expect(
          regenerated.parcels.map((p) => p.direction),
          p.parcels.map((p) => p.direction),
        );
        for (final policy in ['first', 'greedy', 'random']) {
          var state = const DispatchState();
          final rng = Random(shift);
          while (state.status(p) == DispatchStatus.playing) {
            final legal = p.parcels
                .where((x) => p.canRemove(x.id, state.removed))
                .toList();
            expect(legal, isNotEmpty);
            var chosen = legal.first;
            if (policy == 'greedy') {
              chosen = legal.firstWhere(
                (x) => x.destination == p.orders[state.delivered],
                orElse: () => legal.first,
              );
            } else if (policy == 'random') {
              chosen = legal[rng.nextInt(legal.length)];
            }
            state = state.remove(p, chosen.id)!;
          }
          if (state.status(p) == DispatchStatus.cleared) {
            if (policy == 'first') {
              firstClears++;
            }
            if (policy == 'greedy') {
              greedyClears++;
            }
            if (policy == 'random') {
              randomClears++;
            }
          }
        }
        // Reachable states in the solver path include legal moves that lose,
        // while the selected move succeeds: the visible order changes decisions.
        var state = const DispatchState();
        final prefix = <int>[];
        for (final id in path) {
          for (final alternative in p.parcels) {
            final after = state.remove(p, alternative.id);
            if (after != null && after.status(p) == DispatchStatus.jammed) {
              dangerousChoices++;
              firstTrace ??= {
                'shift': shift,
                'seed': p.seed,
                'prefix': List<int>.of(prefix),
                'held': state.tray,
                'next': p.orders[state.delivered].label,
                'safeMove': id,
                'jamMove': alternative.id,
              };
            }
          }
          state = state.remove(p, id)!;
          prefix.add(id);
        }
      }
      expect(fingerprints.length, 48);
      expect(firstClears, lessThan(12));
      expect(randomClears, lessThan(24));
      expect(greedyClears, lessThan(48));
      expect(dangerousChoices, greaterThan(20));
      // ignore: avoid_print
      print('GENERATED CAUSAL TRACE: ${jsonEncode(firstTrace)}');
      // Retained test log labels simulation correctly; it is not player evidence.
      // ignore: avoid_print
      print(
        'POLICY PROBE: solver 48/48; first $firstClears/48; greedy $greedyClears/48; random $randomClears/48; reachable jam choices $dangerousChoices; elapsed ${watch.elapsedMilliseconds}ms',
      );
    });
    test('opposite choices are preferable in visible reachable states', () {
      final p = freeParcels(
        [Destination.a, Destination.b, Destination.b, Destination.c],
        [Destination.a, Destination.b, Destination.b, Destination.c],
      );
      var state = const DispatchState().remove(p, 1)!;
      state = state.remove(p, 2)!;
      expect(state.remove(p, 3)!.status(p), DispatchStatus.jammed);
      final safe = state.remove(p, 0)!;
      expect(safe.delivered, 3);
      expect(safe.tray, isEmpty);
      expect(safe.remove(p, 3)!.status(p), DispatchStatus.cleared);
    });
    test(
      'geometry, destination assignment and ticket order each change a choice',
      () {
        final original = freeParcels(
          [Destination.a, Destination.b, Destination.b, Destination.c],
          [Destination.a, Destination.b, Destination.b, Destination.c],
        );
        final geometry = DispatchPuzzle(
          seed: 2,
          size: 4,
          parcels: const [
            Parcel(0, 0, 0, Direction.right, Destination.a),
            Parcel(1, 1, 0, Direction.left, Destination.b),
            Parcel(2, 2, 0, Direction.left, Destination.b),
            Parcel(3, 0, 2, Direction.up, Destination.c),
          ],
          orders: original.orders,
        );
        expect(original.canRemove(0, 0), isTrue);
        expect(geometry.canRemove(0, 0), isFalse);
        expect(geometry.canRemove(0, 1 << 3), isTrue);
        expect(solve(geometry), isNotNull);
        final destinations = freeParcels([
          Destination.c,
          Destination.b,
          Destination.b,
          Destination.a,
        ], original.orders);
        final order = freeParcels(
          original.parcels.map((p) => p.destination).toList(),
          [Destination.c, Destination.b, Destination.b, Destination.a],
        );
        for (final variant in [original, destinations, order]) {
          var state = const DispatchState().remove(variant, 1)!;
          state = state.remove(variant, 2)!;
          final safeId = variant == original ? 0 : 3;
          final unsafeId = variant == original ? 3 : 0;
          expect(state.remove(variant, safeId)!.delivered, 3);
          expect(
            state.remove(variant, unsafeId)!.status(variant),
            DispatchStatus.jammed,
          );
        }
      },
    );
  });
}
