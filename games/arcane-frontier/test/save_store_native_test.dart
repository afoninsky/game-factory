import 'package:arcane_frontier/platform/save_store_native.dart';
import 'package:arcane_frontier/platform/campaign_save_store_native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const studyChannel = 'arcane_frontier/save';
  const oldTrainingChannel = 'arcane_frontier/training-save';
  const orderedChannel = 'arcane_frontier/training-save-v2';
  const campaignChannel = 'arcane_frontier/campaign-save-v1';
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  final slots = <String, String?>{};
  final accessed = <String>[];

  setUp(() {
    slots
      ..clear()
      ..addAll({
        studyChannel: 'original study bytes and observations',
        oldTrainingChannel:
            'original simultaneous annex bytes and observations',
        orderedChannel: null,
        campaignChannel: null,
      });
    accessed.clear();
    for (final name in slots.keys) {
      messenger.setMockMethodCallHandler(MethodChannel(name), (call) async {
        accessed.add(name);
        if (call.method == 'read') return slots[name];
        if (call.method == 'write') {
          slots[name] = call.arguments as String;
          return null;
        }
        throw MissingPluginException(call.method);
      });
    }
  });

  tearDown(() {
    for (final name in slots.keys) {
      messenger.setMockMethodCallHandler(MethodChannel(name), null);
    }
  });

  test(
    'ordered training starts separately and retains both old native slots',
    () async {
      const store = DeviceSaveStore(training: true);
      final oldSlots = Map<String, String?>.of(slots);
      expect(await store.read(), isNull);
      await store.write('ordered annex bytes');
      expect(await store.read(), 'ordered annex bytes');
      expect(slots[studyChannel], oldSlots[studyChannel]);
      expect(slots[oldTrainingChannel], oldSlots[oldTrainingChannel]);
      expect(accessed, everyElement(orderedChannel));
    },
  );

  test(
    'eight original studies keep their existing native save adapter',
    () async {
      const store = DeviceSaveStore();
      expect(await store.read(), 'original study bytes and observations');
      await store.write('updated study bytes');
      expect(slots[orderedChannel], isNull);
      expect(
        slots[oldTrainingChannel],
        'original simultaneous annex bytes and observations',
      );
      expect(accessed, everyElement(studyChannel));
    },
  );

  test(
    'campaign slot cannot alter any historical study or training save',
    () async {
      const store = CampaignSaveStore();
      final historical = Map<String, String?>.of(slots)
        ..remove(campaignChannel);
      expect(await store.read(), isNull);
      await store.write('campaign envelope');
      expect(await store.read(), 'campaign envelope');
      for (final entry in historical.entries) {
        expect(slots[entry.key], entry.value);
      }
      expect(accessed, everyElement(campaignChannel));
    },
  );
}
