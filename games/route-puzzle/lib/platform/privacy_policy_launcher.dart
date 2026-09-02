import 'package:flutter/services.dart';

const String privacyPolicyUrl =
    'https://afoninsky.github.io/game-factory/privacy/';

abstract interface class PrivacyPolicyLauncher {
  Future<bool> open();
}

class SystemPrivacyPolicyLauncher implements PrivacyPolicyLauncher {
  const SystemPrivacyPolicyLauncher({
    this.channel = const MethodChannel('games_factory/open_url'),
  });

  final MethodChannel channel;

  @override
  Future<bool> open() async {
    return await channel.invokeMethod<bool>('open', <String, String>{
          'url': privacyPolicyUrl,
        }) ??
        false;
  }
}
