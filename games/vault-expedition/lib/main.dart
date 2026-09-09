import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'ui/expedition_app.dart';
export 'ui/expedition_app.dart' show VaultExpeditionApp;

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  LicenseRegistry.addLicense(() async* {
    for (final entry in ['LATO-LICENSE.txt', 'SERIF-LICENSE.txt']) {
      yield LicenseEntryWithLineBreaks([
        'Knellburrow typography',
      ], await rootBundle.loadString('assets/fonts/$entry'));
    }
  });
  runApp(const VaultExpeditionApp());
}
