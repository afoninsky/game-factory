import 'package:flutter_test/flutter_test.dart';
import 'package:cascade_dispatch/game/dispatch_rules.dart';
import 'package:cascade_dispatch/game/dispatch_transfer.dart';

void main() {
  test('cascade presentation includes held identities in manifest order', () {
    final puzzle = const DispatchGenerator().forShift(0);
    var state = const DispatchState();
    state = state.remove(puzzle, 0)!;
    state = state.remove(puzzle, 1)!;
    final after = state.remove(puzzle, 4)!;
    final transfer = DispatchTransfer(puzzle, state, after, 4);
    expect(state.tray, [1]);
    expect(transfer.deliveries, [4, 1]);
    expect(transfer.boarded(0), 0);
    expect(transfer.boarded(DispatchTransfer.collectionSeconds), 0);
    expect(transfer.boarded(transfer.duration + .01), 2);
    expect(after.tray, isEmpty);
  });

  test(
    'every generated transition accounts for each removed bag exactly once',
    () {
      for (var shift = 0; shift < 48; shift++) {
        final puzzle = const DispatchGenerator().forShift(shift);
        var state = const DispatchState();
        for (final id in solve(puzzle)!) {
          final after = state.remove(puzzle, id)!;
          final transfer = DispatchTransfer(puzzle, state, after, id);
          expect(
            [...transfer.deliveries, ...after.tray]..sort(),
            [...state.tray, id]..sort(),
          );
          expect(
            transfer.deliveries.map((id) => puzzle.parcels[id].destination),
            puzzle.orders.sublist(state.delivered, after.delivered),
          );
          state = after;
        }
      }
    },
  );
}
