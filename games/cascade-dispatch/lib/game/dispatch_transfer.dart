import 'dispatch_rules.dart';

/// Presentation of one atomic move, retaining the identities of held bags.
class DispatchTransfer {
  DispatchTransfer(this.puzzle, this.before, this.after, this.parcel) {
    final waiting = [...before.tray, parcel];
    for (var cursor = before.delivered; cursor < after.delivered; cursor++) {
      final index = waiting.indexWhere(
        (id) => puzzle.parcels[id].destination == puzzle.orders[cursor],
      );
      deliveries.add(waiting.removeAt(index));
    }
  }

  final DispatchPuzzle puzzle;
  final DispatchState before;
  final DispatchState after;
  final int parcel;
  final List<int> deliveries = [];
  static const collectionSeconds = .75;
  static const boardingSeconds = .65;
  double get duration =>
      collectionSeconds + boardingSeconds * deliveries.length;
  int boarded(double age) => ((age - collectionSeconds) / boardingSeconds)
      .floor()
      .clamp(0, deliveries.length);
}
