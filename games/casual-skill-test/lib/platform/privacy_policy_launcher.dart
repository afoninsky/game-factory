import 'package:flutter/services.dart';

const String privacyPolicyUrl =
    'https://afoninsky.github.io/game-factory/privacy/';

final class PrivacyPolicyLauncher {
  const PrivacyPolicyLauncher();

  static const MethodChannel _channel = MethodChannel('games_factory/open_url');

  Future<bool> open() async {
    try {
      return await _channel.invokeMethod<bool>('open', <String, String>{
            'url': privacyPolicyUrl,
          }) ??
          false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }
}
