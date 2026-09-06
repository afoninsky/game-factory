import 'dart:async';

import 'package:arcane_frontier/game/fixtures.dart';
import 'package:arcane_frontier/game/laboratory.dart';
import 'package:arcane_frontier/session.dart';
import 'package:flutter_test/flutter_test.dart';

import 'session_test.dart' show FaultStore;

void main() {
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
