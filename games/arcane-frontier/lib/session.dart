import 'package:flutter/foundation.dart';

import 'game/fixtures.dart';
import 'game/laboratory.dart';

abstract interface class SaveStore {
  Future<String?> read();
  Future<void> write(String value);
}

class MemorySaveStore implements SaveStore {
  String? value;
  @override
  Future<String?> read() async => value;
  @override
  Future<void> write(String next) async {
    value = next;
  }
}

class LabSession extends ChangeNotifier {
  LabSession(this.store);
  final SaveStore store;
  LabState? state, previous;
  Intent? performed;
  bool loading = true, busy = false, disposed = false;
  bool recoveryRequired = false;
  String? error;
  int _runCounter = 0;

  Future<void> load() async {
    if (busy) return;
    busy = true;
    loading = true;
    _notify();
    try {
      final raw = await store.read();
      if (raw != null) {
        final loaded = LabState.decode(raw);
        if (!studies.any((s) => s.id == loaded.fixture)) {
          throw const FormatException('Unknown study');
        }
        state = loaded;
      } else {
        state = null;
      }
      error = null;
      recoveryRequired = false;
    } catch (_) {
      error = 'The saved study could not be opened. It has been kept; starting a new study will replace it.';
    }
    busy = false;
    loading = false;
    _notify();
  }

  Future<bool> start(Study study, List<Spell> spells) async {
    if (busy) return false;
    final next = createStudy(
      study.id,
      runId: '${DateTime.now().microsecondsSinceEpoch}-${_runCounter++}',
      prepared: spells,
    );
    return _persist(next, animate: false);
  }

  Future<bool> commit(
    Intent intent, {
    Duration animation = const Duration(milliseconds: 240),
  }) async {
    if (busy || recoveryRequired || state == null) return false;
    final result = resolve(state!, intent, actionId: state!.actionId);
    if (!result.accepted) {
      error = result.error;
      _notify();
      return false;
    }
    return _persist(
      result.state,
      animate: true,
      animation: animation,
      action: intent,
    );
  }

  Future<bool> _persist(
    LabState next, {
    required bool animate,
    Duration animation = Duration.zero,
    Intent? action,
  }) async {
    busy = true;
    error = null;
    _notify();
    try {
      final encoded = next.encode();
      try {
        await store.write(encoded);
      } catch (_) {
        // A write may have committed before its acknowledgement failed.
        String? stored;
        try {
          stored = await store.read();
        } catch (_) {
          recoveryRequired = true;
        }
        if (stored != encoded) {
          recoveryRequired = recoveryRequired || stored != state?.encode();
          error = recoveryRequired
              ? 'The save result could not be confirmed. Reload the saved study before taking another action, or start a new study.'
              : 'Could not save. This action was not applied. Free storage or allow local storage, then retry.';
          return false;
        }
      }
      recoveryRequired = false;
      previous = animate ? state : null;
      performed = action;
      state = next;
      _notify();
      if (animate && animation > Duration.zero) {
        await Future<void>.delayed(animation);
      }
      previous = null;
      performed = null;
      return true;
    } finally {
      busy = false;
      _notify();
    }
  }

  void clearError() {
    error = null;
    _notify();
  }

  void _notify() {
    if (!disposed) notifyListeners();
  }

  @override
  void dispose() {
    disposed = true;
    super.dispose();
  }
}
