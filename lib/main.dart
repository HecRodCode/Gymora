import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'app.dart';

void main() {
  LicenseRegistry.addLicense(() async* {
    final license = await rootBundle.loadString(
      'assets/fonts/BarlowCondensed-OFL.txt',
    );
    yield LicenseEntryWithLineBreaks(['Barlow Condensed'], license);
  });
  runApp(const GymoraApp());
}
