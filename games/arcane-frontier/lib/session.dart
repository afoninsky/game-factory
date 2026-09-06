import 'dart:async';

import 'package:flutter/foundation.dart';

import 'game/fixtures.dart';
import 'game/laboratory.dart';

abstract interface class SaveStore {
  Future<String?> read();
  Future<void> write(String value);
}

abstract interface class ManagedSaveStore implements SaveStore {
  Future<void> acquire();
  Future<void> release();
}

class SaveUnavailable implements Exception {
  const SaveUnavailable(this.message);
  final String message;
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
  SaveStore store;
  LabState? state, previous;
  Intent? performed;
  bool loading = true, busy = false, disposed = false;
  bool recoveryRequired = false;
  bool suspended = false, temporary = false;
  Completer<void>? _animation;
  Future<void> _lifecycle = Future<void>.value();
  int _lifecycleGeneration = 0;
  String? error;
  int _runCounter = 0;

  Future<void> load() async {
    if (busy) return;
    busy = true;
    loading = true;
    _notify();
    try {
      if (store case final ManagedSaveStore managed) await managed.acquire();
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
    } catch (failure) {
      recoveryRequired = true;
      error = failure is SaveUnavailable ? failure.message : 'The saved study could not be opened. It has been kept; starting a new study will replace it.';
    }
    busy = false;
    loading = false;
    _notify();
  }

  Future<bool> start(Study study, List<Spell> spells) async {
    if (busy || suspended) return false;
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
    if (busy || suspended || recoveryRequired || state == null) return false;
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
        _animation = Completer<void>();
        await Future.any([Future<void>.delayed(animation), _animation!.future]);
        _animation = null;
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

  Future<void> suspend() {
    _lifecycleGeneration++;
    suspended = true;
    if (_animation?.isCompleted == false) _animation!.complete();
    _notify();
    return _lifecycle = _lifecycle.then((_) async {
      while (busy && !disposed) {
        await Future<void>.delayed(const Duration(milliseconds: 10));
        if (_animation?.isCompleted == false) _animation!.complete();
      }
      if (store case final ManagedSaveStore managed) await managed.release();
    });
  }

  Future<void> resume() {
    final generation = ++_lifecycleGeneration;
    return _lifecycle = _lifecycle.then((_) async {
      if (disposed || generation != _lifecycleGeneration) return;
      await load();
      if (disposed || generation != _lifecycleGeneration) {
        if (store case final ManagedSaveStore managed) await managed.release();
        return;
      }
      suspended = false;
      _notify();
    });
  }

  Future<void> practiceWithoutSaving() async {
    if (busy) return;
    if (store case final ManagedSaveStore managed) await managed.release();
    store = MemorySaveStore()..value = state?.encode();
    temporary = true;
    recoveryRequired = false;
    error = null;
    _notify();
  }

  void _notify() {
    if (!disposed) notifyListeners();
  }

  @override
  void dispose() {
    disposed = true;
    if (_animation?.isCompleted == false) _animation!.complete();
    if (store case final ManagedSaveStore managed) {
      unawaited(managed.release());
    }
    super.dispose();
  }
}
