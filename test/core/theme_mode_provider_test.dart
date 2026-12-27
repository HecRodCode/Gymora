import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gymora/core/files/photo_files_provider.dart';
import 'package:gymora/core/theme/theme_mode_provider.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test('remembers the choice after closing the app', () {
    final folder = Directory.systemTemp.createTempSync('gymora');
    addTearDown(() => folder.deleteSync(recursive: true));
    ProviderContainer open() {
      final container = ProviderContainer(
        overrides: [storageProvider.overrideWithValue(folder)],
      );
      addTearDown(container.dispose);
      return container;
    }

    expect(open().read(themeModeProvider), ThemeMode.system);
    open().read(themeModeProvider.notifier).choose(ThemeMode.dark);
    expect(open().read(themeModeProvider), ThemeMode.dark);

    // Saved by a version of the app that had something else.
    File('${folder.path}/theme.json').writeAsStringSync('{"mode":"sepia"}');
    expect(open().read(themeModeProvider), ThemeMode.system);
  });
}
