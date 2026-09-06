import 'dart:async';

import 'package:arcane_frontier/game/fixtures.dart';
import 'package:arcane_frontier/game/laboratory.dart';
import 'package:arcane_frontier/session.dart';
import 'package:flutter_test/flutter_test.dart';

class FaultStore extends MemorySaveStore {
  bool fail = false;
  bool failAcknowledgement = false, failRead = false;
  Completer<void>? pending;
  Completer<String?>? pendingRead;
  @override
  Future<void> write(String value) async {
    if (pending != null) await pending!.future;
    if (fail) throw StateError('storage full');
    await super.write(value);
    if (failAcknowledgement) throw StateError('acknowledgement lost');
  }

  @override
  Future<String?> read() async {
    if (pendingRead != null) return pendingRead!.future;
    if (failRead) throw StateError('storage unavailable');
    return super.read();
  }
}

void main() {
  test('latest background request wins over a queued resume', () async {
    final store = FaultStore();
    final session = LabSession(store);
    await session.load();
    await session.start(studies.first, studies.first.spells);
    store.pending = Completer<void>();
    final commit = session.commit(
      const Intent.wait(),
      animation: Duration.zero,
    );
    final pause1 = session.suspend();
    final resume = session.resume();
    final pause2 = session.suspend();
    store.pending!.complete();
    await Future.wait([commit, pause1, resume, pause2]);
    expect(session.suspended, isTrue);
    expect(await session.commit(const Intent.wait()), isFalse);
    expect(session.state!.step, 1);
    await session.resume();
    expect(session.suspended, isFalse);
    expect(session.state!.step, 1);
    session.dispose();
  });
  test('a recovery read serializes with restarts and missing storage discards unconfirmed state', () async {
    final store = FaultStore();
    final session = LabSession(store);
    await session.load();
    await session.start(studies.first, studies.first.spells);
    store.pendingRead = Completer<String?>();
    final reload = session.load();
    expect(await session.start(studies[1], studies[1].spells), isFalse);
    store.value = null;
    store.pendingRead!.complete(null);
    await reload;
    expect(session.state, isNull);
    expect(await session.commit(const Intent.wait()), isFalse);
    session.dispose();
  });
  test(
    'a committed write with a failed acknowledgement is applied once',
    () async {
      final store = FaultStore();
      final session = LabSession(store);
      await session.load();
      await session.start(studies.first, studies.first.spells);
      store.failAcknowledgement = true;
      expect(
        await session.commit(const Intent.wait(), animation: Duration.zero),
        isTrue,
      );
      expect(session.state!.step, 1);
      expect(LabState.decode(store.value!).step, 1);
      expect(session.recoveryRequired, isFalse);
      session.dispose();
    },
  );
  test(
    'unknown write outcome blocks further actions until readback recovers',
    () async {
      final store = FaultStore();
      final session = LabSession(store);
      await session.load();
      await session.start(studies.first, studies.first.spells);
      store.failAcknowledgement = true;
      store.failRead = true;
      expect(
        await session.commit(const Intent.wait(), animation: Duration.zero),
        isFalse,
      );
      expect(session.recoveryRequired, isTrue);
      expect(
        await session.commit(const Intent.wait(), animation: Duration.zero),
        isFalse,
      );
      expect(LabState.decode(store.value!).step, 1);
      store.failRead = false;
      await session.load();
      expect(session.state!.step, 1);
      expect(session.recoveryRequired, isFalse);
      session.dispose();
    },
  );
  test(
    'failed storage leaves the current and recoverable state unchanged',
    () async {
      final store = FaultStore();
      final session = LabSession(store);
      await session.load();
      await session.start(studies.first, studies.first.spells);
      final before = session.state!.encode();
      store.fail = true;
      expect(
        await session.commit(const Intent.wait(), animation: Duration.zero),
        isFalse,
      );
      expect(session.state!.encode(), before);
      expect(store.value, before);
      expect(session.error, isNotNull);
      store.fail = false;
      expect(
        await session.commit(const Intent.wait(), animation: Duration.zero),
        isTrue,
      );
      final restored = LabSession(store);
      await restored.load();
      expect(restored.state!.step, 1);
      session.dispose();
      restored.dispose();
    },
  );
  test('rapid inputs cannot overlap an outstanding durable commit', () async {
    final store = FaultStore();
    final session = LabSession(store);
    await session.load();
    await session.start(studies.first, studies.first.spells);
    store.pending = Completer<void>();
    final first = session.commit(const Intent.wait(), animation: Duration.zero);
    expect(session.busy, isTrue);
    expect(
      await session.commit(const Intent.wait(), animation: Duration.zero),
      isFalse,
    );
    store.pending!.complete();
    expect(await first, isTrue);
    expect(session.state!.step, 1);
    session.dispose();
  });
  test(
    'corrupt saves are retained and reported rather than silently reset',
    () async {
      final store = MemorySaveStore()..value = '{broken';
      final session = LabSession(store);
      await session.load();
      expect(session.state, isNull);
      expect(session.error, isNotNull);
      expect(store.value, '{broken');
      session.dispose();
    },
  );
}
