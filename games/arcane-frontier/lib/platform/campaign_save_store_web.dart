import 'dart:js_interop';

import '../session.dart';

@JS('campaignBridge.acquire')
external JSPromise<JSString> _acquire();
@JS('campaignBridge.release')
external void _release();
@JS('campaignBridge.read')
external JSString? _read();
@JS('campaignBridge.write')
external void _write(JSString value);

final class CampaignSaveStore implements ManagedSaveStore {
  const CampaignSaveStore();
  @override
  Future<void> acquire() async {
    final status = (await _acquire().toDart).toDart;
    if (status != 'ready') {
      throw SaveUnavailable(
        status == 'elsewhere'
            ? 'Campaign open in another tab. Close it, then retry.'
            : 'This browser cannot safely own the campaign save.',
      );
    }
  }

  @override
  Future<void> release() async => _release();
  @override
  Future<String?> read() async => _read()?.toDart;
  @override
  Future<void> write(String value) async => _write(value.toJS);
}
