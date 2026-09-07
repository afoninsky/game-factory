import 'package:flutter/services.dart';

import '../session.dart';

final class CampaignSaveStore implements SaveStore {
  const CampaignSaveStore();
  static const _channel = MethodChannel('arcane_frontier/campaign-save-v1');
  @override
  Future<String?> read() => _channel.invokeMethod<String>('read');
  @override
  Future<void> write(String value) =>
      _channel.invokeMethod<void>('write', value);
}
