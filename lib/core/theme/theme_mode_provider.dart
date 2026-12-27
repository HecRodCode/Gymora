import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../files/json_file.dart';
import '../files/photo_files_provider.dart';

/// Light, dark or the one of the phone. Remembered on this phone.
final themeModeProvider = NotifierProvider<ThemeModeNotifier, ThemeMode>(
  ThemeModeNotifier.new,
);

class ThemeModeNotifier extends Notifier<ThemeMode> {
  late JsonFile _file;

  @override
  ThemeMode build() {
    _file = JsonFile(ref.watch(storageProvider), 'theme.json');
    return _file.read(
          (json) => ThemeMode.values.byName(json['mode']! as String),
        ) ??
        ThemeMode.system;
  }

  void choose(ThemeMode mode) {
    state = mode;
    _file.write({'mode': mode.name});
  }
}
