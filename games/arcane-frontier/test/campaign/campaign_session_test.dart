import 'package:arcane_frontier/campaign/campaign_content.dart';
import 'package:arcane_frontier/campaign/campaign_session.dart';
import 'package:arcane_frontier/session.dart';
import 'package:flutter_test/flutter_test.dart';

final class _FailureStore extends MemorySaveStore {
  _FailureStore(this.mode);
  String mode;

  @override
  Future<void> write(String next) async {
    if (mode == 'before') throw StateError('before');
    value = next;
    if (mode == 'after' || mode == 'unknown') throw StateError(mode);
  }

  @override
  Future<String?> read() async {
    if (mode == 'unknown') throw StateError('unknown');
    return value;
  }
}

final class _ManagedStore extends MemorySaveStore implements ManagedSaveStore {
  final operations = <String>[];
  @override
  Future<void> acquire() async => operations.add('acquire');
  @override
  Future<void> release() async => operations.add('release');
}

void main() {
  test('Begin saves the complete world before publishing it', () async {
    final store = MemorySaveStore();
    final session = CampaignSession(store);
    await session.load();
    expect(await session.begin(seed: 'session-begin'), isTrue);
    expect(store.value, session.state!.encode());
    expect(session.state!.revision, 0);
    expect(session.state!.manifest.history, HistoryFamily.inheritedDebt);
    expect(session.state!.manifest.transform, LayoutTransform.identity);
    session.dispose();
  });

  test(
    'failure before write applies nothing and fixed retry applies once',
    () async {
      final store = _FailureStore('ok');
      final session = CampaignSession(store);
      await session.load();
      await session.begin(seed: 'before-write');
      final before = session.state!.encode();
      final command = session.command('depart', detail: 'glasshouse');
      store.mode = 'before';
      expect(await session.commit(command), isFalse);
      expect(session.state!.encode(), before);
      expect(session.recoveryRequired, isFalse);
      expect(session.pendingCommand, command);
      store.mode = 'ok';
      expect(await session.retryPending(), isTrue);
      expect(session.state!.revision, 1);
      expect(session.state!.commandReceipts, hasLength(1));
      session.dispose();
    },
  );

  test(
    'committed write with lost acknowledgement publishes exactly once',
    () async {
      final store = _FailureStore('ok');
      final session = CampaignSession(store);
      await session.load();
      await session.begin(seed: 'after-write');
      final command = session.command('depart', detail: 'serviceCourt');
      store.mode = 'after';
      expect(await session.commit(command), isTrue);
      expect(session.state!.revision, 1);
      expect(session.state!.commandReceipts, hasLength(1));
      expect(store.value, session.state!.encode());
      session.dispose();
    },
  );

  test('ambiguous write blocks commands until an exact reload', () async {
    final store = _FailureStore('ok');
    final session = CampaignSession(store);
    await session.load();
    await session.begin(seed: 'unknown-write');
    final before = session.state!.encode();
    final command = session.command('depart', detail: 'glasshouse');
    store.mode = 'unknown';
    expect(await session.commit(command), isFalse);
    expect(session.state!.encode(), before);
    expect(session.recoveryRequired, isTrue);
    expect(await session.commit(command), isFalse);
    store.mode = 'ok';
    expect(await session.reloadAfterAmbiguousWrite(), isTrue);
    expect(session.state!.revision, 1);
    session.dispose();
  });

  test(
    'corrupt and incompatible bytes are retained and never auto-replaced',
    () async {
      final store = MemorySaveStore()..value = '{"schema":"future"}';
      final session = CampaignSession(store);
      await session.load();
      expect(session.recoveryRequired, isTrue);
      expect(session.state, isNull);
      expect(store.value, '{"schema":"future"}');
      session.dispose();
    },
  );

  test('backgrounding releases ownership only after durable work', () async {
    final store = _ManagedStore();
    final session = CampaignSession(store);
    await session.load();
    await session.begin(seed: 'lifecycle');
    await session.suspend();
    expect(store.operations, ['acquire', 'release']);
    await session.resume();
    expect(store.operations, ['acquire', 'release', 'acquire']);
    expect(session.state, isNotNull);
    session.dispose();
  });
}
