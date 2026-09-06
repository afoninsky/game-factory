import 'dart:js_interop';

import '../game/fixtures.dart';
import '../game/laboratory.dart';
import '../session.dart';

@JS('atlasBridge.acquire')
external JSPromise<JSString> _acquire();
@JS('atlasBridge.release')
external void _release();
@JS('atlasBridge.read')
external JSString? _read();
@JS('atlasBridge.legacy')
external JSString? _legacy();
@JS('atlasBridge.write')
external void _write(JSString value);

class DeviceSaveStore implements ManagedSaveStore {
  const DeviceSaveStore();
  @override
  Future<void> acquire() async {
    final status = (await _acquire().toDart).toDart;
    if (status != 'ready') {
      throw SaveUnavailable(
        status == 'elsewhere'
            ? 'Study open in another tab. Close that view, then retry here.'
            : 'This browser cannot safely save this study. You can use temporary unsaved practice.',
      );
    }
  }

  @override
  Future<void> release() async => _release();
  @override
  Future<String?> read() async {
    final current = _read()?.toDart;
    if (current != null) return current;
    final legacy = _legacy()?.toDart;
    if (legacy == null) return null;
    final parsed = LabState.decode(legacy);
    if (!studies.any((s) => s.id == parsed.fixture)) {
      throw const FormatException('Unknown study');
    }
    _write(legacy.toJS);
    return legacy;
  }

  @override
  Future<void> write(String value) async => _write(value.toJS);
}
