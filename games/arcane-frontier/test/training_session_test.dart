import 'dart:async';
import 'dart:convert';

import 'package:arcane_frontier/game/fixtures.dart';
import 'package:arcane_frontier/game/laboratory.dart';
import 'package:arcane_frontier/game/training.dart';
import 'package:arcane_frontier/session.dart';
import 'package:flutter_test/flutter_test.dart';

import 'session_test.dart' show FaultStore;

class _OwnedStore extends FaultStore implements ManagedSaveStore {
  bool owned = false;
  final operations = <String>[];
  final writes = <String>[];

  @override
  Future<void> acquire() async {
    owned = true;
    operations.add('acquire');
  }

  @override
  Future<void> release() async {
    owned = false;
    operations.add('release');
  }

  @override
  Future<void> write(String value) async {
    if (!owned) throw StateError('No writer ownership');
    writes.add(value);
    await super.write(value);
    operations.add('saved');
  }
}

void main() {
  test(
    'ordered slot rejects an old annex without altering observations or bytes',
    () async {
      final oldJson = createTraining(runId: 'old-annex').toJson()
        ..['version'] = 2
        ..['observations'] = ['cold preserved the specimen']
        ..remove('rulesVersion')
        ..remove('enemyOrder');
      final oldBytes =
          '${const JsonEncoder.withIndent('  ').convert(oldJson)}\n';
      final store = MemorySaveStore()..value = oldBytes;
      final session = LabSession(store, training: true);
      await session.load();
      expect(session.recoveryRequired, isTrue);
      expect(session.state, isNull);
      expect(await session.commit(const Intent.wait()), isFalse);
      expect(store.value, oldBytes);
      final retained = LabState.decode(store.value!);
      expect(retained.rulesVersion, simultaneousRulesVersion);
      expect(retained.observations, {'cold preserved the specimen'});
      session.dispose();
    },
  );

  test(
    'corrupt and unknown ordered versions are preserved for recovery',
    () async {
      final unknown = createTraining(runId: 'future-annex').toJson()
        ..['version'] = 3
        ..['rulesVersion'] = 'ordered-v99';
      for (final raw in ['{broken', jsonEncode(unknown)]) {
        final store = MemorySaveStore()..value = raw;
        final session = LabSession(store, training: true);
        await session.load();
        expect(session.recoveryRequired, isTrue);
        expect(session.state, isNull);
        expect(
          await session.prepareTrainingKit(Spell.all.take(3).toList()),
          isFalse,
        );
        expect(store.value, raw);
        session.dispose();
      }
    },
  );

  test('one full ordered cycle is durable before beats and lifecycle releases ownership', () async {
    final store = _OwnedStore();
    final session = LabSession(store, training: true);
    await session.load();
    await session.startTraining();
    final before = session.state!;
    const action = Intent(ActionKind.move, direction: Direction.east);
    final expected = resolve(before, action, actionId: before.actionId);
    store.writes.clear();
    store.operations.clear();
    store.pending = Completer<void>();
    final commit = session.commit(action);
    expect(session.busy, isTrue);
    expect(session.state, same(before));
    expect(session.previous, isNull);
    expect(session.performed, isNull);
    expect(session.beats, isEmpty);
    expect(store.value, before.encode());
    expect(await session.commit(const Intent.wait()), isFalse);
    store.pending!.complete();
    await Future<void>.delayed(Duration.zero);
    expect(session.state!.encode(), expected.state.encode());
    expect(store.value, expected.state.encode());
    expect(store.writes, [expected.state.encode()]);
    expect(session.beats, isNotEmpty);
    expect(
      session.beats.map((beat) => beat.actorId),
      expected.beats.map((beat) => beat.actorId),
    );
    final paused = session.suspend();
    expect(await commit, isTrue);
    await paused;
    expect(store.operations, ['saved', 'release']);
    expect(session.beats, isEmpty);
    expect(session.previous, isNull);
    expect(session.performed, isNull);
    expect(session.suspended, isTrue);
    await session.resume();
    expect(session.state!.encode(), expected.state.encode());
    expect(session.state!.rulesVersion, orderedRulesVersion);
    expect(session.beats, isEmpty);
    expect(session.suspended, isFalse);
    session.dispose();
  });

  test(
    'lost full-cycle acknowledgement cold-restores order without replay',
    () async {
      final store = FaultStore();
      final session = LabSession(store, training: true);
      await session.load();
      await session.startTraining();
      await session.summonTraining([
        Behavior.charger,
        Behavior.sentinel,
      ], roomId: 'arena');
      final before = session.state!;
      store.failAcknowledgement = true;
      expect(
        await session.commit(const Intent.wait(), animation: Duration.zero),
        isTrue,
      );
      expect(session.state!.step, before.step + 1);
      expect(session.state!.revision, before.revision + 1);
      expect(session.beats, isEmpty);
      final saved = store.value!;
      final cold = LabSession(store, training: true);
      await cold.load();
      expect(cold.recoveryRequired, isFalse);
      expect(cold.state!.encode(), saved);
      expect(cold.state!.enemyOrder, session.state!.enemyOrder);
      expect(cold.state!.observations, session.state!.observations);
      expect(cold.beats, isEmpty);
      final next = resolve(
        cold.state!,
        const Intent.wait(),
        actionId: cold.state!.actionId,
      );
      expect(
        await cold.commit(const Intent.wait(), animation: Duration.zero),
        isTrue,
      );
      expect(cold.state!.encode(), next.state.encode());
      expect(cold.state!.step, before.step + 2);
      session.dispose();
      cold.dispose();
    },
  );

  test('ambiguous ordered write blocks actions until the complete cycle is recovered', () async {
    final store = FaultStore();
    final session = LabSession(store, training: true);
    await session.load();
    await session.startTraining();
    final before = session.state!.encode();
    store.failAcknowledgement = true;
    store.failRead = true;
    expect(
      await session.commit(const Intent.wait(), animation: Duration.zero),
      isFalse,
    );
    expect(session.state!.encode(), before);
    expect(session.beats, isEmpty);
    expect(session.recoveryRequired, isTrue);
    expect(await session.commit(const Intent.wait()), isFalse);
    final written = store.value;
    expect(LabState.decode(written!).step, 1);
    store.failRead = false;
    await session.load();
    expect(session.state!.encode(), written);
    expect(session.recoveryRequired, isFalse);
    expect(session.beats, isEmpty);
    session.dispose();
  });

  test(
    'training and legacy sessions reject the other save without replacing it',
    () async {
      final store = MemorySaveStore();
      final study = LabSession(store);
      await study.load();
      await study.start(studies.first, studies.first.spells);
      final legacy = store.value;
      final training = LabSession(store, training: true);
      await training.load();
      expect(training.recoveryRequired, isTrue);
      expect(store.value, legacy);
      expect(
        await training.start(studies.first, studies.first.spells),
        isFalse,
      );
      expect(await training.startTraining(), isTrue);
      final annex = store.value;
      await study.load();
      expect(study.recoveryRequired, isTrue);
      expect(store.value, annex);
      expect(await study.startTraining(), isFalse);
      study.dispose();
      training.dispose();
    },
  );

  test(
    'setup transactions restore exactly once despite lost acknowledgement',
    () async {
      final store = FaultStore();
      final session = LabSession(store, training: true);
      await session.load();
      expect(await session.startTraining(), isTrue);
      store.failAcknowledgement = true;
      final first = session.state!;
      expect(
        await session.summonTraining([
          Behavior.charger,
          Behavior.sentinel,
        ], roomId: 'arena'),
        isTrue,
      );
      expect(session.state!.step, first.step);
      expect(session.state!.revision, first.revision + 1);
      expect(
        session.state!.actors.values.where((a) => a.group == 'arena'),
        hasLength(2),
      );
      final saved = session.state!.encode();
      final restored = LabSession(store, training: true);
      await restored.load();
      expect(restored.recoveryRequired, isFalse);
      expect(restored.state!.encode(), saved);
      expect(
        await restored.commit(const Intent.wait(), animation: Duration.zero),
        isTrue,
      );
      expect(restored.state!.revision, first.revision + 2);
      expect(restored.state!.step, first.step + 1);
      session.dispose();
      restored.dispose();
    },
  );

  test(
    'failed setup preserves world and serializes with gameplay and background',
    () async {
      final store = FaultStore();
      final session = LabSession(store, training: true);
      await session.load();
      await session.startTraining();
      final before = session.state!.encode();
      store.fail = true;
      expect(
        await session.placeTraining('object/crate', const Cell(5, 7)),
        isFalse,
      );
      expect(session.state!.encode(), before);
      expect(store.value, before);
      store.fail = false;
      store.pending = Completer<void>();
      final setup = session.summonTraining([Behavior.pursuer], roomId: 'arena');
      expect(session.busy, isTrue);
      expect(await session.resetTraining('arena'), isFalse);
      expect(await session.commit(const Intent.wait()), isFalse);
      final pause = session.suspend();
      store.pending!.complete();
      expect(await setup, isTrue);
      await pause;
      expect(
        await session.prepareTrainingKit(Spell.all.take(3).toList()),
        isFalse,
      );
      await session.resume();
      expect(session.state!.activeRoom, 'arena');
      expect(session.state!.step, 0);
      session.dispose();
    },
  );
}
