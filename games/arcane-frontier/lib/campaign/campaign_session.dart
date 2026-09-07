import 'dart:async';

import 'package:flutter/foundation.dart';

import '../session.dart' show ManagedSaveStore, SaveStore, SaveUnavailable;
import '../game/laboratory.dart' show Cell;
import 'campaign_content.dart';
import 'campaign_model.dart';

final class CampaignSession extends ChangeNotifier {
  CampaignSession(this.store);

  SaveStore store;
  CampaignState? state;
  bool loading = true,
      busy = false,
      suspended = false,
      recoveryRequired = false;
  bool disposed = false;
  String? error;
  CampaignCommand? pendingCommand;
  int _commandCounter = 0;
  Future<void> _lifecycle = Future<void>.value();
  int _lifecycleGeneration = 0;
  CampaignPack? _cachedPack;

  CampaignPack? get pack {
    final current = state;
    if (current == null) return null;
    if (_cachedPack?.manifest.id != current.manifest.id) {
      _cachedPack = CampaignPack(current.manifest);
    }
    return _cachedPack;
  }

  Future<void> load() async {
    if (busy) return;
    busy = true;
    loading = true;
    _notify();
    try {
      if (store case final ManagedSaveStore managed) await managed.acquire();
      final raw = await store.read();
      state = raw == null ? null : CampaignState.decode(raw);
      error = null;
      recoveryRequired = false;
      pendingCommand = null;
    } catch (failure) {
      recoveryRequired = true;
      error = failure is SaveUnavailable
          ? failure.message
          : 'The campaign save is corrupt or incompatible. Its bytes were kept; '
                'Begin can replace it only after confirmation.';
    } finally {
      busy = false;
      loading = false;
      _notify();
    }
  }

  Future<bool> begin({String? seed}) async {
    if (busy || suspended) return false;
    final worldSeed =
        seed ?? 'first-expedition-${DateTime.now().toUtc().toIso8601String()}';
    // The owner-facing first expedition is the accepted authored review world.
    // The full deterministic family/transform catalogue remains available to
    // production tests and future explicit world selection.
    final manifest = CampaignGenerator.generate(
      worldSeed,
      history: HistoryFamily.inheritedDebt,
      transform: LayoutTransform.identity,
    );
    return _persist(CampaignState.begin(manifest), replacing: true);
  }

  CampaignCommand command(String kind, {Cell? target, String? detail}) {
    final current = state;
    if (current == null) throw StateError('No campaign loaded');
    return CampaignCommand(
      id: 'c${current.revision}-${_commandCounter++}',
      expectedRevision: current.revision,
      kind: kind,
      target: target,
      detail: detail,
    );
  }

  CampaignPreview preview(CampaignCommand command) {
    final current = state;
    if (current == null) {
      return const CampaignPreview(
        valid: false,
        title: 'No expedition',
        detail: 'Begin or Continue a world first.',
      );
    }
    return CampaignRules.preview(current, command, pack!);
  }

  Future<bool> commit(CampaignCommand command) async {
    if (busy || suspended || recoveryRequired || state == null) return false;
    final result = CampaignRules.apply(state!, command, pack!);
    if (!result.accepted) {
      error = result.reason;
      _notify();
      return false;
    }
    if (result.replayed) {
      pendingCommand = null;
      error = null;
      _notify();
      return true;
    }
    pendingCommand = command;
    return _persist(result.state);
  }

  Future<bool> retryPending() async {
    final command = pendingCommand;
    if (command == null) return false;
    recoveryRequired = false;
    return commit(command);
  }

  Future<bool> reloadAfterAmbiguousWrite() async {
    if (!recoveryRequired || busy) return false;
    await load();
    return !recoveryRequired;
  }

  Future<bool> _persist(CampaignState next, {bool replacing = false}) async {
    busy = true;
    error = null;
    _notify();
    final before = state?.encode();
    final encoded = next.encode();
    try {
      try {
        await store.write(encoded);
      } catch (_) {
        String? stored;
        try {
          stored = await store.read();
        } catch (_) {
          recoveryRequired = true;
        }
        if (stored == encoded) {
          // The durable write won the acknowledgement race. Publish once.
        } else if (stored == before && !replacing) {
          error =
              'Could not save. The action was not applied; retry it safely.';
          return false;
        } else {
          recoveryRequired = true;
          error = 'The save result is uncertain. Reload the campaign before acting.';
          return false;
        }
      }
      state = next;
      pendingCommand = null;
      recoveryRequired = false;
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
    _notify();
    return _lifecycle = _lifecycle.then((_) async {
      while (busy && !disposed) {
        await Future<void>.delayed(const Duration(milliseconds: 10));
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

  void _notify() {
    if (!disposed) notifyListeners();
  }

  @override
  void dispose() {
    disposed = true;
    if (store case final ManagedSaveStore managed) unawaited(managed.release());
    super.dispose();
  }
}
