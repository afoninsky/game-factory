import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'app.dart';
export 'app.dart' show ArcaneFrontierApp;

void main() {
  LicenseRegistry.addLicense(() async* {
    for (final name in ['Alegreya', 'SourceSans3']) {
      yield LicenseEntryWithLineBreaks([
        name,
      ], await rootBundle.loadString('assets/fonts/$name-OFL.txt'));
    }
  });
  runApp(const ArcaneFrontierApp());
}
