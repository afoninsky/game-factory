import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'ui/lab_screen.dart';
export 'ui/lab_screen.dart' show ArcaneFrontierApp;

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
